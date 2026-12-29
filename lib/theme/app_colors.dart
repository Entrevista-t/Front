import 'package:flutter/material.dart';

import 'app_spacing.dart';

// ══════════════════════════════════════════════════════════════════════════════
// Static brand & semantic constants (theme-independent)
// ══════════════════════════════════════════════════════════════════════════════

const kAccent = Color(0xFF6366F1); // indigo — primary accent
const kAccentTeal = Color(0xFF14B8A6);
const kAccentAmber = Color(0xFFF59E0B);
const kAccentRose = Color(0xFFF43F5E);
const kAccentSky = Color(0xFF38BDF8);

const kScoreGood = Color(0xFF22C55E);
const kScoreMid = Color(0xFFF59E0B);
const kScoreLow = Color(0xFFEF4444);
const kErrorRed = Color(0xFFEF4444);

// Background of selected text
const kSelection = Color(0xFFD8DAFE);

Color scoreColor(double score) {
  if (score >= 75) return kScoreGood;
  if (score >= 50) return kScoreMid;
  return kScoreLow;
}

// ══════════════════════════════════════════════════════════════════════════════
// Theme-aware colour tokens (accessed via context.colors)
// ══════════════════════════════════════════════════════════════════════════════

class AppColors extends ThemeExtension<AppColors> {
  // Backgrounds
  final Color bgBase;
  final Color bgSurface;
  final Color bgElevated;

  // Glassmorphism
  final Color glassBg;
  final Color glassBorder;
  final Color glassShadow;

  // Text hierarchy
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textDisabled;

  // Borders
  final Color borderSubtle;
  final Color borderStrong;

  // Dot grid
  final Color dotGridColor;
  final double dotGridOpacity;

  // Decorative glows
  final Color glowBlue;
  final Color glowSlate;

  // Status
  final Color statusDot;

  // Primary action
  final Color cta;
  final Color ctaHover;
  final Color onCta;

  // Accent: links, focus ring, icons; mark: charts, bars, ring
  final Color accent;
  final Color mark;
  final Color tint;
  final Color track;

  // Expression readings
  final Color neutral;
  final Color tense;

  // Errors and confirmations
  final Color low;
  final Color lowBg;
  final Color good;

  // Outer line of glass cards, landing words, dialog backdrop
  final Color glassHairline;
  final Color ghost;
  final Color scrim;

  // Shadows of cards and of what floats above the page
  final Color shadow;
  final Color shadowRaised;

  // Tutorial pictures: one top-left to bottom-right pair per step, and the icon
  final List<List<Color>> tutorialGradients;
  final Color tutorialIcon;

  const AppColors({
    required this.bgBase,
    required this.bgSurface,
    required this.bgElevated,
    required this.glassBg,
    required this.glassBorder,
    required this.glassShadow,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textDisabled,
    required this.borderSubtle,
    required this.borderStrong,
    required this.dotGridColor,
    required this.dotGridOpacity,
    required this.glowBlue,
    required this.glowSlate,
    required this.statusDot,
    required this.cta,
    required this.ctaHover,
    required this.onCta,
    required this.accent,
    required this.mark,
    required this.tint,
    required this.track,
    required this.neutral,
    required this.tense,
    required this.low,
    required this.lowBg,
    required this.good,
    required this.glassHairline,
    required this.ghost,
    required this.scrim,
    required this.shadow,
    required this.shadowRaised,
    required this.tutorialGradients,
    required this.tutorialIcon,
  });

  // ── Light palette ───────────────────────────────────────────────────────
  static const light = AppColors(
    bgBase: Color(0xFFFAFAFA),
    bgSurface: Color(0xFFF2F2F6),
    bgElevated: Color(0xFFFFFFFF),
    glassBg: Color.fromRGBO(255, 255, 255, .55),
    glassBorder: Color.fromRGBO(255, 255, 255, .85),
    glassShadow: Color(0x0A000000),     // rgba(0,0,0,0.04)
    textPrimary: Color(0xFF484B6A),
    textSecondary: Color(0xFF5F617A),
    textTertiary: Color(0xFFAAABB8),    // derived — lighter than #9394a5
    textDisabled: Color(0xFFD2D3DB),    // #d2d3db — disabled text
    borderSubtle: Color(0xFFE4E5F1),
    borderStrong: Color(0xFF7E8097),
    dotGridColor: Color(0xFFD2D3DB),
    dotGridOpacity: 0.38,
    glowBlue: Color(0xFFD8DAFE),
    glowSlate: Color(0xFFE2E3F4),
    statusDot: Color(0xFF9394A5),       // #9394a5 — status indicator
    cta: Color(0xFF484B6A),
    ctaHover: Color(0xFF3A3D59),
    onCta: Color(0xFFFFFFFF),
    accent: Color(0xFF4F52D9),
    mark: Color(0xFF6366F1),
    tint: Color(0xFFEDEDFB),
    track: Color(0xFFE4E5F1),
    neutral: Color(0xFFA5A7BC),
    tense: Color(0xFFC98A2B),
    low: Color(0xFFA8322B),
    lowBg: Color(0xFFFBF0EF),
    good: Color(0xFF2F6B4F),
    glassHairline: Color.fromRGBO(72, 75, 106, .07),
    ghost: Color.fromRGBO(72, 75, 106, .035),
    scrim: Color.fromRGBO(72, 75, 106, .42),
    shadow: Color.fromRGBO(72, 75, 106, .06),
    shadowRaised: Color.fromRGBO(72, 75, 106, .16),
    tutorialGradients: [
      [Color(0xFFEEF2FF), Color(0xFFDCE3FB)],
      [Color(0xFFEDF6F5), Color(0xFFD9EBEC)],
      [Color(0xFFF8F4EE), Color(0xFFEEE6DC)],
      [Color(0xFFF3EFFB), Color(0xFFE4DDF6)],
    ],
    tutorialIcon: Color(0xFF565981),
  );

  // ── Dark palette ────────────────────────────────────────────────────────
  static const dark = AppColors(
    bgBase: Color(0xFF101012),
    bgSurface: Color(0xFF1A1A1E),
    bgElevated: Color(0xFF222228),
    glassBg: Color.fromRGBO(255, 255, 255, .055),
    glassBorder: Color.fromRGBO(255, 255, 255, .1),
    glassShadow: Color(0x4D000000),   // rgba(0,0,0,0.30)
    textPrimary: Color(0xFFF5F5F5),
    textSecondary: Color(0xFFA3B0C4),
    textTertiary: Color(0xFF64748B),  // slate-500
    textDisabled: Color(0xFF475569),  // slate-600
    borderSubtle: Color(0xFF34343C),
    borderStrong: Color(0xFF7C8898),
    dotGridColor: Color(0xFF3F3F46),
    dotGridOpacity: 0.30,
    glowBlue: Color(0xFF1E3A5F),
    glowSlate: Color(0xFF1E293B),
    statusDot: Color(0xFF94A3B8),     // slate-400
    cta: Color(0xFFF5F5F5),
    ctaHover: Color(0xFFDCDDE6),
    onCta: Color(0xFF1A1A1A),
    accent: Color(0xFFA5B4FC),
    mark: Color(0xFF8184F5),
    tint: Color(0xFF262A40),
    track: Color(0xFF34343C),
    neutral: Color(0xFF64748B),
    tense: Color(0xFFD09A45),
    low: Color(0xFFFFB4AB),
    lowBg: Color(0xFF38211F),
    good: Color(0xFF8FD3AE),
    glassHairline: Color(0x00000000),
    ghost: Color.fromRGBO(245, 245, 245, .03),
    scrim: Color.fromRGBO(8, 8, 10, .66),
    shadow: Color.fromRGBO(0, 0, 0, .25),
    shadowRaised: Color.fromRGBO(0, 0, 0, .5),
    tutorialGradients: [
      [Color(0xFF262A40), Color(0xFF1E293B)],
      [Color(0xFF262A40), Color(0xFF1E293B)],
      [Color(0xFF262A40), Color(0xFF1E293B)],
      [Color(0xFF262A40), Color(0xFF1E293B)],
    ],
    tutorialIcon: Color(0xFFC3CBF5),
  );

  // ── Shadows ───────────────────────────────────────────────────────────────

  /// Glass card: a 1 px line outside the border, so the outline stays free for
  /// the focus ring, and a soft drop shadow. [radius] is the card's own.
  Decoration cardShadow([double radius = kRadiusGlass]) =>
      _CardShadow(glassHairline, shadow, radius);

  /// Menus, dialogs, the tutorial card.
  List<BoxShadow> get raisedShadow => [
    BoxShadow(color: shadowRaised, blurRadius: 48, offset: const Offset(0, 16)),
  ];

  // ── Gradient helpers (computed from palette) ────────────────────────────

  LinearGradient get gradientAccent => const LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
  );

  LinearGradient get gradientAccentSubtle => const LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color(0x186366F1), Color(0x188B5CF6)],
  );

  LinearGradient get gradientSurface => LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [bgSurface, bgBase],
  );

  LinearGradient get gradientCardBorder => const LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color(0x406366F1), Color(0x108B5CF6)],
  );

  LinearGradient get gradientCtaGlow => const LinearGradient(
    begin: Alignment.centerLeft, end: Alignment.centerRight,
    colors: [Color(0x333B82F6), Color(0x33A855F7)],
  );

  // ── ThemeExtension overrides ────────────────────────────────────────────

  @override
  AppColors copyWith({
    Color? bgBase, Color? bgSurface, Color? bgElevated,
    Color? glassBg, Color? glassBorder, Color? glassShadow,
    Color? textPrimary, Color? textSecondary, Color? textTertiary,
    Color? textDisabled, Color? borderSubtle, Color? borderStrong,
    Color? dotGridColor, double? dotGridOpacity,
    Color? glowBlue, Color? glowSlate, Color? statusDot,
    Color? cta,
    Color? ctaHover,
    Color? onCta,
    Color? accent,
    Color? mark,
    Color? tint,
    Color? track,
    Color? neutral,
    Color? tense,
    Color? low,
    Color? lowBg,
    Color? good,
    Color? glassHairline,
    Color? ghost,
    Color? scrim,
    Color? shadow,
    Color? shadowRaised,
    List<List<Color>>? tutorialGradients, Color? tutorialIcon,
  }) {
    return AppColors(
      bgBase: bgBase ?? this.bgBase,
      bgSurface: bgSurface ?? this.bgSurface,
      bgElevated: bgElevated ?? this.bgElevated,
      glassBg: glassBg ?? this.glassBg,
      glassBorder: glassBorder ?? this.glassBorder,
      glassShadow: glassShadow ?? this.glassShadow,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      textDisabled: textDisabled ?? this.textDisabled,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderStrong: borderStrong ?? this.borderStrong,
      dotGridColor: dotGridColor ?? this.dotGridColor,
      dotGridOpacity: dotGridOpacity ?? this.dotGridOpacity,
      glowBlue: glowBlue ?? this.glowBlue,
      glowSlate: glowSlate ?? this.glowSlate,
      statusDot: statusDot ?? this.statusDot,
      cta: cta ?? this.cta,
      ctaHover: ctaHover ?? this.ctaHover,
      onCta: onCta ?? this.onCta,
      accent: accent ?? this.accent,
      mark: mark ?? this.mark,
      tint: tint ?? this.tint,
      track: track ?? this.track,
      neutral: neutral ?? this.neutral,
      tense: tense ?? this.tense,
      low: low ?? this.low,
      lowBg: lowBg ?? this.lowBg,
      good: good ?? this.good,
      glassHairline: glassHairline ?? this.glassHairline,
      ghost: ghost ?? this.ghost,
      scrim: scrim ?? this.scrim,
      shadow: shadow ?? this.shadow,
      shadowRaised: shadowRaised ?? this.shadowRaised,
      tutorialGradients: tutorialGradients ?? this.tutorialGradients,
      tutorialIcon: tutorialIcon ?? this.tutorialIcon,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      bgBase: Color.lerp(bgBase, other.bgBase, t)!,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!,
      bgElevated: Color.lerp(bgElevated, other.bgElevated, t)!,
      glassBg: Color.lerp(glassBg, other.glassBg, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      glassShadow: Color.lerp(glassShadow, other.glassShadow, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      dotGridColor: Color.lerp(dotGridColor, other.dotGridColor, t)!,
      dotGridOpacity: dotGridOpacity + (other.dotGridOpacity - dotGridOpacity) * t,
      glowBlue: Color.lerp(glowBlue, other.glowBlue, t)!,
      glowSlate: Color.lerp(glowSlate, other.glowSlate, t)!,
      statusDot: Color.lerp(statusDot, other.statusDot, t)!,
      cta: Color.lerp(cta, other.cta, t)!,
      ctaHover: Color.lerp(ctaHover, other.ctaHover, t)!,
      onCta: Color.lerp(onCta, other.onCta, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      mark: Color.lerp(mark, other.mark, t)!,
      tint: Color.lerp(tint, other.tint, t)!,
      track: Color.lerp(track, other.track, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
      tense: Color.lerp(tense, other.tense, t)!,
      low: Color.lerp(low, other.low, t)!,
      lowBg: Color.lerp(lowBg, other.lowBg, t)!,
      good: Color.lerp(good, other.good, t)!,
      glassHairline: Color.lerp(glassHairline, other.glassHairline, t)!,
      ghost: Color.lerp(ghost, other.ghost, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      shadowRaised: Color.lerp(shadowRaised, other.shadowRaised, t)!,
      tutorialGradients: t < 0.5 ? tutorialGradients : other.tutorialGradients,
      tutorialIcon: Color.lerp(tutorialIcon, other.tutorialIcon, t)!,
    );
  }
}

// A List<BoxShadow> cannot do this: Flutter paints a box shadow under the box,
// where it shows through a translucent fill, and BlurStyle.outer clears the
// shadow's own moved and grown shape instead of the card.
class _CardShadow extends Decoration {
  const _CardShadow(this.line, this.drop, this.radius);

  final Color line;
  final Color drop;
  final double radius;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _CardShadowPainter(this);

  // A rebuild with the same colours must not repaint the blur
  @override
  bool operator ==(Object other) =>
      other is _CardShadow &&
      other.line == line &&
      other.drop == drop &&
      other.radius == radius;

  @override
  int get hashCode => Object.hash(line, drop, radius);
}

class _CardShadowPainter extends BoxPainter {
  _CardShadowPainter(this.decoration);

  final _CardShadow decoration;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final card = RRect.fromRectAndRadius(
      offset & configuration.size!,
      Radius.circular(decoration.radius),
    );
    // Everything but the card, as far as the blur reaches
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(card.outerRect.inflate(100))
      ..addRRect(card);
    final shadow = BoxShadow(color: decoration.drop, blurRadius: 32);
    canvas
      ..save()
      ..clipPath(outside)
      ..drawRRect(card.inflate(1), Paint()..color = decoration.line)
      ..drawRRect(card.shift(const Offset(0, 8)), shadow.toPaint())
      ..restore();
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// Convenience extension for easy access: context.colors.bgBase
// ══════════════════════════════════════════════════════════════════════════════

extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
