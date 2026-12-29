import 'package:flutter/painting.dart';
import 'app_theme.dart' show kFontSans, kFontSerif;

/// Text style in one of the two bundled fonts. [weight] is 100 to 900, [height]
/// a multiple of the size, [spacing] the letter spacing in logical pixels.
///
/// Both fonts are variable, and `fontWeight` alone does not move their weight
/// axis, so use this instead of `copyWith(fontWeight:)`.
TextStyle appText(
  double size,
  int weight, {
  double? height,
  Color? color,
  bool serif = false,
  double spacing = 0,
}) =>
    TextStyle(
      fontFamily: serif ? kFontSerif : kFontSans,
      fontFamilyFallback: const ['Noto Sans'],
      fontStyle: FontStyle.normal,
      fontSize: size,
      fontWeight: FontWeight.values[weight ~/ 100 - 1],
      fontVariations: [FontVariation('wght', weight.toDouble())],
      height: height,
      letterSpacing: spacing,
      color: color,
    );
