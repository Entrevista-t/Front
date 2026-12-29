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

  testWidgets('a card shadow is drawn around the card, never inside it', (tester) async {
    debugDisableShadows = false;
    const page = 0xFA;
    final key = GlobalKey();

    // Red channel around a 200 x 100 card, by distance from its centre
    Future<List<int>> draw(AppColors colors, List<Offset> at,
        [double radius = 24]) async {
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: ColoredBox(
          color: const Color.fromARGB(255, page, page, page),
          child: Center(
            child: Container(
              width: 200,
              height: 100,
              decoration: colors.cardShadow(radius),
            ),
          ),
        ),
      ));
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      return (await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = (await image.toByteData())!;
        final reds = [
          for (final o in at)
            data.getUint8(((image.height ~/ 2 + o.dy.toInt()) * image.width +
                    image.width ~/ 2 + o.dx.toInt()) * 4),
        ];
        image.dispose();
        return reds;
      }))!;
    }

    // centre, just inside the top edge, just outside top, bottom, left, right
    const at = [
      Offset.zero,
      Offset(0, -48),
      Offset(0, -51),
      Offset(0, 50),
      Offset(-101, 0),
      Offset(100, 0),
    ];
    final both = await draw(AppColors.light, at);
    final drop = await draw(
        AppColors.light.copyWith(glassHairline: const Color(0x00000000)), at);
    final line = await draw(
        AppColors.light.copyWith(shadow: const Color(0x00000000)), at);
    // On the arc of a 24 px corner, inside the card when the corner is 4 px
    const corner = [Offset(-94, -44)];
    final wide = await draw(
        AppColors.light.copyWith(shadow: const Color(0x00000000)), corner);
    final tight = await draw(
        AppColors.light.copyWith(shadow: const Color(0x00000000)), corner, 4);
    // Black and without the outline, so that one pixel of offset is several grey levels. The shadow is 8 px lower
    // than the card, so it is as strong 1 px above the card as 17 px below it.
    final offset = await draw(
        AppColors.light.copyWith(
            glassHairline: const Color(0x00000000), shadow: const Color(0xFF000000)),
        const [Offset(0, -51), Offset(0, 66)]);
    debugDisableShadows = true;

    for (final reds in [both, drop, line]) {
      expect(reds.take(2), [page, page], reason: 'inside the card: $reds');
    }
    for (var i = 2; i < at.length; i++) {
      expect(line[i], lessThan(page - 5), reason: 'outline at ${at[i]}: $line');
      expect(both[i], lessThanOrEqualTo(line[i]), reason: '${at[i]}');
    }
    expect(wide.single, lessThan(page), reason: 'outline follows the corner');
    expect(tight.single, page, reason: 'inside a 4 px corner');
    expect(AppColors.light.cardShadow(), AppColors.light.cardShadow());
    expect(drop[3], lessThan(page), reason: 'no gap below the card: $drop');
    expect(both[3], lessThan(line[3]), reason: 'shadow and outline below');
    expect(offset[0], closeTo(offset[1], 2), reason: 'shadow 8 px down: $offset');
    expect(offset[0], lessThan(page - 20));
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
    const Size(1440, 800): [false, false, true, false, true],
    const Size(1440, 801): [false, false, false, false, true],
    const Size(701, 800): [false, false, true, false, false],
    const Size(700, 800): [true, false, false, false, false],
    const Size(480, 500): [true, false, false, true, false],
    const Size(479, 500): [true, false, false, false, false],
    const Size(480, 501): [true, false, false, false, false],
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
