import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app/main.dart';
import 'package:app/screens/home_screen.dart';
import 'package:app/services/api_service.dart';
import 'package:app/services/demo_data.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/theme/motion.dart';
import 'package:app/widgets/app_button.dart';
import 'package:app/widgets/app_icons.dart';
import 'package:app/widgets/home_tutorial_overlay.dart';
import 'package:app/widgets/screen_title.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sizes = [
  Size(1440, 900),
  Size(1366, 650),
  Size(768, 1024),
  Size(390, 844),
  Size(360, 740),
  Size(844, 390),
  Size(320, 568),
];

final _realCategories = [
  ('Desenvolupament Backend', 'Arquitectura de servidors, bases de dades i lògica de negoci.'),
  ('Desenvolupament Frontend', 'Interfícies d’usuari, navegadors i frameworks client.'),
  ('Ciència de Dades i IA', 'Perfils analítics, aprenentatge automàtic i dades massives.'),
  ('DevOps i Sistemes', 'Desplegaments, automatització i infraestructura.'),
  ('Ciberseguretat', 'Sistemes, auditories i prevenció d’atacs.'),
  ('Recursos Humans', 'Selecció de personal, gestió del talent i clima laboral.'),
  ('Màrqueting Digital', 'Campanyes publicitàries, posicionament i xarxes socials.'),
  ('Vendes i Comercial', 'Negociació, tancament de vendes i captació de clients.'),
  ('Atenció al Client', 'Resolució d’incidències, empatia i suport.'),
  ('Finances i Comptabilitat', 'Pressupostos, balanços, fiscalitat i anàlisi financera.'),
  ('Gestió de Projectes', 'Metodologies àgils, control de temps, recursos i lideratge.'),
  ('Disseny UX/UI', 'Recerca amb usuaris, prototipatge i accessibilitat.'),
  ('Logística i Operacions', 'Cadena de subministrament, inventaris i rutes.'),
  ('Legal i Compliance', 'Normativa, contractes i protecció de dades.'),
  ('Entrevista General', 'Habilitats comunicatives, motivació i cultura d’empresa.'),
].indexed.map((entry) => <String, dynamic>{
  'id': entry.$1 + 1,
  'nom': entry.$2.$1,
  'descripcio': entry.$2.$2,
}).toList();

List<Map<String, dynamic>> _cats = _realCategories;
List<Map<String, dynamic>> _sessions = [];
Completer<void>? _hold;

Future<GoRouter> _open(
  WidgetTester tester, {
  Size size = const Size(1440, 900),
  bool still = true,
  String initial = '/home',
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(path: '/home', builder: (_, __) => HomeScreen(waitForTutorial: initial != '/home')),
      GoRoute(path: '/other', builder: (_, __) => const SizedBox()),
      GoRoute(path: '/interview/:id', builder: (_, __) => const SizedBox()),
      GoRoute(path: '/profile', builder: (_, __) => const SizedBox()),
    ],
  );
  await tester.pumpWidget(MaterialApp.router(
    theme: AppTheme.light(),
    routerConfig: router,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: still),
      child: MotionScope(notifier: EntrevistatApp.motionNotifier, child: child!),
    ),
  ));
  if (settle) await _settle(tester);
  return router;
}

Future<void> _settle(WidgetTester tester, [int ticks = 8]) async {
  for (var i = 0; i < ticks; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder _card() => find.byKey(const ValueKey('tutorial-card'));

Rect _target(WidgetTester tester, int step) {
  final overlay = tester.widget<HomeTutorialOverlay>(find.byType(HomeTutorialOverlay));
  final finder = find.byKey(overlay.steps[step].targetKey);
  final target = tester.getRect(finder);
  final RenderObject? viewport = RenderAbstractViewport.maybeOf(tester.renderObject(finder));
  if (viewport is RenderBox) {
    return target.intersect(viewport.localToGlobal(Offset.zero) & viewport.size);
  }
  return target;
}

String? _focused() {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) return null;
  String? text;
  void visit(Element element) {
    final w = element.widget;
    if (w is Text) text ??= w.data;
    element.visitChildren(visit);
  }

  context.visitChildElements(visit);
  return text;
}

double _cardOpacity(WidgetTester tester) =>
    tester.widget<FadeTransition>(find.ancestor(of: _card(), matching: find.byType(FadeTransition)).first).opacity.value;

RRect _holeRRect(WidgetTester tester) {
  final dynamic render = tester.renderObject(find.byWidgetPredicate((w) => w.runtimeType.toString() == '_SpotlightFrame'));
  return render.currentHole as RRect;
}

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
    final jwt = ['{"alg":"HS256"}', '{"sub":"1","exp":4102444800}', 'x']
        .map((s) => base64Url.encode(utf8.encode(s)).replaceAll('=', ''))
        .join('.');
    SharedPreferences.setMockInitialValues({'auth_token': jwt, 'user_name': 'Rosa Real', 'home_onboarding_shown': true});
    _cats = _realCategories;
    _sessions = [];
    _hold = null;
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    ApiService.httpClient = MockClient((r) async {
      await _hold?.future;
      final body = switch (r.url.path) {
        '/categorias' => jsonEncode(_cats),
        '/preguntas' => jsonEncode(DemoData.questions),
        '/entrevistas/me' => jsonEncode(_sessions),
        _ => '[]',
      };
      return http.Response(body, 200, headers: {'content-type': 'application/json; charset=utf-8'});
    });
  });

  tearDown(() {
    ApiService.demo = false;
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
  });

  for (final (size, demoCategories) in _sizes.expand((size) => [(size, false), (size, true)])) {
    final categories = demoCategories ? 'six demo' : '15 signed-in';
    testWidgets('${size.width.toInt()}x${size.height.toInt()}, $categories categories: card fits around all four targets',
        (tester) async {
      if (demoCategories) _cats = DemoData.categories;
      await _open(tester, size: size);
      await tester.tap(find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'Com funciona?'));
      await _settle(tester);

      for (var i = 0; i < 4; i++) {
        expect(find.text('${i + 1} de 4'), findsOneWidget);
        expect(find.text('Anterior'), i == 0 ? findsNothing : findsOneWidget);
        expect(find.text(i == 3 ? 'Tanca' : 'Omet'), findsOneWidget);
        expect(find.text(i == 3 ? 'Entesos' : 'Següent'), findsOneWidget);

        final card = tester.getRect(_card());
        expect(card.left, greaterThanOrEqualTo(0), reason: 'step ${i + 1} left');
        expect(card.top, greaterThanOrEqualTo(0), reason: 'step ${i + 1} top');
        expect(card.right, lessThanOrEqualTo(size.width), reason: 'step ${i + 1} right');
        expect(card.bottom, lessThanOrEqualTo(size.height), reason: 'step ${i + 1} bottom');
        expect(card.width, greaterThanOrEqualTo(200), reason: 'step ${i + 1} visible width');
        expect(card.height, greaterThanOrEqualTo(100), reason: 'step ${i + 1} visible height');

        final target = _target(tester, i);
        expect(target.isEmpty, isFalse, reason: 'step ${i + 1} has a visible target');
        expect(_holeRRect(tester).contains(target.center), isTrue, reason: 'step ${i + 1} spotlights its target');
        if (i == 2) expect(_holeRRect(tester).height, greaterThanOrEqualTo(60), reason: 'a category row shows');
        expect(card.overlaps(target), isFalse, reason: 'step ${i + 1} overlaps target at $size ($card vs $target)');

        await tester.tap(find.text(i == 3 ? 'Entesos' : 'Següent'));
        await _settle(tester);
      }
      expect(find.text('1 de 4'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('at 400 % zoom the card scrolls to its buttons', (tester) async {
    await _open(tester, size: const Size(320, 200));
    await tester.tap(find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'Com funciona?'));
    await _settle(tester);
    await tester.ensureVisible(find.text('Omet'));
    await _settle(tester);
    await tester.tap(find.text('Omet'));
    await _settle(tester);
    expect(_card(), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keyboard navigation, Escape, and closing at every step work', (tester) async {
    await _open(tester);
    final help = find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'Com funciona?');
    Focus.of(tester.element(find.descendant(of: help, matching: find.byType(AppIcon)))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _settle(tester);

    expect(_focused(), 'Següent');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _settle(tester);
    expect(find.text('2 de 4'), findsOneWidget);
    expect(_focused(), 'Següent');

    // Tab stays inside the tutorial and can activate Anterior.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(_focused(), 'Anterior');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _settle(tester);
    expect(find.text('1 de 4'), findsOneWidget);
    expect(_focused(), 'Següent');

    // Escape closes and returns focus to the opener.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settle(tester);
    expect(find.text('1 de 4'), findsNothing);
    expect(Focus.of(tester.element(find.descendant(of: help, matching: find.byType(AppIcon)))).hasFocus, isTrue);

    // Closable at every step via Omet / Tanca.
    for (var step = 0; step < 4; step++) {
      await tester.tap(help);
      await _settle(tester);
      for (var j = 0; j < step; j++) {
        await tester.tap(find.text('Següent'));
        await _settle(tester);
      }
      await tester.tap(find.text(step == 3 ? 'Tanca' : 'Omet'));
      await _settle(tester);
      expect(_card(), findsNothing);
    }
  });

  testWidgets('persistence: signed-in stores home_onboarding_shown, demo stores nothing', (tester) async {
    SharedPreferences.setMockInitialValues({'auth_token': 'x', 'user_name': 'Rosa Real'});
    await _open(tester);
    expect(find.text('1 de 4'), findsOneWidget);
    await tester.tap(find.text('Omet'));
    await _settle(tester);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('home_onboarding_shown'), isTrue);

    // Demo opens once per session and writes nothing to SharedPreferences.
    await tester.pumpWidget(const SizedBox());
    SharedPreferences.setMockInitialValues({});
    ApiService.demo = true;
    await _open(tester);
    expect(find.text('1 de 4'), findsOneWidget);
    await tester.tap(find.text('Omet'));
    await _settle(tester);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);

    // Leaving and returning in the demo does not re-open it automatically.
    await tester.pumpWidget(const SizedBox());
    await _open(tester);
    expect(find.text('1 de 4'), findsNothing);
    // Help button can still open it manually.
    await tester.tap(find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'Com funciona?'));
    await _settle(tester);
    expect(find.text('1 de 4'), findsOneWidget);
  });

  testWidgets('not offered while loading, on empty search, or with no categories; offered on new account',
      (tester) async {
    _hold = Completer<void>();
    await _open(tester);
    expect(find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'Com funciona?'), findsNothing);
    _hold!.complete();
    await _settle(tester);

    // New account: offered and all 4 targets exist.
    expect(find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'Com funciona?'), findsOneWidget);

    // Empty search: not offered.
    await tester.enterText(find.byType(TextField), 'astronomia');
    await tester.pump();
    expect(find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'Com funciona?'), findsNothing);

    // Empty categories on load: neither auto-opened nor offered.
    await tester.pumpWidget(const SizedBox());
    SharedPreferences.setMockInitialValues({'auth_token': 'x', 'user_name': 'Rosa'});
    _cats = [];
    await _open(tester);
    expect(find.text('1 de 4'), findsNothing);
    expect(find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'Com funciona?'), findsNothing);
  });

  testWidgets('resizing the window repositions the coach card without overlapping the target', (tester) async {
    await _open(tester, size: const Size(1440, 900));
    await tester.tap(find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'Com funciona?'));
    await _settle(tester);
    await tester.tap(find.text('Següent'));
    await _settle(tester);
    await tester.tap(find.text('Següent'));
    await _settle(tester);

    tester.view.physicalSize = const Size(360, 740);
    await _settle(tester);
    expect(tester.getRect(_card()).right, lessThanOrEqualTo(360));
    expect(tester.getRect(_card()).bottom, lessThanOrEqualTo(740));
    expect(tester.getRect(_card()).bottom, lessThan(_target(tester, 2).top));

    tester.view.physicalSize = const Size(844, 390);
    await _settle(tester);
    expect(tester.getRect(_card()).right, lessThan(_target(tester, 2).left));
    expect(tester.getRect(_card()).bottom, lessThanOrEqualTo(390));
    expect(_holeRRect(tester).contains(_target(tester, 2).center), isTrue);
  });

  testWidgets('Help brings the greeting back into view when the header clips it', (tester) async {
    await _open(tester, size: const Size(360, 740));
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    scroll.position.jumpTo(40);
    await tester.pump();
    expect(tester.getTopLeft(find.byType(ScreenTitle)).dy, lessThan(56));

    await tester.tap(find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'Com funciona?'));
    await _settle(tester);
    expect(tester.getTopLeft(find.byType(ScreenTitle)).dy, greaterThanOrEqualTo(56));
    expect(_holeRRect(tester).top, greaterThanOrEqualTo(56));
  });

  testWidgets('first arrival is immediate, in-app arrival waits, and leaving cancels it', (tester) async {
    SharedPreferences.setMockInitialValues({'auth_token': 'x', 'user_name': 'Rosa Real'});
    await _open(tester, still: false, settle: false);
    await _settle(tester, 3);
    expect(_card(), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    SharedPreferences.setMockInitialValues({'auth_token': 'x', 'user_name': 'Rosa Real'});
    final router = await _open(tester, still: false, initial: '/other');
    router.go('/home');
    await _settle(tester, 4);
    expect(_card(), findsNothing);
    router.go('/other');
    await _settle(tester);
    expect(_card(), findsNothing);
    expect((await SharedPreferences.getInstance()).containsKey('home_onboarding_shown'), isFalse);

    router.go('/home');
    await _settle(tester, 4);
    expect(_card(), findsNothing);
    await _settle(tester, 4);
    expect(_card(), findsOneWidget);
  });

  testWidgets('spotlight hole moves in 500 ms and card fades in 300 ms after 220 ms; instant when still',
      (tester) async {
    await _open(tester, still: false);
    await tester.tap(find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'Com funciona?'));
    await _settle(tester);
    final step1Hole = _holeRRect(tester);

    await tester.tap(find.text('Següent'));
    await tester.pump();
    // At 250 ms: hole is half-way between step 1 and step 2, card is still waiting for its 220 ms delay + fade.
    await tester.pump(const Duration(milliseconds: 250));
    final midHole = _holeRRect(tester);
    expect(midHole.top, greaterThan(step1Hole.top));
    // At 370 ms (220 + 150): card opacity is half-way between 0 and 1.
    await tester.pump(const Duration(milliseconds: 120));
    expect(_cardOpacity(tester), inExclusiveRange(0, 1));
    await _settle(tester);
    final step2Hole = _holeRRect(tester);
    expect(midHole.top, lessThan(step2Hole.top));
    expect(_cardOpacity(tester), 1);

    // With disableAnimations, first frame after Següent is at the final state.
    await tester.pumpWidget(const SizedBox());
    await _open(tester, still: true);
    await tester.tap(find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'Com funciona?'));
    await tester.pump();
    await tester.pump();
    expect(_cardOpacity(tester), 1);
    await tester.tap(find.text('Següent'));
    await tester.pump();
    expect(_holeRRect(tester), step2Hole);
    expect(_cardOpacity(tester), 1);
  });
}
