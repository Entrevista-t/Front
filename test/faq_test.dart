import 'dart:convert';
import 'dart:io';

import 'package:app/main.dart';
import 'package:app/screens/faq_screen.dart';
import 'package:app/services/api_service.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/theme/motion.dart';
import 'package:app/widgets/account_menu.dart';
import 'package:app/widgets/app_button.dart';
import 'package:app/widgets/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sizes = [Size(1440, 900), Size(1366, 650), Size(768, 1024), Size(390, 844), Size(360, 740), Size(844, 390)];

final _jwt = ['{"alg":"HS256"}', '{"sub":"1","exp":4102444800}', 'x']
    .map((s) => base64Url.encode(utf8.encode(s)).replaceAll('=', ''))
    .join('.');

late GoRouter _router;

String get _location => _router.routerDelegate.currentConfiguration.uri.toString();

Future<void> _open(
  WidgetTester tester, {
  Size size = const Size(1440, 900),
  String at = '/faq',
  bool demo = false,
  bool signedIn = false,
  bool still = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  ApiService.demo = demo;
  SharedPreferences.setMockInitialValues(signedIn ? {'auth_token': _jwt} : {});
  if (!demo && !signedIn) await ApiService.logout();

  _router = GoRouter(
    initialLocation: at,
    routes: [
      for (final path in ['/faq', '/demo/faq']) GoRoute(path: path, builder: (_, __) => const FaqScreen()),
      for (final path in ['/landing', '/login', '/home', '/profile', '/privacy', '/demo/home', '/demo/profile', '/demo/privacy'])
        GoRoute(path: path, builder: (_, __) => const SizedBox()),
    ],
  );
  await tester.pumpWidget(MaterialApp.router(
    theme: AppTheme.light(),
    routerConfig: _router,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: still),
      child: MotionScope(notifier: EntrevistatApp.motionNotifier, child: child!),
    ),
  ));
  await tester.pump();
  await tester.pump();
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Finder _icon(String label) => find.byWidgetPredicate((w) => w is AppIconButton && w.label == label);

void main() {
  setUpAll(() async {
    for (final (family, file) in [
      ('Satoshi', 'Satoshi/Satoshi-Variable.ttf'),
      ('Gambetta', 'Gambetta/Gambetta-Variable.ttf'),
    ]) {
      final bytes = File('assets/fonts/$file').readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
  });

  tearDown(() async {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
    ApiService.demo = false;
    await ApiService.logout();
  });

  for (final size in _sizes) {
    for (final mode in ['signedOut', 'demo', 'signedIn']) {
      testWidgets('${size.width.toInt()}x${size.height.toInt()} $mode: header, footer and layout fit', (tester) async {
        await _open(
          tester,
          size: size,
          at: mode == 'demo' ? '/demo/faq' : '/faq',
          demo: mode == 'demo',
          signedIn: mode == 'signedIn',
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Preguntes freqüents'), findsOneWidget);
        expect(find.textContaining('plans premium'), findsNothing);

        if (mode == 'signedOut') {
          expect(_icon('Torna a la portada'), findsOneWidget);
          expect(find.widgetWithText(AppButton, 'Inicia sessió'), findsOneWidget);
          expect(find.byType(AccountMenu), findsNothing);
          expect(find.byType(DemoFooter), findsNothing);
          expect(find.text('Política de privacitat'), findsOneWidget);
        } else {
          expect(_icon('Torna a l’inici'), findsOneWidget);
          expect(find.byType(AccountMenu), findsOneWidget);
          expect(find.text('Inicia sessió'), findsNothing);
          expect(find.byType(DemoFooter), mode == 'demo' ? findsOneWidget : findsNothing);
        }
      });
    }
  }

  testWidgets('first item starts open, one open at a time, and keyboard + semantics work', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);

    const q1 = 'Què és Entrevista’t i com funciona?';
    const q2 = 'Quines categories hi ha?';
    const a1 = 'Entrevista’t és una plataforma per practicar entrevistes';
    const a2 = 'N’hi ha de diferents sectors professionals';

    expect(find.textContaining(a1), findsOneWidget);
    expect(find.textContaining(a2), findsNothing);
    expect(tester.getSemantics(find.text(q1)), containsSemantics(isButton: true, hasExpandedState: true, isExpanded: true));
    expect(tester.getSemantics(find.text(q2)), containsSemantics(isButton: true, hasExpandedState: true, isExpanded: false));

    // Focus q2 via keyboard and open it with Enter.
    Focus.of(tester.element(find.text(q2))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _settle(tester);

    expect(find.textContaining(a1), findsNothing);
    expect(find.textContaining(a2), findsOneWidget);
    expect(tester.getSemantics(find.text(q1)), containsSemantics(isButton: true, hasExpandedState: true, isExpanded: false));
    expect(tester.getSemantics(find.text(q2)), containsSemantics(isButton: true, hasExpandedState: true, isExpanded: true));

    // Space closes q2.
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await _settle(tester);
    expect(find.textContaining(a2), findsNothing);
    expect(tester.getSemantics(find.text(q2)), containsSemantics(isButton: true, hasExpandedState: true, isExpanded: false));

    semantics.dispose();
  });

  testWidgets('accordion animates half-way and completes instantly with disableAnimations', (tester) async {
    await _open(tester);
    const q2 = 'Quines categories hi ha?';
    const a2 = 'N’hi ha de diferents sectors professionals';

    await tester.tap(find.text(q2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    final opacity = tester.widget<Opacity>(find.ancestor(of: find.textContaining(a2), matching: find.byType(Opacity)).first);
    final align = tester.widget<Align>(find.ancestor(of: find.textContaining(a2), matching: find.byType(Align)).first);
    expect(opacity.opacity, inExclusiveRange(0, 1));
    expect(align.heightFactor, inExclusiveRange(0, 1));

    await tester.pump(const Duration(milliseconds: 200));
    final doneOpacity = tester.widget<Opacity>(find.ancestor(of: find.textContaining(a2), matching: find.byType(Opacity)).first);
    expect(doneOpacity.opacity, 1);

    // With disableAnimations the first frame shows the final state.
    await _open(tester, still: true);
    await tester.tap(find.text(q2));
    await tester.pump();
    final stillOpacity = tester.widget<Opacity>(find.ancestor(of: find.textContaining(a2), matching: find.byType(Opacity)).first);
    final stillAlign = tester.widget<Align>(find.ancestor(of: find.textContaining(a2), matching: find.byType(Align)).first);
    expect(stillOpacity.opacity, 1);
    expect(stillAlign.heightFactor, 1);
  });

  for (final (label, demo, signedIn, at, expectedLabel, expectedTarget) in [
    ('signed out back goes to /landing', false, false, '/faq', 'Torna a la portada', '/landing'),
    ('signed out ignores ?from=', false, false, '/faq?from=informes', 'Torna a la portada', '/landing'),
    ('signed in back goes to /home', false, true, '/faq', 'Torna a l’inici', '/home'),
    ('signed in invalid ?from= goes to /home', false, true, '/faq?from=invalid', 'Torna a l’inici', '/home'),
    ('signed in ?from=informes goes to /profile?tab=informes', false, true, '/faq?from=informes', 'Torna al perfil', '/profile?tab=informes'),
    ('signed in ?from=evolucio goes to /profile?tab=evolucio', false, true, '/faq?from=evolucio', 'Torna al perfil', '/profile?tab=evolucio'),
    ('signed in ?from=preferencies goes to /profile?tab=preferencies', false, true, '/faq?from=preferencies', 'Torna al perfil', '/profile?tab=preferencies'),
    ('demo back goes to /demo/home', true, false, '/demo/faq', 'Torna a l’inici', '/demo/home'),
    ('demo ?from=informes goes to /demo/profile?tab=informes', true, false, '/demo/faq?from=informes', 'Torna al perfil', '/demo/profile?tab=informes'),
  ]) {
    testWidgets(label, (tester) async {
      await _open(tester, demo: demo, signedIn: signedIn, at: at);
      await tester.tap(_icon(expectedLabel));
      await _settle(tester);
      expect(_location, expectedTarget);
    });
  }

  for (final (label, demo, signedIn, at, expectedTarget) in [
    ('signed out Q6 privacy link goes to /privacy', false, false, '/faq', '/privacy'),
    ('demo Q6 privacy link stays in /demo/privacy', true, false, '/demo/faq', '/demo/privacy'),
    ('demo Q6 privacy link passes ?from=informes', true, false, '/demo/faq?from=informes', '/demo/privacy?from=informes'),
    ('signed in Q6 privacy link passes ?from=preferencies', false, true, '/faq?from=preferencies', '/privacy?from=preferencies'),
  ]) {
    testWidgets(label, (tester) async {
      await _open(tester, demo: demo, signedIn: signedIn, at: at);
      await tester.tap(find.text('Què passa amb les meves gravacions?'));
      await _settle(tester);
      await tester.ensureVisible(find.text('política de privacitat'));
      await tester.tap(find.text('política de privacitat'));
      await _settle(tester);
      expect(_location, expectedTarget);
    });
  }

  testWidgets('signed out footer cross-link goes to /privacy', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Política de privacitat'));
    await _settle(tester);
    expect(_location, '/privacy');
  });
}
