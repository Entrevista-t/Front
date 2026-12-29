import 'dart:math' show pi;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import 'app_icons.dart';

/// A ring that draws once, when it appears: a score out of 100 with its number, or a full ring with a check.
class ScoreRing extends StatelessWidget {
  /// Null is the full ring with the check.
  final double? score;

  const ScoreRing(double this.score, {super.key});
  const ScoreRing.done({super.key}) : score = null;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final done = score == null;
    final value = score?.round() ?? 100;
    final side = context.isSide;
    final size = done
        ? (side ? 48.0 : 112.0)
        : side
            ? 72.0
            : context.isPhone
                ? 80.0
                : (context.isShort ? 100.0 : 124.0);
    final ring = TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value / 100),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(seconds: 1),
      curve: const Cubic(.33, 1, .68, 1),
      builder: (_, turn, child) => CustomPaint(
        size: Size.square(size),
        painter: _RingPainter(turn, c.track, c.mark),
        child: SizedBox.square(dimension: size, child: child),
      ),
      child: Center(
        child: done
            ? AppIcon(AppIcons.check, size: side ? 26 : 40, stroke: 1.3, color: c.accent)
            : Text(
                '$value',
                style: appText(size * .4, 400, serif: true, height: 1, spacing: size * .4 * -.03, color: c.textPrimary)
                    .copyWith(fontFeatures: const [FontFeature.liningFigures()]),
              ),
      ),
    );
    // The check only decorates. The number is read once, with what it means.
    if (done) return ExcludeSemantics(child: ring);
    return Semantics(
      container: true,
      image: true,
      label: 'Puntuació global: $value de 100.',
      excludeSemantics: true,
      child: ring,
    );
  }
}

class _RingPainter extends CustomPainter {
  /// How much of the circle is drawn, 0 to 1.
  final double turn;
  final Color track;
  final Color mark;

  const _RingPainter(this.turn, this.track, this.mark);

  @override
  void paint(Canvas canvas, Size size) {
    // Radius and line are in hundredths of the diameter, so the ring looks the same at every size.
    final circle = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width * .47);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .05
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(circle, line..color = track);
    // From the top, clockwise. A round cap would leave a dot for no sweep at all.
    if (turn > 0) canvas.drawArc(circle, -pi / 2, 2 * pi * turn, false, line..color = mark);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.turn != turn || old.track != track || old.mark != mark;
}
