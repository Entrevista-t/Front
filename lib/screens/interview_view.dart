part of 'interview_screen.dart';

class _CameraFrame extends StatelessWidget {
  final double width;
  final double height;
  final CameraController? camera;
  final bool demo;
  final bool recording;
  final bool back;
  final bool showSwitch;
  final VoidCallback? onSwitch;

  const _CameraFrame({
    required this.width,
    required this.height,
    required this.camera,
    required this.demo,
    required this.recording,
    required this.back,
    required this.showSwitch,
    required this.onSwitch,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final preview = camera;
    final live = preview != null && preview.value.isInitialized;
    final compact = context.isSide || context.isTiny;
    final side = context.isSide;
    // The design's inner margins of the frame.
    final pad = side
        ? const EdgeInsets.symmetric(horizontal: 44, vertical: 20)
        : context.isTiny
            ? const EdgeInsets.symmetric(horizontal: 28, vertical: 20)
            : EdgeInsets.symmetric(horizontal: context.isPhone ? 28 : 52, vertical: 28);
    final hint = recording
        ? 'La línia s’omple en un minut. Si et cal més temps, pots continuar.'
        : demo
            ? 'Aquí hi aniria la teva càmera. A la demo no es grava ni es puja res.'
            : 'Centra’t dins del marc i comprova que hi hagi prou llum. Parla amb naturalitat durant aproximadament un minut.';
    return DecoratedBox(
      decoration: c.cardShadow(),
      child: Container(
      key: const ValueKey('camera-frame'),
      width: width,
      height: height,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: c.glassBg,
        border: Border.all(color: c.glassBorder),
        borderRadius: BorderRadius.circular(kRadiusGlass),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (live) _CoverPreview(preview),
          IgnorePointer(child: CustomPaint(painter: _CameraCorners(c.borderStrong))),
          if (!live || !recording || !compact)
            Align(
              alignment: live ? Alignment.bottomCenter : Alignment.center,
              child: Padding(
                // While recording on a sideways phone the badge needs the room above the words.
                padding: live
                    ? EdgeInsets.fromLTRB(pad.left, kS12, pad.right, kS12)
                    : pad.copyWith(top: pad.top + (side && recording ? 26 : 0)),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: live ? c.bgElevated : null,
                    borderRadius: BorderRadius.circular(kRadiusMd),
                  ),
                  child: Padding(
                    padding: live ? const EdgeInsets.symmetric(horizontal: kS8, vertical: kS4) : EdgeInsets.zero,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // While recording, a low frame has no room for the icon under the badge.
                        if (!live && !(recording && (compact || height < 200))) ...[
                          AppIcon(AppIcons.cam, size: 30, stroke: 1.2, color: c.textSecondary),
                          const SizedBox(height: kS6),
                        ],
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: 26 * (side ? 13.0 : 15.0)),
                          child: Text(
                            hint,
                            textAlign: TextAlign.center,
                            style: appText(side ? 13 : 15, 500, height: 1.45, color: c.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (recording)
            Positioned(
              left: 28,
              top: 28,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: live ? c.bgElevated : null,
                  borderRadius: BorderRadius.circular(kRadiusPill),
                ),
                child: Padding(
                  padding: live ? const EdgeInsets.symmetric(horizontal: kS8, vertical: kS4) : EdgeInsets.zero,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const _RecordLoop(dot: true),
                      const SizedBox(width: kS8),
                      Text(demo ? 'Gravació simulada' : 'Gravant', style: appText(14, 600, color: c.textPrimary)),
                    ],
                  ),
                ),
              ),
            ),
          if (showSwitch)
            Positioned(
              right: 22,
              top: 22,
              child: AppIconButton(
                AppIcons.swap,
                label: 'Canvia de càmera, ara ${back ? 'la del darrere' : 'la frontal'}',
                onPressed: onSwitch,
                raised: true,
              ),
            ),
        ],
      ),
    ));
  }
}

class _CoverPreview extends StatelessWidget {
  final CameraController controller;

  const _CoverPreview(this.controller);

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<CameraValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          final size = value.previewSize!;
          final orientation = value.recordingOrientation ??
              value.previewPauseOrientation ??
              value.lockedCaptureOrientation ??
              value.deviceOrientation;
          final landscape = orientation == DeviceOrientation.landscapeLeft ||
              orientation == DeviceOrientation.landscapeRight;
          return FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: kIsWeb || landscape ? size.width : size.height,
              height: kIsWeb || landscape ? size.height : size.width,
              child: CameraPreview(controller),
            ),
          );
        },
      );
}

class _CameraCorners extends CustomPainter {
  final Color color;
  const _CameraCorners(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(kS16);
    final line = Paint()
      ..color = color.withValues(alpha: .7)
      ..strokeWidth = 1.5;
    for (final (corner, dx, dy) in [
      (rect.topLeft, 22.0, 22.0),
      (rect.topRight, -22.0, 22.0),
      (rect.bottomLeft, 22.0, -22.0),
      (rect.bottomRight, -22.0, -22.0),
    ]) {
      canvas.drawLine(corner, corner + Offset(dx, 0), line);
      canvas.drawLine(corner, corner + Offset(0, dy), line);
    }
  }

  @override
  bool shouldRepaint(_CameraCorners old) => old.color != color;
}

class _RecordControls extends StatelessWidget {
  final bool recording;
  final Duration elapsed;
  final VoidCallback? onStart;
  final VoidCallback onStop;
  final FocusNode stopFocus;

  const _RecordControls({
    required this.recording,
    required this.elapsed,
    required this.onStart,
    required this.onStop,
    required this.stopFocus,
  });

  @override
  Widget build(BuildContext context) {
    const start = 'Comença a gravar';
    final side = context.isSide;
    final diameter = side ? 52.0 : 64.0;
    final c = context.colors;
    final control = recording
        ? AppButton('Atura i envia', icon: AppIcons.stop, focusNode: stopFocus, onPressed: onStop)
        : Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              AppPressable(
                label: start,
                onPressed: onStart,
                pressedScale: .97,
                builder: (context, states) => AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
                  width: diameter,
                  height: diameter,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: states.contains(WidgetState.hovered) ? c.ctaHover : c.cta,
                  ),
                  child: AppIcon(AppIcons.cam, size: kS24, color: c.onCta),
                ),
              ),
              Positioned.fill(child: IgnorePointer(child: _RecordLoop(dot: false))),
            ],
          );
    final seconds = (elapsed.inSeconds % 60).toString().padLeft(2, '0');
    final clock = recording
        ? Semantics(
            label: 'Temps gravat',
            value: '${elapsed.inMinutes}:$seconds',
            excludeSemantics: true,
            child: Text(
              '${elapsed.inMinutes}:$seconds',
              style: appText(15, 500, color: c.textSecondary).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          )
        : ExcludeSemantics(child: Text(start, style: appText(15, 500, color: c.textSecondary)));
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: side ? 64 : 112),
      child: side
          ? Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: kS12,
              children: [control, clock],
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [control, const SizedBox(height: kS8), clock],
            ),
    );
  }
}

class _RecordingBar extends StatelessWidget {
  final bool recording;
  final Duration elapsed;

  const _RecordingBar({required this.recording, required this.elapsed});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: kS4,
      child: recording
          ? ClipRRect(
              borderRadius: BorderRadius.circular(kRadius4),
              child: ColoredBox(
                color: c.track,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: (elapsed.inSeconds / 60).clamp(0, 1)),
                  duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(seconds: 1),
                  builder: (context, value, _) => FractionallySizedBox(
                    key: const ValueKey('recording-progress'),
                    alignment: Alignment.centerLeft,
                    widthFactor: value,
                    child: ColoredBox(color: c.mark),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

class _RecordLoop extends StatefulWidget {
  final bool dot;

  const _RecordLoop({required this.dot});

  @override
  State<_RecordLoop> createState() => _RecordLoopState();
}

class _RecordLoopState extends State<_RecordLoop> with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.dot ? 3200 : 4000),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animation.loop(MotionScope.loopsOf(context));
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (widget.dot) {
      return AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          final t = _animation.value;
          final wave = Curves.easeInOut.transform(t <= .5 ? 2 * t : 2 * (1 - t));
          return Opacity(opacity: MediaQuery.disableAnimationsOf(context) ? 1 : 1 - .5 * wave, child: child);
        },
        child: SizedBox.square(
          dimension: kS8,
          child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: c.low)),
        ),
      );
    }
    if (MediaQuery.disableAnimationsOf(context) || !_animation.isAnimating && _animation.value == 0) {
      return const SizedBox.shrink();
    }
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final t = Curves.easeOut.transform((_animation.value / .7).clamp(0, 1));
        return Transform.scale(scale: 1 + .4 * t, child: Opacity(opacity: .45 * (1 - t), child: child));
      },
      child: DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.mark, width: 1.5)),
      ),
    );
  }
}

class _InterviewStatus extends StatelessWidget {
  final String title;
  final String body;
  final bool sending;

  const _InterviewStatus({required this.title, required this.body, this.sending = false});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final side = context.isSide;
    final size = context.isPhone ? 30.0 : 36.0;
    return Semantics(
      liveRegion: true,
      child: Column(
        children: [
          const AppSpinner(),
          const SizedBox(height: 28),
          ScreenTitle(
            title,
            style: Theme.of(context).textTheme.headlineLarge!.copyWith(fontSize: size, letterSpacing: size * -.015),
          ),
          const SizedBox(height: kS12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 34 * 16),
            child: Text(body, textAlign: TextAlign.center, style: appText(16, 500, height: 1.55, color: c.textSecondary)),
          ),
          if (sending) ...[
            SizedBox(height: side ? 14 : 26),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (index, text) in const [
                  'Pujant el vídeo',
                  'Després, s’analitza la resposta',
                  'Al final, es genera l’informe',
                ].indexed)
                  Padding(
                    padding: EdgeInsets.only(top: index == 0 ? 0 : (side ? kS6 : kS12)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: kS8,
                          height: kS8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: index == 0 ? c.mark : null,
                            border: Border.all(color: index == 0 ? c.mark : c.borderStrong, width: 1.5),
                          ),
                        ),
                        const SizedBox(width: kS12),
                        Flexible(child: Text(text, style: appText(16, index == 0 ? 600 : 500,
                            color: index == 0 ? c.textPrimary : c.textSecondary))),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
