import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/motion.dart';

/// A glass card that drifts and tilts slowly.
/// Used on the landing page periphery to create depth.
class FloatingGlassCard extends StatefulWidget {
  final Widget child;
  final double width;

  /// How far into the loop the card starts, so that cards do not move together.
  final Duration delay;

  /// One round of the loop.
  final Duration period;

  const FloatingGlassCard({
    super.key,
    required this.child,
    this.width = 280,
    this.delay = Duration.zero,
    this.period = const Duration(seconds: 22),
  });

  @override
  State<FloatingGlassCard> createState() => _FloatingGlassCardState();
}

class _FloatingGlassCardState extends State<FloatingGlassCard>
    with SingleTickerProviderStateMixin {
  /// Where the card is at each third of the loop: offset and tilt in degrees.
  static const _frames = [
    (Offset.zero, 0.0),
    (Offset(8, -14), 0.8),
    (Offset(-11, 8), -0.6),
    (Offset.zero, 0.0),
  ];

  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.period)
      ..value = widget.delay.inMilliseconds / widget.period.inMilliseconds % 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ctrl.loop(MotionScope.loopsOf(context));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  /// The colour with [share] of its opacity: the card is fainter than the other glass.
  Color _faded(Color color, double share) => color.withValues(alpha: color.a * share);

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        final t = still ? 0.0 : _ctrl.value * 3;
        final i = min(t.floor(), 2);
        final p = Curves.easeInOut.transform(t - i);
        final (from, fromTilt) = _frames[i];
        final (to, toTilt) = _frames[i + 1];
        final offset = Offset.lerp(from, to, p)!;
        return Transform(
          transform: Matrix4.identity()
            ..translate(offset.dx, offset.dy)
            ..rotateZ((fromTilt + (toTilt - fromTilt) * p) * pi / 180),
          alignment: Alignment.center,
          child: child,
        );
      },
      child: Container(
        width: widget.width,
        padding: const EdgeInsets.symmetric(horizontal: kS20, vertical: 18),
        decoration: BoxDecoration(
          color: _faded(context.colors.glassBg, .55),
          borderRadius: BorderRadius.circular(kRadiusGlass),
          border: Border.all(color: _faded(context.colors.glassBorder, .7)),
        ),
        child: widget.child,
      ),
    );
  }
}
