import 'package:app/theme/app_theme.dart';
import 'package:app/widgets/app_button.dart';
import 'package:app/widgets/app_dialog.dart';
import 'package:app/widgets/app_pressable.dart';
import 'package:app/widgets/app_toast.dart';
import 'package:app/widgets/onboarding_dialog.dart';
import 'package:app/widgets/step_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// A page with one button that runs [open].
Widget _app(void Function(BuildContext) open, {bool still = false}) => MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: still),
        child: child!,
      ),
      home: Scaffold(
        body: Center(child: Builder(builder: (context) => AppButton('Obre', onPressed: () => open(context)))),
      ),
    );

/// Opens with the keyboard: a tap does not give the opener the focus.
Future<void> _open(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  await tester.pumpAndSettle();
}

/// The text of the button that has the focus.
String? _focused() {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) return null;
  String? text;
  void visit(Element element) {
    final widget = element.widget;
    if (widget is Text) text ??= widget.data;
    element.visitChildren(visit);
  }

  context.visitChildElements(visit);
  return text;
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

/// Opacity of the fade around [finder], the nearest one.
double _fade(WidgetTester tester, Finder finder) =>
    tester.widget<FadeTransition>(find.ancestor(of: finder, matching: find.byType(FadeTransition)).first).opacity.value;

double _opacity(WidgetTester tester, Finder finder) =>
    tester.widget<Opacity>(find.ancestor(of: finder, matching: find.byType(Opacity)).last).opacity;

/// Whether a scrim is painted: the barriers of the routes that have a colour.
int _scrims(WidgetTester tester) => tester
    .widgetList<ColoredBox>(find.descendant(of: find.byType(AnimatedModalBarrier), matching: find.byType(ColoredBox)))
    .where((box) => box.color.a > 0)
    .length;

Future<void> _dialog(BuildContext context, {bool backdrop = false, Color? barrier}) => showAppDialog<void>(
      context,
      closeOnBackdrop: backdrop,
      barrierColor: barrier,
      child: AppDialog(
        label: 'Títol',
        child: Column(children: [
          const Text('Cos'),
          AppButton('Un', autofocus: true, onPressed: () {}),
          AppButton('Dos', onPressed: () {}),
        ]),
      ),
    );

const _steps = [
  StepCard(title: 'Primer', body: Text('u'), picture: SizedBox(height: 40, child: Text('dibuix'))),
  StepCard(title: 'Segon', body: Text('dos'), picture: SizedBox(height: 40, child: Text('dibuix'))),
  StepCard(title: 'Tercer', body: Text('tres')),
];

void _size(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('Escape closes and the focus returns to the opener', (tester) async {
    await tester.pumpWidget(_app(_dialog));
    await _open(tester);
    expect(_focused(), 'Un');
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.text('Cos'), findsNothing);
    expect(_focused(), 'Obre');
  });

  testWidgets('Tab stays inside', (tester) async {
    await tester.pumpWidget(_app(_dialog));
    await _open(tester);
    for (final next in ['Dos', 'Un', 'Dos']) {
      await _key(tester, LogicalKeyboardKey.tab);
      expect(_focused(), next);
    }
    // The test platform stays inside by itself; the web does only with this.
    expect(ModalRoute.of(tester.element(find.text('Cos')))!.traversalEdgeBehavior, TraversalEdgeBehavior.closedLoop);
  });

  testWidgets('the backdrop closes only where allowed', (tester) async {
    for (final allowed in [false, true]) {
      await tester.pumpWidget(_app((context) => _dialog(context, backdrop: allowed)));
      await tester.tap(find.byType(AppButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cos'));
      await tester.pumpAndSettle();
      expect(find.text('Cos'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('Cos'), allowed ? findsNothing : findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a transparent barrier paints no scrim and Escape still closes', (tester) async {
    for (final barrier in [null, Colors.transparent]) {
      await tester.pumpWidget(_app((context) => _dialog(context, barrier: barrier)));
      await tester.tap(find.byType(AppButton));
      await tester.pumpAndSettle();
      expect(_scrims(tester), barrier == null ? 1 : 0);
      await _key(tester, LogicalKeyboardKey.escape);
      expect(find.text('Cos'), findsNothing);
    }
  });

  testWidgets('a dialog fades in .35 s and out .2 s, at once with reduced motion', (tester) async {
    await tester.pumpWidget(_app(_dialog));
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 175));
    expect(_fade(tester, find.text('Cos')), inExclusiveRange(0, 1));
    await tester.pump(const Duration(milliseconds: 125));
    expect(_fade(tester, find.text('Cos')), lessThan(1));
    await tester.pumpAndSettle();
    expect(_fade(tester, find.text('Cos')), 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_fade(tester, find.text('Cos')), inExclusiveRange(0, 1));
    await tester.pump(const Duration(milliseconds: 90));
    expect(find.text('Cos'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pump();
    expect(find.text('Cos'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(_dialog, still: true));
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    await tester.pump();
    expect(_fade(tester, find.text('Cos')), 1);
  });

  testWidgets('a dialog names itself and hides the page behind it', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app(_dialog));
    await _open(tester);
    expect(find.semantics.byLabel('Títol'), findsOne);
    expect(tester.getSemantics(find.byType(AppDialog)), containsSemantics(label: 'Títol', scopesRoute: true, namesRoute: true));
    expect(find.semantics.byLabel('Obre'), findsNothing);
    semantics.dispose();
  });

  testWidgets('confirm: the focus is on keep, and only confirm answers true', (tester) async {
    bool? answer;
    await tester.pumpWidget(_app((context) async {
      answer = await confirmDialog(context, title: 'Segur?', body: 'No es pot desfer.', keep: 'Conserva', confirm: 'Elimina');
    }));
    await _open(tester);
    expect(_focused(), 'Conserva');
    await _key(tester, LogicalKeyboardKey.enter);
    expect(answer, false);

    await _key(tester, LogicalKeyboardKey.enter);
    await _key(tester, LogicalKeyboardKey.escape);
    expect(answer, false);

    await _key(tester, LogicalKeyboardKey.enter);
    await tester.tap(find.text('Elimina'));
    await tester.pumpAndSettle();
    expect(answer, true);
  });

  testWidgets('confirm on a phone: the buttons are stacked, each as wide as the dialog', (tester) async {
    _size(tester, const Size(360, 740));
    await tester.pumpWidget(_app((context) => confirmDialog(
          context,
          title: 'Vols eliminar el compte?',
          body: 'S’esborraran el perfil i tots els informes. No es pot desfer.',
          keep: 'Conserva el compte',
          confirm: 'Elimina el compte',
        )));
    await tester.tap(find.byType(AppButton));
    await tester.pumpAndSettle();
    Rect button(String text) => tester.getRect(find.widgetWithText(AppButton, text));
    expect(button('Conserva el compte').width, button('Elimina el compte').width);
    expect(button('Elimina el compte').width, 360 - 32 - 2 * 29);
    expect(button('Conserva el compte').bottom, lessThan(button('Elimina el compte').top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('steps: the buttons, the position and the focus follow the card', (tester) async {
    final semantics = tester.ensureSemantics();
    var done = 0;
    await tester.pumpWidget(_app((context) => StepDialog(steps: _steps, onDone: () => done++).show(context)));
    await _open(tester);
    expect(find.semantics.byLabel('Pas 1 de 3'), findsOne);
    expect(find.semantics.byLabel('Pas 1 de 3').evaluate().single, containsSemantics(isLiveRegion: true));
    expect(find.text('Anterior'), findsNothing);
    expect(find.text('Omet'), findsOneWidget);
    expect(_focused(), 'Següent');

    await _key(tester, LogicalKeyboardKey.enter);
    expect(find.semantics.byLabel('Pas 2 de 3'), findsOne);
    expect(find.text('Segon'), findsOneWidget);
    expect(_focused(), 'Següent');
    // By keyboard, so that "Anterior" has the focus when it goes away.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
    for (var i = 0; i < 3 && _focused() != 'Anterior'; i++) {
      await _key(tester, LogicalKeyboardKey.tab);
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
    expect(_focused(), 'Anterior');
    await _key(tester, LogicalKeyboardKey.enter);
    expect(find.text('Primer'), findsOneWidget);
    expect(_focused(), 'Següent');

    await _key(tester, LogicalKeyboardKey.enter);
    await _key(tester, LogicalKeyboardKey.enter);
    expect(find.text('Omet'), findsNothing);
    expect(find.text('Tanca'), findsOneWidget);
    expect(_focused(), 'Comença');
    await _key(tester, LogicalKeyboardKey.enter);
    expect(find.byType(StepDialog), findsNothing);
    expect(done, 1);
    expect(_focused(), 'Obre');

    // Leaving in any other way is not "done".
    await _key(tester, LogicalKeyboardKey.enter);
    await tester.tap(find.text('Omet'));
    await tester.pumpAndSettle();
    expect(find.byType(StepDialog), findsNothing);
    expect(done, 1);
    semantics.dispose();
  });

  testWidgets('a card that scrolls: the next one starts at its top', (tester) async {
    _size(tester, const Size(844, 390));
    final tall = [
      for (final title in ['Primer', 'Segon']) StepCard(title: title, body: const SizedBox(height: 600)),
    ];
    await tester.pumpWidget(_app((context) => StepDialog(steps: tall).show(context)));
    await tester.tap(find.byType(AppButton));
    await tester.pumpAndSettle();
    final top = tester.getTopLeft(find.text('Primer'));
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Primer')).dy, lessThan(top.dy - 200));
    await tester.tap(find.text('Següent'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Segon')).dy, top.dy);
  });

  testWidgets('a step change fades the text over 260 ms, at once with reduced motion', (tester) async {
    for (final still in [false, true]) {
      await tester.pumpWidget(_app((context) => const StepDialog(steps: _steps).show(context), still: still));
      await tester.tap(find.byType(AppButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Següent'));
      await tester.pump();
      if (!still) {
        await tester.pump(const Duration(milliseconds: 130));
        expect(_opacity(tester, find.text('Segon')), inExclusiveRange(0, 1));
        await tester.pumpAndSettle();
      }
      expect(_opacity(tester, find.text('Segon')), 1);
      await tester.pumpWidget(const SizedBox());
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
    testWidgets('interview cards at ${size.width.toInt()}x${size.height.toInt()}: nothing overflows', (tester) async {
      _size(tester, size);
      await tester.pumpWidget(_app(showOnboardingDialog));
      await tester.tap(find.byType(AppButton));
      await tester.pumpAndSettle();
      final card = tester.getRect(find.byType(AppDialog));
      expect(card.width, size.width < 512 ? size.width - 32 : 480);
      expect(card.height, lessThanOrEqualTo(size.height - 24));
      for (var step = 1; step <= 4; step++) {
        // The buttons are in view without scrolling.
        final primary = find.byKey(const ValueKey('primary'));
        expect(card.contains(tester.getRect(primary).bottomRight), isTrue);
        expect(tester.takeException(), isNull);
        await tester.tap(primary);
        await tester.pumpAndSettle();
      }
      expect(find.byType(StepDialog), findsNothing);
    });
  }

  testWidgets('a picture is left out on a phone on its side; a wide dialog is wider', (tester) async {
    for (final (size, width, picture) in [(const Size(844, 390), 720.0, 0), (const Size(1440, 900), 560.0, 1)]) {
      _size(tester, size);
      await tester.pumpWidget(_app((context) => const StepDialog(steps: _steps, wide: true).show(context)));
      await tester.tap(find.byType(AppButton));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(AppDialog)).width, width);
      expect(find.text('dibuix'), findsNWidgets(picture));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a toast stays 3.6 s, is announced, and a new one takes its place', (tester) async {
    final semantics = tester.ensureSemantics();
    var n = 0;
    await tester.pumpWidget(_app((context) => showToast(context, 'Avís ${++n}')));
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(_opacity(tester, find.text('Avís 1')), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(_opacity(tester, find.text('Avís 1')), 1);
    expect(tester.getSemantics(find.text('Avís 1')), containsSemantics(label: 'Avís 1', isLiveRegion: true));
    // A click on it goes to what lies under it.
    final hit = tester.hitTestOnBinding(tester.getCenter(find.text('Avís 1')));
    expect(hit.path.map((entry) => entry.target), isNot(contains(tester.renderObject(find.text('Avís 1')))));

    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.byType(AppButton));
    await tester.pumpAndSettle();
    expect(find.text('Avís 1'), findsNothing);
    // The first one's time is over now; the second stays for its own.
    await tester.pump(const Duration(milliseconds: 3000));
    expect(find.text('Avís 2'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Avís 2'), findsNothing);
    semantics.dispose();
  });

  testWidgets('a toast is in the root overlay, and shows at once with reduced motion', (tester) async {
    await tester.pumpWidget(_app((context) => showToast(context, 'Avís'), still: true));
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    await tester.pump();
    expect(_opacity(tester, find.text('Avís')), 1);
    // It outlives the screen that said it.
    tester.state<NavigatorState>(find.byType(Navigator)).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const SizedBox()),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppPressable), findsNothing);
    expect(find.text('Avís'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 3600));
    expect(find.text('Avís'), findsNothing);
  });
}
