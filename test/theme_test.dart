import 'dart:io';

import 'package:app/theme/app_colors.dart';
import 'package:app/theme/app_text.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/theme/breakpoints.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

double _lineWidth(int weight) {
  final painter = TextPainter(
    text: TextSpan(text: 'Practica la teva entrevista', style: appText(16, weight)),
    textDirection: TextDirection.ltr,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final entry in {'light': AppColors.light, 'dark': AppColors.dark}.entries) {
    test('${entry.key} colours are readable on page and card', () {
      final c = entry.value;
      for (final ground in [c.bgBase, c.bgElevated]) {
        for (final ink in [c.textPrimary, c.textSecondary, c.accent, c.low, c.good]) {
          expect(_contrast(ink, ground), greaterThanOrEqualTo(4.5), reason: '$ink on $ground');
        }
        expect(_contrast(c.borderStrong, ground), greaterThanOrEqualTo(3));
      }
    });
  }

  testWidgets('a card shadow leaves the inside of the card alone', (tester) async {
    debugDisableShadows = false;
    const page = Color(0xFFFAFAFA);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: ColoredBox(
        color: page,
        child: Center(
          child: Container(
            width: 200,
            height: 100,
            decoration: BoxDecoration(boxShadow: AppColors.light.cardShadow),
          ),
        ),
      ),
    ));
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = (await image.toByteData())!;
      int red(int x, int y) => data.getUint8((y * image.width + x) * 4);
      final cx = image.width ~/ 2, cy = image.height ~/ 2;
      expect(red(cx, cy), 0xFA, reason: 'centre');
      expect(red(cx, cy + 62), lessThan(0xFA), reason: 'below the card');
      image.dispose();
    });
    debugDisableShadows = true;
  });

  for (final theme in {'light': AppTheme.light, 'dark': AppTheme.dark}.entries) {
    test('${theme.key} button icons and spinners keep their contrast', () {
      final data = theme.value();
      final style = data.elevatedButtonTheme.style!;
      for (final states in [<WidgetState>{}, {WidgetState.hovered}, {WidgetState.disabled}]) {
        expect(style.iconColor!.resolve(states), style.foregroundColor!.resolve(states));
      }
      // A track under the white spinner of a button hides it
      expect(data.progressIndicatorTheme.circularTrackColor, isNull);
    });
  }

  test('appText sets the weight axis', () {
    expect(appText(16, 700).fontVariations, contains(const FontVariation('wght', 700)));
    expect(appText(16, 700).fontWeight, FontWeight.w700);
  });

  test('each weight draws a wider line in Satoshi', () async {
    final bytes = File('assets/fonts/Satoshi/Satoshi-Variable.ttf').readAsBytesSync();
    await (FontLoader('Satoshi')..addFont(Future.value(ByteData.sublistView(bytes)))).load();

    final widths = [400, 500, 600, 700].map(_lineWidth).toList();
    for (var i = 1; i < widths.length; i++) {
      expect(widths[i], greaterThan(widths[i - 1]), reason: '$widths');
    }
  });

  // size: phone, tiny, short, on its side, decorated
  final shapes = <Size, List<bool>>{
    const Size(1440, 900): [false, false, false, false, true],
    const Size(1366, 650): [false, false, true, false, true],
    const Size(1160, 900): [false, false, false, false, false],
    const Size(1440, 640): [false, false, true, false, false],
    const Size(700, 900): [true, false, false, false, false],
    const Size(360, 740): [true, true, false, false, false],
    const Size(844, 390): [false, false, true, true, false],
  };
  for (final shape in shapes.entries) {
    testWidgets('breakpoints at ${shape.key}', (tester) async {
      late List<bool> got;
      await tester.pumpWidget(MediaQuery(
        data: MediaQueryData(size: shape.key),
        child: Builder(builder: (context) {
          got = [
            context.isPhone,
            context.isTiny,
            context.isShort,
            context.isSide,
            context.showsDecoration,
          ];
          return const SizedBox();
        }),
      ));
      expect(got, shape.value);
    });
  }
}
