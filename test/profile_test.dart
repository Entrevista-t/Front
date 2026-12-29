import 'dart:convert';

import 'package:app/models/interview_models.dart';
import 'package:app/screens/profile_screen.dart';
import 'package:app/services/api_service.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/widgets/profile_avatar.dart';
import 'package:app/widgets/score_chart.dart';
import 'package:app/widgets/screen_title.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final count in [0, 1, 5, 60]) {
    testWidgets('Evolució with $count reports', (tester) async {
      _mockSessions(List.generate(count, _session));
      await _open(tester);
      if (count == 0) {
        expect(find.text('Encara no has fet cap entrevista'), findsOneWidget);
        expect(find.text('Fes la primera entrevista'), findsOneWidget);
        expect(find.byType(ScoreChart), findsNothing);
        return;
      }

      final chart = tester.widget<ScoreChart>(find.byType(ScoreChart));
      expect(chart.points.length, count);
      expect(find.text('$count'), findsOneWidget);
      expect(chart.points.first.session.id, '1');
      expect(chart.points.last.session.id, '$count');
      final dates = find.descendant(
          of: find.byType(ScoreChart),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Text && widget.data!.contains(RegExp(r'^\d+ \D')),
          ));
      expect(dates, findsNWidgets(count == 1 ? 1 : 2));
      expect(
          find.text(shortDate(chart.points.first.session.date)), findsWidgets);
      expect(
          find.text(shortDate(chart.points.last.session.date)), findsWidgets);
    });
  }

  testWidgets('the newest demo report has a year, and there are seven reports',
      (tester) async {
    final router = await _open(tester, demo: true);
    expect(find.text('Compte demo'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('64'), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(ProfileAvatar), matching: find.byType(Image)),
        findsNothing);

    await tester.tap(find.text('Informes'));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.toString(),
        '/demo/profile?tab=informes');
    expect(find.text('18 des. de 2026'), findsOneWidget);
    final dates = find.byWidgetPredicate(
      (widget) => widget is Text && widget.data!.contains(RegExp(r'^\d+ \D')),
    );
    expect(dates, findsNWidgets(7));
    expect(tester.getTopLeft(find.text('18 des. de 2026')).dy,
        lessThan(tester.getTopLeft(dates.last).dy));
  });

  testWidgets(
      'the landscape profile keeps the summary to the left of the chart',
      (tester) async {
    await _open(tester, demo: true, size: const Size(844, 390));
    final summary = tester.getRect(find.byType(ScreenTitle));
    final chart = tester.getRect(find.byType(ScoreChart));
    expect(summary.right, lessThan(chart.left));
    expect(tester.getSize(find.byType(ProfileAvatar)).width, 52);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a history that does not load says so, and a retry shows it', (tester) async {
    var down = true;
    _mockSessions([_session(0)], down: () => down);
    await _open(tester);
    expect(find.text('No s’ha pogut carregar l’historial'), findsOneWidget);
    expect(find.text('Comprova la connexió i torna-ho a provar.'), findsOneWidget);
    expect(find.text('Encara no has fet cap entrevista'), findsNothing);
    await tester.tap(find.text('Informes'));
    await tester.pumpAndSettle();
    expect(find.text('No s’ha pogut carregar l’historial'), findsOneWidget);

    down = false;
    await tester.tap(find.text('Torna-ho a provar'));
    await tester.pumpAndSettle();
    expect(find.text('No s’ha pogut carregar l’historial'), findsNothing);
    expect(find.text('1 gen. de 2026'), findsOneWidget);
  });

  testWidgets('a failed interview can be repeated from Informes',
      (tester) async {
    _mockSessions([_session(0, status: 'error')]);
    final router = await _open(tester);
    expect(find.text('Encara no hi ha cap informe'), findsOneWidget);
    await tester.tap(find.text('Informes'));
    await tester.pumpAndSettle();
    expect(find.text('1 gen. No analitzada'), findsOneWidget);
    await tester.tap(find.text('Repeteix'));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/interview/1');
  });

  for (final (size, height) in const [(Size(1440, 900), 270.0), (Size(844, 390), 270.0), (Size(600, 844), 220.0)]) {
    testWidgets('the chart is $height high at ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      await _open(tester, demo: true, size: size);
      expect(tester.getSize(find.byType(ScoreChart)).height, height);
    });
  }


}

Map<String, dynamic> _session(int index, {String status = 'completat'}) => {
      'id': index + 1,
      'id_pregunta': 1,
      'data_hora': DateTime(2026, 1, 1 + index).toIso8601String(),
      'estat_proces': status,
      'metriques': {'answer_quality_score': .55},
    };

void _mockSessions(List<Map<String, dynamic>> sessions, {bool Function()? down}) {
  ApiService.httpClient = MockClient((request) async {
    final data = switch (request.url.path) {
      '/usuarios/me' => {
          'id': 1,
          'nom': 'Ada Prova',
          'email': 'ada@example.test'
        },
      '/entrevistas/me' => sessions,
      '/preguntas' => [
          {'id': 1, 'text_pregunta': 'Com funciona?', 'id_categoria': 1}
        ],
      '/categorias' => [
          {'id': 1, 'nom': 'Programació'}
        ],
      _ => throw StateError('Unexpected request: ${request.url}'),
    };
    final failed = request.url.path == '/entrevistas/me' && (down?.call() ?? false);
    return http.Response.bytes(utf8.encode(jsonEncode(data)), failed ? 500 : 200,
        headers: {'content-type': 'application/json; charset=utf-8'});
  });
}

Future<GoRouter> _open(WidgetTester tester,
    {bool demo = false, bool still = true, Size size = const Size(1440, 900)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  ApiService.demo = demo;
  addTearDown(() => ApiService.demo = false);
  final prefix = demo ? '/demo' : '';
  final router = GoRouter(
    initialLocation: '$prefix/profile',
    routes: [
      GoRoute(
          path: '$prefix/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(path: '/landing', builder: (_, __) => const SizedBox()),
      for (final path in [
        '/home',
        '/privacy',
        '/profile/edit',
        '/results/:id',
        '/interview/:id'
      ])
        GoRoute(path: '$prefix$path', builder: (_, __) => const SizedBox()),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(
    theme: AppTheme.light(),
    routerConfig: router,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: still),
      child: child!,
    ),
  ));
  if (still) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(seconds: 1));
  }
  return router;
}
