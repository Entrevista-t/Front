import 'dart:convert';
import 'dart:io';

import 'package:app/main.dart';
import 'package:app/screens/privacy_policy_screen.dart';
import 'package:app/services/api_service.dart';
import 'package:app/theme/app_colors.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/theme/motion.dart';
import 'package:app/widgets/account_menu.dart';
import 'package:app/widgets/app_button.dart';
import 'package:app/widgets/app_pressable.dart';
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
  String at = '/privacy',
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
      for (final path in ['/privacy', '/demo/privacy'])
        GoRoute(path: path, builder: (_, __) => const PrivacyPolicyScreen()),
      for (final path in ['/landing', '/login', '/home', '/profile', '/faq', '/demo/home', '/demo/profile', '/demo/faq'])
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

Finder get _select => find.byType(DropdownButton<int>);
Finder get _selectPill => find.ancestor(of: _select, matching: find.byType(Container)).first;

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
          at: mode == 'demo' ? '/demo/privacy' : '/privacy',
          demo: mode == 'demo',
          signedIn: mode == 'signedIn',
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Política de privacitat'), findsOneWidget);

        if (mode == 'signedOut') {
          expect(_icon('Torna a la portada'), findsOneWidget);
          expect(find.widgetWithText(AppButton, 'Inicia sessió'), findsOneWidget);
          expect(find.byType(AccountMenu), findsNothing);
          expect(find.byType(DemoFooter), findsNothing);
          expect(find.text('Preguntes freqüents'), findsOneWidget);
        } else {
          expect(_icon('Torna a l’inici'), findsOneWidget);
          expect(find.byType(AccountMenu), findsOneWidget);
          expect(find.text('Inicia sessió'), findsNothing);
          expect(find.byType(DemoFooter), mode == 'demo' ? findsOneWidget : findsNothing);
        }
      });
    }
  }

  testWidgets('select dimensions: 44 high and at most 280 at 1440x900, 54% at 390x844', (tester) async {
    await _open(tester, size: const Size(1440, 900));
    final wide = tester.getSize(_selectPill);
    expect(wide.height, 44);
    expect(wide.width, lessThanOrEqualTo(280));

    await _open(tester, size: const Size(390, 844));
    final narrow = tester.getSize(_selectPill);
    expect(narrow.height, 44);
    expect(narrow.width, closeTo(390 * 0.54, 0.5));
  });

  testWidgets('tap 2 px inside left edge opens the list and choosing section 3 shows it', (tester) async {
    await _open(tester);
    expect(find.text('Introducció'), findsOneWidget);
    expect(find.text('Com utilitzem les teves dades'), findsNothing);

    final rect = tester.getRect(_selectPill);
    await tester.tapAt(Offset(rect.left + 2, rect.center.dy));
    await _settle(tester);
    expect(find.text('3. Com utilitzem les teves dades'), findsWidgets);

    await tester.tap(find.text('3. Com utilitzem les teves dades').last);
    await _settle(tester);
    expect(find.text('Com utilitzem les teves dades'), findsOneWidget);
    expect(find.textContaining('Les dades recollides s’utilitzen exclusivament per:'), findsOneWidget);
  });

  testWidgets('Enter opens the select from keyboard, shows FocusRing, and choosing section 3 shows it', (tester) async {
    await _open(tester);
    final selectFocus = tester.widget<DropdownButton<int>>(_select).focusNode!;
    final ring = find.descendant(
      of: find.ancestor(of: _select, matching: find.byType(Semantics)).first,
      matching: find.byWidgetPredicate((w) => w is CustomPaint && w.foregroundPainter is FocusRing),
    );
    expect(ring, findsNothing);

    selectFocus.requestFocus();
    await tester.pump();
    expect(ring, findsOneWidget);
    final painter = tester.widget<CustomPaint>(ring).foregroundPainter! as FocusRing;
    expect(painter.color, AppColors.light.accent);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _settle(tester);
    expect(find.text('3. Com utilitzem les teves dades'), findsWidgets);

    await tester.tap(find.text('3. Com utilitzem les teves dades').last);
    await _settle(tester);
    expect(find.text('Com utilitzem les teves dades'), findsOneWidget);
  });

  testWidgets('previous/next buttons navigate sections and respect bounds', (tester) async {
    await _open(tester);
    expect(tester.widget<AppIconButton>(_icon('Apartat anterior')).onPressed, isNull);
    expect(tester.widget<AppIconButton>(_icon('Apartat següent')).onPressed, isNotNull);

    await tester.tap(_icon('Apartat següent'));
    await _settle(tester);
    expect(find.text('Dades que recopilem'), findsOneWidget);
    expect(tester.widget<AppIconButton>(_icon('Apartat anterior')).onPressed, isNotNull);

    await tester.tap(_icon('Apartat anterior'));
    await _settle(tester);
    expect(find.text('Introducció'), findsOneWidget);
    expect(tester.widget<AppIconButton>(_icon('Apartat anterior')).onPressed, isNull);
  });

  testWidgets('Mostra-ho tot displays all 10 sections and toggles back', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    expect(tester.getSemantics(find.text('Mostra-ho tot')), containsSemantics(isToggled: false));

    await tester.tap(find.text('Mostra-ho tot'));
    await _settle(tester);
    expect(find.text('Mostra-ho per apartats'), findsOneWidget);
    expect(tester.getSemantics(find.text('Mostra-ho per apartats')), containsSemantics(isToggled: true));
    for (final heading in [
      'Introducció',
      'Dades que recopilem',
      'Com utilitzem les teves dades',
      'Base legal del tractament',
      'Conservació de les dades',
      'Compartició amb tercers',
      'Els teus drets',
      'Seguretat',
      'Canvis en aquesta política',
      'Contacte',
    ]) {
      expect(find.text(heading), findsOneWidget);
    }

    await tester.tap(find.text('Mostra-ho per apartats'));
    await _settle(tester);
    expect(find.text('Mostra-ho tot'), findsOneWidget);
    expect(find.text('Contacte'), findsNothing);
    semantics.dispose();
  });

  testWidgets('section change fades half-way and is instant with disableAnimations', (tester) async {
    await _open(tester);
    await tester.tap(_icon('Apartat següent'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));
    final fade = tester.widget<FadeTransition>(
      find.ancestor(of: find.text('Dades que recopilem'), matching: find.byType(FadeTransition)).first,
    );
    expect(fade.opacity.value, inExclusiveRange(0, 1));
    await tester.pump(const Duration(milliseconds: 200));
    expect(fade.opacity.value, 1);

    await _open(tester, still: true);
    await tester.tap(_icon('Apartat següent'));
    await tester.pump();
    final stillFade = tester.widget<FadeTransition>(
      find.ancestor(of: find.text('Dades que recopilem'), matching: find.byType(FadeTransition)).first,
    );
    expect(stillFade.opacity.value, 1);
  });

  for (final (label, demo, signedIn, at, expectedLabel, expectedTarget) in [
    ('signed out back goes to /landing', false, false, '/privacy', 'Torna a la portada', '/landing'),
    ('signed in back goes to /home', false, true, '/privacy', 'Torna a l’inici', '/home'),
    ('signed in ?from=preferencies goes to /profile?tab=preferencies', false, true, '/privacy?from=preferencies', 'Torna al perfil', '/profile?tab=preferencies'),
    ('demo back goes to /demo/home', true, false, '/demo/privacy', 'Torna a l’inici', '/demo/home'),
    ('demo ?from=informes goes to /demo/profile?tab=informes', true, false, '/demo/privacy?from=informes', 'Torna al perfil', '/demo/profile?tab=informes'),
  ]) {
    testWidgets(label, (tester) async {
      await _open(tester, demo: demo, signedIn: signedIn, at: at);
      await tester.tap(_icon(expectedLabel));
      await _settle(tester);
      expect(_location, expectedTarget);
    });
  }

  testWidgets('signed out footer cross-link goes to /faq and preserves ?from=', (tester) async {
    await _open(tester, at: '/privacy?from=preferencies');
    await tester.tap(find.text('Preguntes freqüents'));
    await _settle(tester);
    expect(_location, '/faq?from=preferencies');
  });
}
