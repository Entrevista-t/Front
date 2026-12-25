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
  final double opacity;

  const FloatingGlassCard({
    super.key,
    required this.child,
    this.width = 280,
    this.delay = Duration.zero,
    this.opacity = 0.55,
  });

  @override
  State<FloatingGlassCard> createState() => _FloatingGlassCardState();
}

class _FloatingGlassCardState extends State<FloatingGlassCard>
    with SingleTickerProviderStateMixin {
  static const _period = Duration(seconds: 22);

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
    _ctrl = AnimationController(vsync: this, duration: _period)
      ..value = widget.delay.inMilliseconds / _period.inMilliseconds % 1;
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
      child: Opacity(
        opacity: widget.opacity,
        child: Container(
          width: widget.width,
          padding: const EdgeInsets.all(kS20),
          decoration: BoxDecoration(
            color: context.colors.glassBg,
            borderRadius: BorderRadius.circular(kRadiusGlass),
            border: Border.all(color: context.colors.glassBorder, width: 1),
            boxShadow: kShadowGlass,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
