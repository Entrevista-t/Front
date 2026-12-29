// Home: header, search, the grid of categories, loading and error.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app/main.dart';
import 'package:app/screens/home_screen.dart';
import 'package:app/services/api_service.dart';
import 'package:app/theme/app_spacing.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/theme/motion.dart';
import 'package:app/widgets/app_button.dart';
import 'package:app/widgets/app_icons.dart';
import 'package:app/widgets/app_pressable.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _categories = [
  {'id': 1, 'nom': 'Disseny UX/UI', 'descripcio': 'Recerca'},
  {'id': 2, 'nom': 'General', 'descripcio': 'Totes'},
  {'id': 3, 'nom': 'Atenció al Client', 'descripcio': 'Suport'},
  {'id': 4, 'nom': 'Finances', 'descripcio': 'Pressupostos, balanços, fiscalitat i anàlisi financera.'},
];

const _questions = [
  {'id': 1, 'id_categoria': 1, 'text_pregunta': 'Com proves un disseny?'},
  {'id': 2, 'id_categoria': 2, 'text_pregunta': 'Explica un repte recent.'},
  {'id': 3, 'id_categoria': 3, 'text_pregunta': 'Com tractes una incidència?'},
  {'id': 4, 'id_categoria': 4, 'text_pregunta': 'Com expliques un balanç?'},
];

Map<String, dynamic> _session(int id, int questionId, String status, {double? quality}) => {
      'id': id,
      'id_pregunta': questionId,
      'data_hora': '2026-12-18T10:00:00',
      'estat_proces': status,
      'metriques': status == 'completat' && quality != null ? {'answer_quality_score': quality} : null,
    };

/// The status of the next answer to /categorias; the answers wait for [_hold] when it is set.
var _status = 200;
List<Map<String, dynamic>> _sessions = [];
Completer<void>? _hold;

late GoRouter _router;

String get _address => _router.routerDelegate.currentConfiguration.uri.toString();

Future<void> _open(WidgetTester tester, {Size size = const Size(1440, 900), bool still = true}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
      GoRoute(path: '/interview/:id', builder: (_, __) => const SizedBox()),
      GoRoute(path: '/profile', builder: (_, __) => const SizedBox()),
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
  await _settle(tester);
}

/// The background loops, so pumpAndSettle would not return.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder _card(String name) => find.ancestor(of: find.text(name), matching: find.byType(AppPressable));

BoxDecoration _box(WidgetTester tester, String name) => tester
    .widget<AnimatedContainer>(find.descendant(of: _card(name), matching: find.byType(AnimatedContainer)))
    .decoration! as BoxDecoration;

double _pulse(WidgetTester tester) => tester
    .widget<FadeTransition>(find.ancestor(of: find.byType(IntrinsicHeight).first, matching: find.byType(FadeTransition)).first)
    .opacity
    .value;

void main() {
  // The test font is one em wide per character, which would wrap where the real fonts fit.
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
    final jwt = ['{"alg":"HS256"}', '{"sub":"1","exp":4102444800}', 'x']
        .map((s) => base64Url.encode(utf8.encode(s)).replaceAll('=', ''))
        .join('.');
    SharedPreferences.setMockInitialValues(
        {'auth_token': jwt, 'user_name': 'Rosa Real', 'home_onboarding_shown': true});
    _status = 200;
    _sessions = [];
    _hold = null;
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    ApiService.httpClient = MockClient((r) async {
      await _hold?.future;
      final body = switch (r.url.path) {
        '/categorias' => jsonEncode(_categories),
        '/preguntas' => jsonEncode(_questions),
        '/entrevistas/me' => jsonEncode(_sessions),
        _ => '[]',
      };
      return http.Response(body, r.url.path == '/categorias' ? _status : 200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    });
  });
  tearDown(() {
    ApiService.demo = false;
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
  });

  test('every category name has its icon', () {
    const icons = {
      'Desenvolupament Backend': AppIcons.code,
      'Desenvolupament Frontend': AppIcons.code,
      'Ciència de Dades i IA': AppIcons.bars,
      'DevOps i Sistemes': AppIcons.code,
      'Ciberseguretat': AppIcons.shield,
      'Recursos Humans': AppIcons.people,
      'Màrqueting Digital': AppIcons.camp,
      'Vendes i Comercial': AppIcons.camp,
      'Atenció al Client': AppIcons.people,
      'Finances i Comptabilitat': AppIcons.bank,
      'Gestió de Projectes': AppIcons.people,
      'Disseny UX/UI': AppIcons.design,
      'Logística i Operacions': AppIcons.swap,
      'Legal i Compliance': AppIcons.bal,
      'Entrevista General': AppIcons.work,
      // The demo's
      'Enginyeria de Software': AppIcons.code,
      'General': AppIcons.work,
      'Màrqueting': AppIcons.camp,
      'Finances': AppIcons.bank,
      'Recursos humans i administració de personal': AppIcons.people,
    };
    for (final MapEntry(key: name, value: icon) in icons.entries) {
      expect(AppIcons.forCategory(name), icon, reason: name);
    }
  });

  test('plain text has no accents, typed as one character or as two', () {
    expect(plainText('ÀÈÉÍÏÒÓÚÜÇ'), 'aeeiioouuc');
    expect(plainText('DISSE\u0300NY'), 'disseny');
  });

  testWidgets('the search ignores case and accents', (tester) async {
    await _open(tester);
    for (final typed in ['disseny', 'DISSÈNY', ' atencio ']) {
      await tester.enterText(find.byType(TextField), typed);
      await tester.pump();
      final name = typed.contains('atencio') ? 'Atenció al Client' : 'Disseny UX/UI';
      expect(find.text(name), findsOneWidget, reason: typed);
      expect(find.text('Finances'), findsNothing, reason: typed);
    }

    await tester.enterText(find.byType(TextField), 'astronomia');
    await tester.pump();
    expect(find.text('Cap categoria coincideix amb «astronomia»'), findsOneWidget);
    expect(find.text('Prova una paraula més curta o esborra la cerca.'), findsOneWidget);
    expect(find.text('Esborra la cerca'), findsOneWidget);
    expect(find.textContaining('per exemple:'), findsNothing);
    expect(find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'Com funciona?'), findsNothing);
    expect(tester.getSemantics(find.text('Cap categoria coincideix amb «astronomia»')), containsSemantics(isLiveRegion: true));

    // Move focus away from the search field before clearing so only _clearSearch can return it.
    final account = find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'El teu compte');
    Focus.of(tester.element(find.descendant(of: account, matching: find.byType(AppIcon)))).requestFocus();
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isFalse);

    await tester.tap(find.text('Esborra la cerca'));
    await tester.pump();
    expect(find.text('Disseny UX/UI'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);
  });

  testWidgets('figures line and best scores cover all four session cases', (tester) async {
    // 1. New account: no sessions
    await _open(tester);
    expect(find.text('Encara no has fet cap entrevista. És una sola pregunta.'), findsOneWidget);
    expect(find.text('Mostra l’historial'), findsNothing);
    expect(find.textContaining('Millor puntuació:'), findsNothing);

    // 2. Analysed sessions: mean, count, history link and best score per category
    await tester.pumpWidget(const SizedBox());
    _sessions = [
      _session(1, 2, 'completat', quality: 0.72),
      _session(2, 2, 'completat', quality: 0.64),
      _session(3, 4, 'completat', quality: 0.80),
      _session(4, 1, 'processant'),
      _session(5, 3, 'error'),
    ];
    await _open(tester);
    expect(find.text('Puntuació mitjana 72'), findsOneWidget);
    expect(find.text('3 sessions amb informe'), findsOneWidget);
    expect(find.text('Mostra l’historial'), findsOneWidget);
    expect(find.text('Millor puntuació: 72'), findsOneWidget);
    expect(find.text('Millor puntuació: 80'), findsOneWidget);
    expect(find.textContaining('Millor puntuació:'), findsNWidgets(2));

    // One analysed session reads as one.
    final several = _sessions;
    await tester.pumpWidget(const SizedBox());
    _sessions = [_session(1, 2, 'completat', quality: 0.72)];
    await _open(tester);
    expect(find.text('1 sessió amb informe'), findsOneWidget);
    _sessions = several;

    // Phone and sideways hide the session count, keep mean and link.
    for (final size in const [Size(390, 844), Size(844, 390)]) {
      await tester.pumpWidget(const SizedBox());
      await _open(tester, size: size);
      expect(find.text('Puntuació mitjana 72'), findsOneWidget);
      expect(find.text('3 sessions amb informe'), findsNothing);
      expect(find.text('Mostra l’historial'), findsOneWidget);
    }

    await tester.tap(find.text('Mostra l’historial'));
    await _settle(tester);
    expect(_address, '/profile?tab=informes');

    // 3. None analysed, one in progress
    await tester.pumpWidget(const SizedBox());
    _sessions = [_session(1, 2, 'processant'), _session(2, 3, 'error')];
    await _open(tester);
    expect(find.text('La primera resposta s’està analitzant.'), findsOneWidget);
    expect(find.text('Mostra l’historial'), findsOneWidget);
    expect(find.textContaining('Puntuació mitjana'), findsNothing);

    // 4. None analysed and none in progress (all failed)
    await tester.pumpWidget(const SizedBox());
    _sessions = [_session(1, 3, 'error')];
    await _open(tester);
    expect(find.text('Mostra l’historial'), findsOneWidget);
    expect(find.textContaining('Puntuació mitjana'), findsNothing);
    expect(find.textContaining('Encara no'), findsNothing);
    expect(find.textContaining('La primera resposta'), findsNothing);
  });

  testWidgets('sample question starts on General, follows hover and focus, and hides while loading', (tester) async {
    _hold = Completer<void>();
    await _open(tester);
    expect(find.textContaining('per exemple:'), findsNothing);
    _hold!.complete();
    await _settle(tester);

    expect(find.text('General, per exemple: «Explica un repte recent.»'), findsOneWidget);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(_card('Finances')));
    await tester.pump();
    expect(find.text('Finances, per exemple: «Com expliques un balanç?»'), findsOneWidget);

    // Moving off the card keeps the last sample.
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(find.text('Finances, per exemple: «Com expliques un balanç?»'), findsOneWidget);

    // Keyboard focus on another card updates the sample.
    bool focused() => Focus.of(tester.element(find.text('Disseny UX/UI'))).hasFocus;
    for (var i = 0; i < 10 && !focused(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(focused(), isTrue);
    expect(find.text('Disseny UX/UI, per exemple: «Com proves un disseny?»'), findsOneWidget);
  });

  testWidgets('a failed load says so, and trying again loads', (tester) async {
    _status = 500;
    await _open(tester);
    expect(find.text('No s’han pogut carregar les categories'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('General'), findsNothing);

    _status = 200;
    await tester.tap(find.text('Torna-ho a provar'));
    await _settle(tester);
    expect(find.text('No s’han pogut carregar les categories'), findsNothing);
    expect(find.text('General'), findsOneWidget);
  });

  testWidgets('loading: grey cards, a locked search, and the focus stays where the visitor took it', (tester) async {
    _hold = Completer<void>();
    await _open(tester);
    expect(find.text('Carregant les categories…'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    expect(_pulse(tester), 1, reason: 'reduced motion');
    // The line stands in the middle of its 44.
    final line = tester.getRect(find.text('Carregant les categories…'));
    expect(line.center.dy - tester.getRect(find.byType(TextField)).bottom, greaterThan(kTapTarget / 2));

    final account = find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'El teu compte');
    bool focused() => Focus.of(tester.element(find.descendant(of: account, matching: find.byType(AppIcon)))).hasFocus;
    for (var i = 0; i < 5 && !focused(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(focused(), isTrue);
    _hold!.complete();
    await _settle(tester);
    expect(find.text('General'), findsOneWidget);
    expect(focused(), isTrue);
  });

  testWidgets('the grey cards pulse', (tester) async {
    _hold = Completer<void>();
    await _open(tester, still: false);
    final first = _pulse(tester);
    await tester.pump(const Duration(milliseconds: 1200));
    expect(_pulse(tester), isNot(first));
    _hold!.complete();
    await _settle(tester);
  });

  testWidgets('a card under the mouse changes over a quarter of a second', (tester) async {
    await _open(tester, still: false);
    final rest = _box(tester, 'General');
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(_card('General')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 125));
    Color painted() => (tester
            .widget<DecoratedBox>(find.descendant(of: _card('General'), matching: find.byType(DecoratedBox)).first)
            .decoration as BoxDecoration)
        .color!;
    final half = painted();
    await tester.pump(const Duration(milliseconds: 200));
    expect(half, isNot(rest.color));
    expect(half, isNot(painted()));
  });

  testWidgets('a card opens its interview', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Atenció al Client'));
    await _settle(tester);
    expect(_address, '/interview/3?name=Atenci%C3%B3%20al%20Client');
  });

  testWidgets('a name has at most three lines, a description two', (tester) async {
    await _open(tester);
    expect(tester.widget<Text>(find.text('Atenció al Client')).maxLines, 3);
    expect(tester.widget<Text>(find.textContaining('fiscalitat')).maxLines, 2);
  });

  testWidgets('balanced card titles do not split a word that fits the card', (tester) async {
    ApiService.httpClient = MockClient((r) async => http.Response(
          r.url.path == '/categorias'
              ? jsonEncode([
                  {'id': 1, 'nom': 'Desenvolupament Backend', 'descripcio': 'API i servidors'},
                ])
              : '[]',
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ));
    await _open(tester, size: const Size(768, 1024));
    final box = tester.renderObject<RenderBox>(find.text('Desenvolupament Backend'));
    // Two lines of 16 * 1.3 (41.6 px), never wrapped into 3 or split mid-word into a narrower box.
    expect(box.size.width, greaterThanOrEqualTo(130));
    expect(box.size.height, lessThan(45));
  });

  testWidgets('the greeting has the first name, and no name in the demo', (tester) async {
    final greeting = RegExp(r'^(Bon dia|Bona tarda|Bona nit)$');
    await _open(tester);
    expect(find.textContaining(RegExp(r'^(Bon dia|Bona tarda|Bona nit), Rosa$')), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    ApiService.demo = true;
    await _open(tester);
    expect(find.textContaining(greeting), findsOneWidget);
    expect(find.textContaining('Rosa'), findsNothing);
    await tester.pump(const Duration(seconds: 1)); // the demo's tutorial opens after a short wait
  });

  testWidgets('a low desktop window has cards of 140', (tester) async {
    await _open(tester, size: const Size(1366, 650));
    expect(tester.getSize(_card('General')).height, 140);
    // Three columns, 16 apart, 780 in all.
    expect(tester.getTopLeft(_card('General')).dx - tester.getTopRight(_card('Disseny UX/UI')).dx, 16);
    expect(tester.getTopRight(_card('Atenció al Client')).dx - tester.getTopLeft(_card('Disseny UX/UI')).dx, 780);
  });

  testWidgets('a phone on its side has title and search left of two columns', (tester) async {
    await _open(tester, size: const Size(844, 390));
    final first = tester.getRect(_card('Disseny UX/UI'));
    final second = tester.getRect(_card('General'));
    final third = tester.getRect(_card('Atenció al Client'));
    expect(second.top, first.top);
    expect(third.left, first.left);
    expect(third.height, first.height, reason: 'all rows as high as the highest');
    expect(tester.getRect(find.byType(TextField)).right, lessThan(first.left));
  });

  for (final size in const [Size(1440, 900), Size(1366, 650), Size(768, 1024), Size(390, 844), Size(360, 740), Size(844, 390)]) {
    testWidgets('${size.width.toInt()}x${size.height.toInt()}: loading, the grid and the error fit', (tester) async {
      _hold = Completer<void>();
      await _open(tester, size: size);
      expect(tester.takeException(), isNull);
      _hold!.complete();
      await _settle(tester);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      _status = 500;
      await _open(tester, size: size);
      expect(find.byType(AppButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
