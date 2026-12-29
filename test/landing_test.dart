import 'dart:io';

import 'package:app/main.dart';
import 'package:app/screens/landing_screen.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/theme/motion.dart';
import 'package:app/widgets/app_button.dart';
import 'package:app/widgets/app_pressable.dart';
import 'package:app/widgets/floating_glass_card.dart';
import 'package:app/widgets/step_dialog.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sizes = [Size(1440, 900), Size(1366, 650), Size(768, 1024), Size(390, 844), Size(360, 740), Size(844, 390)];
const _chip = 'Rellevància de resposta';
const _note = 'La demo no demana compte i no grava ni puja res.';

late GoRouter _router;

Future<void> _open(WidgetTester tester, {Size size = const Size(1440, 900), bool still = false}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _router = GoRouter(
    initialLocation: '/landing',
    routes: [
      GoRoute(path: '/landing', builder: (_, __) => const LandingScreen()),
      for (final path in ['/login', '/demo/home', '/faq', '/privacy'])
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
}

/// The background loops, so pumpAndSettle would not return.
Future<void> _wait(WidgetTester tester, [int ms = 5000]) async {
  await tester.pump();
  await tester.pump(Duration(milliseconds: ms));
}

double _opacity(WidgetTester tester, String text) =>
    tester.widget<FadeTransition>(find.ancestor(of: find.text(text), matching: find.byType(FadeTransition)).first)
        .opacity
        .value;

double _chipAt(WidgetTester tester) => tester.getTopLeft(find.text(_chip).first).dx;

const _stepTitles = ['Com funciona', 'Una resposta, tres lectures', 'Què canvia a la demo?', 'Com està fet?'];

/// The button or link that has the focus, by its text.
String? _focused() {
  String? text;
  void visit(Element element) {
    final widget = element.widget;
    if (widget is Text) text ??= widget.data;
    element.visitChildren(visit);
  }

  FocusManager.instance.primaryFocus?.context?.visitChildElements(visit);
  return text;
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await _wait(tester, 500);
}

/// Tabs to the control with [text].
Future<void> _tabTo(WidgetTester tester, String text) async {
  for (var i = 0; i < 20 && _focused() != text; i++) {
    await _key(tester, LogicalKeyboardKey.tab);
  }
  expect(_focused(), text);
}

Finder get _footerLink => find.widgetWithText(AppPressable, 'Com funciona');

void main() {
  // The test font is one em wide per character, which would wrap where the real fonts do not.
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
  tearDown(() => EntrevistatApp.motionNotifier.paused = false);

  for (final size in _sizes) {
    for (final still in [false, true]) {
      testWidgets('${size.width.toInt()}x${size.height.toInt()}${still ? ', reduced motion' : ''}: the layout',
          (tester) async {
        await _open(tester, size: size, still: still);
        await _wait(tester);
        expect(tester.takeException(), isNull);

        final decorated = size.width > 1160 && size.height > 640;
        expect(find.byType(FloatingGlassCard), findsNWidgets(decorated ? 6 : 0));
        expect(find.text('Feedback'), decorated ? findsOneWidget : findsNothing);

        // A list that stands still has no copies; on a phone it goes below everything.
        expect(find.text(_chip), findsNWidgets(still ? 1 : 2));
        final chips = tester.getTopLeft(find.text(_chip).first).dy;
        final last = still && (size.width <= 700 || size.height <= 500);
        expect(chips > tester.getTopLeft(find.text(_note)).dy, last);

        final start = tester.getRect(find.widgetWithText(AppButton, 'Comença ara'));
        final demo = tester.getRect(find.widgetWithText(AppButton, 'Entra a la demo'));
        if (size.width <= 360) {
          expect(demo.top, greaterThan(start.bottom));
          expect(demo.width, start.width);
          expect(start.width, size.width - 40);
        } else {
          expect(demo.center.dy, start.center.dy);
        }

        if (size == const Size(1440, 900) || size == const Size(390, 844)) {
          expect(tester.state<ScrollableState>(find.byType(Scrollable).first).position.maxScrollExtent, 0);
        }
      });
    }
  }

  testWidgets('the text and the cards come in one group after another', (tester) async {
    await _open(tester);
    await _wait(tester, 400);
    final groups = [
      _opacity(tester, 'Entrevista’t'),
      _opacity(tester, _chip),
      _opacity(tester, 'Comença ara'),
      _opacity(tester, _note),
    ];
    expect(groups[0], allOf(greaterThan(groups[1]), lessThan(1)));
    expect(groups[1], greaterThan(groups[2]));
    expect(groups[2], greaterThan(0));
    expect(groups[3], 0);
    expect(_opacity(tester, 'Quines són les teves principals fortaleses?'), 0);

    await tester.pump(const Duration(milliseconds: 1000)); // 1.4 s: the first card is half way in
    expect(_opacity(tester, 'Quines són les teves principals fortaleses?'), allOf(greaterThan(0), lessThan(1)));
    expect(_opacity(tester, 'Explica’m un repte que hagis resolt recentment.'), 0);
    expect(_opacity(tester, _note), 1);

    await tester.pump(const Duration(seconds: 3));
    expect(_opacity(tester, 'Explica’m un repte que hagis resolt recentment.'), 1);
  });

  testWidgets('with reduced motion all is there in the first frame and nothing moves', (tester) async {
    await _open(tester, still: true);
    for (final text in ['Entrevista’t', _chip, _note, 'Explica’m un repte que hagis resolt recentment.']) {
      expect(_opacity(tester, text), 1);
    }
    await _wait(tester);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('each card has a round and a start of its own', (tester) async {
    await _open(tester);
    final cards = tester.widgetList<FloatingGlassCard>(find.byType(FloatingGlassCard)).toList();
    expect([for (final c in cards) c.period.inSeconds], [22, 24, 26, 28, 30, 32]);
    expect([for (final c in cards) c.delay.inSeconds], [0, 5, 10, 15, 20, 25]);
    await _wait(tester);
  });

  testWidgets('the chips run, stop under the pointer and stop with the pause button', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    await _wait(tester);
    expect(find.bySemanticsLabel(RegExp('^Què mesura l’informe: $_chip, .*, Estabilitat emocional\$')), findsOneWidget);

    var at = _chipAt(tester);
    await _wait(tester, 1000);
    expect(_chipAt(tester), lessThan(at));

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byType(ShaderMask)));
    await tester.pump();
    at = _chipAt(tester);
    await _wait(tester, 1000);
    expect(_chipAt(tester), at);

    await mouse.moveTo(Offset.zero);
    await _wait(tester, 1000);
    await _wait(tester, 1000);
    expect(_chipAt(tester), lessThan(at));

    await tester.tap(find.byWidgetPredicate((w) => w is AppIconButton && w.label == 'Atura el moviment'));
    await _wait(tester, 100);
    at = _chipAt(tester);
    await _wait(tester, 1000);
    expect(_chipAt(tester), at);
    expect((await SharedPreferences.getInstance()).getBool('motion_paused'), isTrue);
    semantics.dispose();
  });

  testWidgets('"Com funciona": four steps by keyboard alone, and the last one leads into the demo', (tester) async {
    await _open(tester);
    await _wait(tester);
    await _tabTo(tester, 'Com funciona');
    await _key(tester, LogicalKeyboardKey.enter);
    for (final (i, title) in _stepTitles.indexed) {
      final dialog = find.byType(StepDialog);
      expect(find.descendant(of: dialog, matching: find.text(title)), findsOneWidget);
      expect(_focused(), i == 3 ? 'Entra a la demo' : 'Següent');
      await _key(tester, LogicalKeyboardKey.enter);
    }
    expect(find.byType(StepDialog), findsNothing);
    expect(_router.routerDelegate.currentConfiguration.uri.toString(), '/demo/home');
  });

  for (final (way, close) in <(String, Future<void> Function(WidgetTester))>[
    ('Escape', (tester) => _key(tester, LogicalKeyboardKey.escape)),
    ('Tanca', (tester) async {
      await tester.tap(find.text('Tanca'));
      await _wait(tester, 500);
    }),
    ('a click beside it', (tester) async {
      await tester.tapAt(const Offset(10, 10));
      await _wait(tester, 500);
    }),
  ]) {
    testWidgets('"Com funciona" closes with $way, and the focus returns to the link', (tester) async {
      await _open(tester);
      await _wait(tester);
      await tester.tap(_footerLink);
      await _wait(tester, 500);
      expect(find.byType(StepDialog), findsOneWidget);
      await close(tester);
      expect(find.byType(StepDialog), findsNothing);
      expect(_focused(), 'Com funciona');
    });
  }

  testWidgets('"Com funciona": the comparison names its rows and columns, at every size', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final size in _sizes) {
      await _open(tester, size: size, still: true);
      await _wait(tester);
      await tester.tap(_footerLink);
      await _wait(tester, 500);
      for (var step = 0; step < 4; step++) {
        expect(tester.takeException(), isNull, reason: '$size, step ${step + 1}');
        if (step == 2) {
          for (final head in ['Aspecte', 'Demo', 'Amb compte', 'Càmera', 'Resultats', 'Informe PDF']) {
            expect(tester.getSemantics(find.bySemanticsLabel(head)), containsSemantics(isHeader: true), reason: head);
          }
          expect(tester.getSemantics(find.text('No s’activa')), isNot(containsSemantics(isHeader: true)));
        }
        if (step < 3) {
          await tester.tap(find.text('Següent'));
          await _wait(tester, 500);
        }
      }
      expect(find.text('Mira el codi a GitHub'), findsOneWidget);
      await tester.tap(find.text('Tanca'));
      await _wait(tester, 500);
    }
    semantics.dispose();
  });

  for (final (label, address) in [
    ('Comença ara', '/login?mode=register'),
    ('Entra a la demo', '/demo/home'),
    ('Inicia sessió', '/login'),
    ('FAQ', '/faq'),
    ('Política de privacitat', '/privacy'),
  ]) {
    testWidgets('$label goes to $address', (tester) async {
      await _open(tester);
      await _wait(tester);
      await tester.tap(find.text(label));
      await _wait(tester, 500);
      expect(_router.routerDelegate.currentConfiguration.uri.toString(), address);
    });
  }
}
