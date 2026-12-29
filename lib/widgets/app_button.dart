import 'dart:math' show pi;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'app_icons.dart';
import 'app_pressable.dart';

const _hover = Duration(milliseconds: 200);

Duration _fade(BuildContext context) => MediaQuery.disableAnimationsOf(context) ? Duration.zero : _hover;

Widget _unstretched(Widget child) => Center(widthFactor: 1, heightFactor: 1, child: child);

/// Text and icon that change colour with the fill.
Widget _tinted(BuildContext context, Color color, Widget Function(Color color) child) => TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: color),
      duration: _fade(context),
      curve: Curves.ease,
      builder: (_, value, __) => child(value!),
    );

enum AppButtonKind { primary, outline, text }

/// The pill button. It is as wide as its content unless its parent stretches it.
class AppButton extends StatelessWidget {
  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final AppButtonKind kind;
  final AppIcons? icon;

  /// 44 high instead of 48, for dialogs and rows.
  final bool compact;

  /// Destructive: a red fill on a primary button, a red label on the others.
  final bool danger;

  /// A text button in the quiet colour instead of the accent.
  final bool muted;

  /// Padding at the sides, where the usual one leaves too little room.
  final double? inset;
  final FocusNode? focusNode;
  final bool autofocus;

  const AppButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.kind = AppButtonKind.primary,
    this.icon,
    this.compact = false,
    this.danger = false,
    this.muted = false,
    this.inset,
    this.focusNode,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppPressable(
      onPressed: onPressed,
      focusNode: focusNode,
      autofocus: autofocus,
      builder: (context, states) {
        final hover = states.contains(WidgetState.hovered);
        final clear = c.textPrimary.withValues(alpha: 0);
        final (fill, border, ink) = switch (kind) {
          AppButtonKind.primary when danger => (c.low, clear, c.bgElevated),
          AppButtonKind.primary => (hover ? c.ctaHover : c.cta, clear, c.onCta),
          AppButtonKind.outline => (
              c.glassBg,
              hover ? c.textPrimary : c.borderStrong,
              danger ? c.low : c.textPrimary,
            ),
          AppButtonKind.text => (
              hover ? c.textPrimary.withValues(alpha: .07) : clear,
              clear,
              danger
                  ? c.low
                  : hover
                      ? c.textPrimary
                      : muted
                          ? c.textSecondary
                          : c.accent,
            ),
        };
        return AnimatedContainer(
          duration: _fade(context),
          curve: Curves.ease,
          constraints: BoxConstraints(minHeight: compact ? kButtonHeightCompact : kButtonHeight),
          padding: EdgeInsets.symmetric(horizontal: inset ?? (kind == AppButtonKind.text ? 14 : kS24), vertical: 10),
          decoration: BoxDecoration(
            color: fill,
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(kRadiusPill),
          ),
          child: _tinted(
            context,
            ink,
            (color) => Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  AppIcon(icon!, size: 18, color: color),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(label, textAlign: TextAlign.center, style: appText(15, 600, height: 1.2, color: color)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A round 44 px button that shows only an icon.
class AppIconButton extends StatelessWidget {
  final AppIcons icon;

  /// Accessible name.
  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// Glass fill and a border.
  final bool outlined;

  /// Card fill, border and shadow, for a button that lies over the page.
  final bool raised;

  /// The accent on its tint: the account button.
  final bool tinted;
  final bool? toggled;
  final FocusNode? focusNode;
  final bool autofocus;

  const AppIconButton(
    this.icon, {
    super.key,
    required this.label,
    required this.onPressed,
    this.outlined = false,
    this.raised = false,
    this.tinted = false,
    this.toggled,
    this.focusNode,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Keeps its size in a parent that stretches it; so do the link and the spinner below.
    return _unstretched(AppPressable(
      onPressed: onPressed,
      label: label,
      toggled: toggled,
      focusNode: focusNode,
      autofocus: autofocus,
      builder: (context, states) {
        final hover = states.contains(WidgetState.hovered);
        return AnimatedContainer(
          duration: _fade(context),
          curve: Curves.ease,
          width: kTapTarget,
          height: kTapTarget,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tinted && !hover
                ? c.tint
                : raised
                    // Opaque, so that the page does not show through under the mouse.
                    ? Color.alphaBlend(c.textPrimary.withValues(alpha: hover ? .07 : 0), c.bgElevated)
                    : hover
                        ? c.textPrimary.withValues(alpha: .07)
                        : outlined
                            ? c.glassBg
                            : c.textPrimary.withValues(alpha: 0),
            border: outlined || raised ? Border.all(color: c.borderSubtle) : null,
            boxShadow: raised ? kShadowCorner : null,
          ),
          child: _tinted(
            context,
            tinted && !hover
                ? c.accent
                : hover
                    ? c.textPrimary
                    : c.textSecondary,
            (color) => AppIcon(icon, color: color),
          ),
        );
      },
    ));
  }
}

/// A link in the text: accent, underlined under the mouse, 44 px high. Its size is that of the text around it.
class AppLink extends StatelessWidget {
  final String label;

  /// Null disables the link.
  final VoidCallback? onPressed;
  final FocusNode? focusNode;

  const AppLink(this.label, {super.key, required this.onPressed, this.focusNode});

  @override
  Widget build(BuildContext context) {
    final accent = context.colors.accent;
    final size = DefaultTextStyle.of(context).style.fontSize ?? 16;
    return _unstretched(AppPressable(
      onPressed: onPressed,
      focusNode: focusNode,
      link: true,
      pressedScale: 1,
      radius: BorderRadius.circular(kRadiusSm),
      builder: (context, states) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kTapTarget),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            label,
            style: appText(size, 600, color: accent).copyWith(
              decoration: states.contains(WidgetState.hovered) ? TextDecoration.underline : TextDecoration.none,
              decorationColor: accent,
            ),
          ),
        ),
      ),
    ));
  }
}

/// The turning arc of the loading states. It keeps turning when the movement is paused; with reduced motion it
/// stands still.
class AppSpinner extends StatefulWidget {
  const AppSpinner({super.key});

  @override
  State<AppSpinner> createState() => _AppSpinnerState();
}

class _AppSpinnerState extends State<AppSpinner> with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _turn.reset();
    } else if (!_turn.isAnimating) {
      _turn.repeat();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _unstretched(RotationTransition(
        turns: _turn,
        child: CustomPaint(size: const Size.square(32), painter: _ArcPainter(context.colors.track, context.colors.mark)),
      ));
}

class _ArcPainter extends CustomPainter {
  final Color track;
  final Color arc;

  const _ArcPainter(this.track, this.arc);

  @override
  void paint(Canvas canvas, Size size) {
    final circle = (Offset.zero & size).deflate(1);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawOval(circle, line..color = track);
    // The top quarter.
    canvas.drawArc(circle, -3 * pi / 4, pi / 2, false, line..color = arc);
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.track != track || old.arc != arc;
}
