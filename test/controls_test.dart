import 'package:app/theme/app_colors.dart';
import 'package:app/services/web_bridge.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/theme/motion.dart';
import 'package:app/widgets/app_button.dart';
import 'package:app/widgets/app_field.dart';
import 'package:app/widgets/app_icons.dart';
import 'package:app/widgets/app_pressable.dart';
import 'package:app/widgets/segmented.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget child, {ThemeData? theme, bool still = false}) => MaterialApp(
      theme: theme ?? AppTheme.light(),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: Scaffold(body: Center(child: SizedBox(width: 320, child: Column(children: [child])))),
        ),
      ),
    );

Finder _inside(Type owner, Type type) => find.descendant(of: find.byType(owner), matching: find.byType(type));

/// Fill of the animated box of [owner], as it is painted now.
BoxDecoration _box(WidgetTester tester, Type owner) =>
    tester.widget<Container>(_inside(owner, Container).first).decoration! as BoxDecoration;

BoxBorder _border(WidgetTester tester) =>
    (tester.widget<Container>(_inside(AppField, Container).first).foregroundDecoration! as BoxDecoration).border!;

Finder get _ring => find.descendant(
      of: find.byType(AppField),
      matching: find.byWidgetPredicate((w) => w is CustomPaint && w.foregroundPainter is FocusRing),
    );

Future<TestGesture> _mouse(WidgetTester tester) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: Offset.zero);
  addTearDown(mouse.removePointer);
  return mouse;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // The test platform starts as a touch device, which shows no focus and no hover.
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
  });
  tearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);

  test('every icon draws inside its 24 by 24 square', () {
    for (final icon in AppIcons.values) {
      final metrics = parseSvgPath(icon.data).computeMetrics().toList();
      expect(metrics, isNotEmpty, reason: icon.name);
      for (final metric in metrics) {
        for (var at = 0.0; at <= metric.length; at += .25) {
          final point = metric.getTangentForOffset(at)!.position;
          expect(point.dx, inInclusiveRange(0, 24), reason: icon.name);
          expect(point.dy, inInclusiveRange(0, 24), reason: icon.name);
        }
      }
    }
  });

  final controls = <String, Widget Function(VoidCallback?)>{
    'primary button': (f) => AppButton('Desa', onPressed: f),
    'outline button': (f) => AppButton('Desa', onPressed: f, kind: AppButtonKind.outline),
    'text button': (f) => AppButton('Desa', onPressed: f, kind: AppButtonKind.text),
    'icon button': (f) => AppIconButton(AppIcons.close, label: 'Desa', onPressed: f),
    'link': (f) => AppLink('Desa', onPressed: f),
  };

  for (final MapEntry(key: name, value: build) in controls.entries) {
    testWidgets('$name: tap, Enter and Space press once; beside it nothing does', (tester) async {
      final semantics = tester.ensureSemantics();
      var presses = 0;
      await tester.pumpWidget(_app(build(() => presses++)));
      final control = find.byType(AppPressable);

      await tester.tap(control);
      expect(presses, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(presses, 2);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(presses, 3);
      await tester.tapAt(tester.getBottomLeft(control) + const Offset(2, 40));
      expect(presses, 3);

      final node = tester.getSemantics(control);
      expect(
        node,
        containsSemantics(
          label: 'Desa',
          isButton: name != 'link',
          isLink: name == 'link',
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('$name: disabled calls nothing', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_app(build(null)));
      await tester.tap(find.byType(AppPressable), warnIfMissed: false);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(
        tester.getSemantics(find.byType(AppPressable)),
        containsSemantics(label: 'Desa', hasEnabledState: true, isEnabled: false, hasTapAction: false),
      );
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }

  // The node around it stands for the page: with no node of its own the control would give it its tap action.
  testWidgets('the tap belongs to the control, not to the page around it', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app(Semantics(
      container: true,
      child: SizedBox.square(
        dimension: 300,
        child: Center(
          child: AppPressable(onPressed: () {}, builder: (_, __) => const SizedBox.square(dimension: 44)),
        ),
      ),
    )));
    expect(tester.getSemantics(find.byType(AppPressable)).rect.size, const Size.square(44));
    semantics.dispose();
  });

  testWidgets('icon, spinner, icon button and link keep their size in a parent that stretches them', (tester) async {
    var presses = 0;
    await tester.pumpWidget(_app(SizedBox(
      width: 320,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppIcon(AppIcons.close),
          const AppSpinner(),
          AppIconButton(AppIcons.close, label: 'Tanca', onPressed: () => presses++),
          AppLink('Preguntes', onPressed: () => presses++),
        ],
      ),
    )));
    Finder paint(Type owner) => find.descendant(of: find.byType(owner), matching: find.byType(CustomPaint)).last;
    expect(tester.getSize(paint(AppSpinner)), const Size.square(32));
    expect(tester.getSize(find.descendant(of: find.byType(AppIcon).first, matching: find.byType(CustomPaint))),
        const Size.square(20));
    final controls = find.byType(AppPressable);
    expect(tester.getSize(controls.first), const Size.square(44));
    expect(tester.getSize(controls.last).width, lessThan(160));
    for (final owner in [AppIconButton, AppLink]) {
      await tester.tapAt(tester.getTopLeft(find.byType(owner)) + const Offset(10, 22));
    }
    expect(presses, 0);
    await tester.tap(controls.first);
    await tester.tap(controls.last);
    expect(presses, 2);
  });

  testWidgets('a control reached by keyboard has the ring 3 px outside, and not after a tap', (tester) async {
    await tester.pumpWidget(_app(AppButton('Desa', onPressed: () {})));
    final ring = find.byWidgetPredicate((w) => w is CustomPaint && w.foregroundPainter is FocusRing);
    await tester.tap(find.byType(AppButton));
    await tester.pumpAndSettle();
    expect(ring, findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(ring, findsOneWidget);
    // 2 px wide, so the middle of the line is 4 px outside.
    final painter = tester.widget<CustomPaint>(ring).foregroundPainter!;
    expect(
      (Canvas canvas) => painter.paint(canvas, const Size(100, 48)),
      paints..rrect(
        rrect: const BorderRadius.all(Radius.circular(100)).toRRect(const Rect.fromLTWH(0, 0, 100, 48)).inflate(4),
        strokeWidth: 2,
        style: PaintingStyle.stroke,
      ),
    );
  });

  testWidgets('the focus that a click brings shows no ring, the next one by keyboard does', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    addTearDown(() => lastInputWasKey = true);
    await tester.pumpWidget(_app(AppButton('Desa', focusNode: node, onPressed: () {})));
    final ring = find.byWidgetPredicate((w) => w is CustomPaint && w.foregroundPainter is FocusRing);
    lastInputWasKey = false;
    node.requestFocus();
    await tester.pumpAndSettle();
    expect(node.hasFocus, isTrue);
    expect(ring, findsNothing);
    node.unfocus();
    await tester.pumpAndSettle();
    lastInputWasKey = true;
    node.requestFocus();
    await tester.pumpAndSettle();
    expect(ring, findsOneWidget);
  });

  // Flutter web binds Enter to it; the test platform does not.
  testWidgets('ButtonActivateIntent presses once', (tester) async {
    var presses = 0;
    await tester.pumpWidget(_app(AppButton('Desa', onPressed: () => presses++)));
    Actions.invoke(tester.element(find.text('Desa')), const ButtonActivateIntent());
    expect(presses, 1);
  });

  testWidgets('an error is announced, and a disabled field takes no text', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app(const AppField(label: 'Nom', error: 'Escriu el nom.')));
    expect(tester.getSemantics(find.text('Escriu el nom.')), containsSemantics(isLiveRegion: true));
    await tester.pumpWidget(_app(const AppField(label: 'Nom', enabled: false)));
    await tester.tap(find.byType(TextField), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_ring, findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    semantics.dispose();
  });

  for (final (name, theme, c) in [
    ('light', AppTheme.light(), AppColors.light),
    ('dark', AppTheme.dark(), AppColors.dark),
  ]) {
    testWidgets('$name: a focused field keeps its border and gets the ring', (tester) async {
      await tester.pumpWidget(_app(const AppField(label: 'Nom'), theme: theme));
      final plain = _border(tester);
      expect(plain, Border.all(color: c.borderStrong));
      expect(_ring, findsNothing);
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(_border(tester), plain);
      expect(_ring, findsOneWidget);
      final painter = tester.widget<CustomPaint>(_ring).foregroundPainter! as FocusRing;
      expect(painter.color, c.accent);
    });

    testWidgets('$name: a field with an error is red, with the ring only when focused', (tester) async {
      await tester.pumpWidget(_app(const AppField(label: 'Nom', error: 'Escriu el nom.'), theme: theme));
      final red = Border.all(color: c.low, width: 2);
      expect(_border(tester), red);
      expect(_ring, findsNothing);
      expect(find.text('Escriu el nom.'), findsOneWidget);
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(_border(tester), red);
      expect(_ring, findsOneWidget);
    });

    testWidgets('$name: the icon of an outlined button has the colour of its label', (tester) async {
      await tester.pumpWidget(_app(
        AppButton('Desa', onPressed: () {}, kind: AppButtonKind.outline, icon: AppIcons.play),
        theme: theme,
      ));
      expect(tester.widget<AppIcon>(find.byType(AppIcon)).color, c.textPrimary);
      expect(tester.widget<Text>(find.text('Desa')).style!.color, c.textPrimary);
      expect(
        theme.outlinedButtonTheme.style!.iconColor!.resolve({}),
        c.textPrimary,
      );
    });

    testWidgets('$name: a disabled button is the enabled one at .45', (tester) async {
      Color ink() => tester.widget<Text>(find.text('Desa')).style!.color!;
      for (final kind in AppButtonKind.values) {
        await tester.pumpWidget(_app(AppButton('Desa', onPressed: () {}, kind: kind), theme: theme));
        await tester.pumpAndSettle();
        final enabled = ink();
        final fill = _box(tester, AppButton);
        await tester.pumpWidget(_app(AppButton('Desa', onPressed: null, kind: kind), theme: theme));
        await tester.pumpAndSettle();
        expect(ink(), enabled);
        expect(_box(tester, AppButton), fill);
        final faded = find.ancestor(
          of: find.text('Desa'),
          matching: find.byWidgetPredicate((w) => w is Opacity && w.opacity < 1),
        );
        expect(tester.widget<Opacity>(faded).opacity, .45);
      }
    });
  }

  testWidgets('hover fades over .2 s, at once with reduced motion', (tester) async {
    final from = AppColors.light.cta, to = AppColors.light.ctaHover;
    for (final still in [false, true]) {
      await tester.pumpWidget(_app(AppButton('Desa', key: ValueKey(still), onPressed: () {}), still: still));
      final mouse = await _mouse(tester);
      await mouse.moveTo(tester.getCenter(find.byType(AppButton)));
      await tester.pump();
      if (!still) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(_box(tester, AppButton).color, isNot(anyOf(from, to)));
        await tester.pumpAndSettle();
      }
      expect(_box(tester, AppButton).color, to);
      await mouse.removePointer();
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a press shrinks over .2 s, at once with reduced motion', (tester) async {
    for (final still in [false, true]) {
      await tester.pumpWidget(_app(AppButton('Desa', key: ValueKey(still), onPressed: () {}), still: still));
      double scale() => tester.widget<ScaleTransition>(_inside(AppPressable, ScaleTransition)).scale.value;
      final press = await tester.startGesture(tester.getCenter(find.byType(AppButton)));
      await tester.pump(kPressTimeout);
      if (!still) {
        await tester.pump(const Duration(milliseconds: 60));
        expect(scale(), inExclusiveRange(.985, 1));
        await tester.pumpAndSettle();
      }
      await tester.pump();
      expect(scale(), .985);
      await press.up();
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the field border fades over .2 s on hover, at once with reduced motion', (tester) async {
    final to = Border.all(color: AppColors.light.textPrimary);
    final from = Border.all(color: AppColors.light.borderStrong);
    for (final still in [false, true]) {
      await tester.pumpWidget(_app(AppField(key: ValueKey(still), label: 'Nom'), still: still));
      final mouse = await _mouse(tester);
      await mouse.moveTo(tester.getCenter(find.byType(TextField)));
      await tester.pump();
      if (!still) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(_border(tester), isNot(anyOf(from, to)));
        await tester.pumpAndSettle();
      }
      expect(_border(tester), to);
      await mouse.removePointer();
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a field is 48 high, clickable all over and named by its label', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app(AppField(
      label: 'Contrasenya',
      obscureText: true,
      suffix: AppIconButton(AppIcons.eye, label: 'Mostra la contrasenya', onPressed: () {}),
      helper: const Text('8 caràcters'),
    )));
    final box = _inside(AppField, AnimatedContainer).first;
    expect(tester.getSize(box).height, 48);
    expect(tester.getSize(find.byType(TextField)).height, 48);
    await tester.tapAt(tester.getTopLeft(box) + const Offset(4, 3));
    await tester.pumpAndSettle();
    expect(_ring, findsOneWidget);
    expect(tester.getSemantics(find.byType(TextField)), containsSemantics(label: 'Contrasenya', isTextField: true));
    expect(find.text('8 caràcters'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('segmented: a text that wraps makes every button as high', (tester) async {
    await tester.pumpWidget(_app(Segmented(
      label: 'Tema',
      options: const {'clar': 'Clar', 'fosc': 'Molt fosc'},
      selected: 'clar',
      onChanged: (_) {},
    )));
    final buttons = find.byType(AppPressable);
    expect(tester.getSize(buttons.first), tester.getSize(buttons.last));
    expect(tester.getSize(buttons.first).height, greaterThan(44));
  });

  testWidgets('segmented: equal buttons, one selected, the fill fades', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final still in [false, true]) {
      var selected = 'clar';
      await tester.pumpWidget(_app(
        StatefulBuilder(
          key: ValueKey(still),
          builder: (context, setState) => Segmented(
            label: 'Tema',
            options: const {'clar': 'Clar', 'fosc': 'Fosc'},
            selected: selected,
            onChanged: (value) => setState(() => selected = value),
          ),
        ),
        still: still,
      ));
      final buttons = find.byType(AppPressable);
      expect(tester.getSize(buttons.first), tester.getSize(buttons.last));
      expect(tester.getSize(buttons.first).height, 44);
      expect(tester.getSemantics(buttons.first), containsSemantics(
          isButton: false,
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
          label: 'Clar',
        ));

      Color fill() => (tester
              .widget<Container>(find.descendant(of: buttons.last, matching: find.byType(Container)))
              .decoration! as BoxDecoration)
          .color!;
      await tester.tap(buttons.last);
      await tester.pump();
      if (!still) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(fill().a, inExclusiveRange(0, 1));
        await tester.pumpAndSettle();
      }
      expect(fill(), AppColors.light.bgElevated);
      expect(selected, 'fosc');
      expect(tester.getSemantics(buttons.last), containsSemantics(isChecked: true, isInMutuallyExclusiveGroup: true, label: 'Fosc'));
      expect(tester.getSemantics(buttons.first), containsSemantics(hasCheckedState: true, isChecked: false));
    }
    semantics.dispose();
  });

  testWidgets('the spinner turns also when paused and stands still with reduced motion', (tester) async {
    final key = GlobalKey();
    final motion = MotionNotifier()..paused = true;

    Future<List<int>> picture() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      return (await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = (await image.toByteData())!.buffer.asUint8List();
        image.dispose();
        return bytes;
      }))!;
    }

    for (final still in [false, true]) {
      await tester.pumpWidget(_app(
        MotionScope(notifier: motion, child: RepaintBoundary(key: key, child: AppSpinner(key: ValueKey(still)))),
        still: still,
      ));
      await tester.pump(const Duration(milliseconds: 100));
      final first = await picture();
      await tester.pump(const Duration(milliseconds: 350));
      expect(await picture(), still ? equals(first) : isNot(equals(first)));
      expect(tester.binding.hasScheduledFrame, !still);
    }
  });
}
