// The score ring and the page that confirms an answer was sent.
import 'dart:io';
import 'dart:math' show pi;

import 'package:app/screens/report_sent_screen.dart';
import 'package:app/services/api_service.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/widgets/score_ring.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _show(WidgetTester tester, Widget child, {bool still = false, Size size = const Size(1440, 900)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: still),
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  ));
}

/// The ring has an arc from the top that covers [turn] of the circle, or none for 0.
Matcher _drawn(double turn) {
  if (turn == 0) return isNot(paints..arc());
  final arc = paints
    ..something((method, args) =>
        method == #drawArc && args[1] == -pi / 2 && ((args[2] as double) - 2 * pi * turn).abs() < 1e-9);
  return arc as Matcher;
}

Finder get _ring => find.descendant(of: find.byType(ScoreRing), matching: find.byType(CustomPaint)).first;

double _sweep(WidgetTester tester) {
  var sweep = 0.0;
  expect(
    _ring,
    paints
      ..something((method, args) {
        if (method != #drawArc) return false;
        sweep = args[2] as double;
        return true;
      }),
  );
  return sweep;
}

Future<String> _open(WidgetTester tester, {required bool demo, required Size size}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  ApiService.demo = demo;
  addTearDown(() => ApiService.demo = false);
  final prefix = demo ? '/demo' : '';
  final router = GoRouter(
    initialLocation: '$prefix/report-sent/9',
    routes: [
      GoRoute(path: '$prefix/report-sent/:id', builder: (_, s) => ReportSentScreen(sessionId: s.pathParameters['id']!)),
      for (final path in ['/home', '/profile', '/results/:id'])
        GoRoute(path: '$prefix$path', builder: (_, __) => const SizedBox()),
    ],
  );
  await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light(), routerConfig: router));
  await tester.pump(const Duration(seconds: 2));
  return router.routerDelegate.currentConfiguration.uri.toString();
}

String _address(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(SizedBox).first)).routerDelegate.currentConfiguration.uri.toString();

void main() {
  // The test font is one em wide per character, which would overflow where the real fonts fit.
  setUpAll(() async {
    for (final (family, file) in [
      ('Satoshi', 'Satoshi/Satoshi-Variable.ttf'),
      ('Gambetta', 'Gambetta/Gambetta-Variable.ttf'),
    ]) {
      final bytes = File('assets/fonts/$file').readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the ring draws once, in one second, up to the rounded score', (tester) async {
    await _show(tester, const ScoreRing(71.6));
    expect(_ring, _drawn(0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(_sweep(tester), inExclusiveRange(0, 2 * pi * .72));
    await tester.pump(const Duration(milliseconds: 501));
    expect(_ring, _drawn(.72));
    expect(tester.binding.hasScheduledFrame, isFalse);
    // A new layout is not a new ring.
    await _show(tester, const ScoreRing(71.6), size: const Size(390, 844));
    await tester.pump();
    expect(_ring, _drawn(.72));
  });

  testWidgets('with reduced motion the first frame shows the whole score', (tester) async {
    await _show(tester, const ScoreRing(72), still: true);
    expect(_ring, _drawn(.72));
    await _show(tester, const ScoreRing.done(key: Key('done')), still: true);
    expect(_ring, _drawn(1));
  });

  testWidgets('the score is read once, with its meaning, and the check not at all', (tester) async {
    final semantics = tester.ensureSemantics();
    await _show(tester, const ScoreRing(72), still: true);
    expect(find.bySemanticsLabel(RegExp('72')), findsOneWidget);
    expect(find.bySemanticsLabel('Puntuació global: 72 de 100.'), findsOneWidget);
    await _show(tester, const ScoreRing.done(), still: true);
    expect(tester.getSemantics(find.byType(ScoreRing)).label, isEmpty);
    semantics.dispose();
  });

  testWidgets('the ring has the size of its place', (tester) async {
    for (final (size, score, done) in [
      (const Size(1440, 900), 124.0, 112.0),
      (const Size(1366, 650), 100.0, 112.0),
      (const Size(390, 844), 80.0, 112.0),
      (const Size(844, 390), 72.0, 48.0),
    ]) {
      await _show(tester, const ScoreRing(72), size: size);
      expect(tester.getSize(find.byType(ScoreRing)), Size.square(score), reason: '$size');
      await _show(tester, const ScoreRing.done(), size: size);
      expect(tester.getSize(find.byType(ScoreRing)), Size.square(done), reason: '$size');
    }
  });

  for (final size in const [
    Size(1440, 900),
    Size(1366, 650),
    Size(768, 1024),
    Size(390, 844),
    Size(360, 740),
    Size(844, 390),
  ]) {
    final name = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('$name demo: says it was simulated and opens the example report of the address', (tester) async {
      expect(await _open(tester, demo: true, size: size), '/demo/report-sent/9');
      expect(tester.takeException(), isNull);
      expect(tester.state<ScrollableState>(find.byType(Scrollable)).position.maxScrollExtent, 0);
      expect(find.textContaining('Aquest enviament és simulat'), findsOneWidget);
      expect(find.text('Mostra els informes'), findsNothing);
      await tester.tap(find.text('Obre un informe d’exemple'));
      await tester.pumpAndSettle();
      expect(_address(tester), '/demo/results/9');
    });

    testWidgets('$name signed in: says it was sent and leads to the reports', (tester) async {
      await _open(tester, demo: false, size: size);
      expect(tester.takeException(), isNull);
      expect(tester.state<ScrollableState>(find.byType(Scrollable)).position.maxScrollExtent, 0);
      expect(find.textContaining('El teu vídeo s’ha enviat correctament'), findsOneWidget);
      expect(find.text('Obre un informe d’exemple'), findsNothing);
      await tester.tap(find.text('Mostra els informes'));
      await tester.pumpAndSettle();
      expect(_address(tester), '/profile?tab=informes');
    });
  }

  testWidgets('the text button of the demo leads home', (tester) async {
    await _open(tester, demo: true, size: const Size(1440, 900));
    await tester.tap(find.text('Torna a l’inici'));
    await tester.pumpAndSettle();
    expect(_address(tester), '/demo/home');
  });
}
