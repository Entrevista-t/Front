import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/breakpoints.dart';
import '../theme/motion.dart';

/// A faint dot grid with, unless turned off, two soft glows that drift slowly behind the content.
class DotGridBackground extends StatefulWidget {
  final Widget child;
  final bool showGlows;

  const DotGridBackground({
    super.key,
    required this.child,
    this.showGlows = true,
  });

  @override
  State<DotGridBackground> createState() => _DotGridBackgroundState();
}

class _DotGridBackgroundState extends State<DotGridBackground>
    with SingleTickerProviderStateMixin {
  /// One way across.
  static const _sweep = 24.0;

  /// How far ahead the second glow is, in seconds.
  static const _lead = 11.0;

  /// There and back.
  late final AnimationController _drift;

  @override
  void initState() {
    super.initState();
    _drift = AnimationController(vsync: this, duration: const Duration(seconds: 48));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _drift.loop(widget.showGlows && MotionScope.loopsOf(context));
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _DotGridPainter(
              dotColor: colors.dotGridColor,
              dotOpacity: colors.dotGridOpacity,
            ),
          ),
        ),
        if (widget.showGlows) ..._buildGlows(context),
        Positioned.fill(child: widget.child),
      ],
    );
  }

  List<Widget> _buildGlows(BuildContext context) {
    final colors = context.colors;
    final phone = context.isPhone;
    final width = MediaQuery.sizeOf(context).width;
    final size = width * .64 > 520 ? width * .64 : 520.0;
    return [
      Positioned(
        left: phone ? -280 : -.20 * width,
        top: phone ? -250 : -.24 * width,
        child: _buildGlow(colors.glowBlue, size, const [.92, .48, .14], 0),
      ),
      Positioned(
        right: phone ? -290 : -.22 * width,
        bottom: phone ? -240 : -.28 * width,
        child: _buildGlow(colors.glowSlate, size, const [1, .52, .15], _lead),
      ),
    ];
  }

  Widget _buildGlow(Color color, double size, List<double> alphas, double lead) {
    final still = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _drift,
      builder: (_, child) => Transform.translate(
        offset: still ? Offset.zero : _offsetAt(_drift.value * 2 * _sweep + lead),
        child: child,
      ),
      child: _GlowSphere(color: color, size: size, alphas: alphas),
    );
  }

  Offset _offsetAt(double seconds) {
    final phase = seconds / _sweep % 2;
    return Offset.lerp(const Offset(-15, -10), const Offset(18, 14),
        Curves.easeInOut.transform(phase <= 1 ? phase : 2 - phase))!;
  }
}

class _DotGridPainter extends CustomPainter {
  final Color dotColor;
  final double dotOpacity;

  _DotGridPainter({required this.dotColor, required this.dotOpacity});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = dotColor.withValues(alpha: dotOpacity)
      ..style = PaintingStyle.fill;

    for (double x = 1; x < size.width; x += 40.0) {
      for (double y = 1; y < size.height; y += 40.0) {
        // The design's dot is full up to 1 and fades out at 1.5.
        canvas.drawCircle(Offset(x, y), 1.25, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) =>
      dotColor != oldDelegate.dotColor || dotOpacity != oldDelegate.dotOpacity;
}

class _GlowSphere extends StatelessWidget {
  final Color color;
  final double size;

  /// Strength at the centre, at 45 % and at 75 % of the radius; the edge is clear.
  final List<double> alphas;

  const _GlowSphere({required this.color, required this.size, required this.alphas});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [for (final alpha in [...alphas, 0.0]) color.withValues(alpha: alpha)],
          stops: const [0, .45, .75, 1],
        ),
      ),
    );
  }
}
