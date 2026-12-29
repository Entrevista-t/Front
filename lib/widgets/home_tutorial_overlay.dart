import 'dart:async';
import 'dart:math' show max, min;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import 'app_button.dart';
import 'app_dialog.dart';
import 'app_icons.dart';
import 'balanced_text.dart';

/// One step of the home spotlight tutorial.
class TutorialStep {
  final String title;
  final String description;
  final GlobalKey targetKey;
  final AppIcons icon;

  /// Rounds the spotlight hole into a circle, for round icon buttons.
  final bool circular;

  const TutorialStep({
    required this.title,
    required this.description,
    required this.targetKey,
    required this.icon,
    this.circular = false,
  });
}

/// Shows the four-step spotlight tutorial over the home screen.
Future<void> startHomeTutorial(BuildContext context, List<TutorialStep> steps) => showAppDialog<void>(
      context,
      barrierColor: Colors.transparent,
      child: HomeTutorialOverlay._(steps: steps),
    );

class HomeTutorialOverlay extends StatefulWidget {
  final List<TutorialStep> steps;

  const HomeTutorialOverlay._({required this.steps});

  @override
  State<HomeTutorialOverlay> createState() => _TutorialOverlayState();
}

typedef _TargetGeometry = ({Rect bounds, Rect? viewport});

class _TutorialOverlayState extends State<HomeTutorialOverlay>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final _spotlightKey = GlobalKey();
  final _primary = FocusNode();

  late final _holeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  late final _cardCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
  late final _holeAnimation = CurvedAnimation(parent: _holeCtrl, curve: const Cubic(0.65, 0, 0.35, 1));
  late final _cardAnimation = CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOut);
  Timer? _delayTimer;

  int _step = 0;
  _TargetGeometry? _target;
  RRect? _fromHole;
  bool _still = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _holeCtrl.value = 1;
    _cardCtrl.value = 1;
    _target = _measureTarget();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ensureTargetVisible();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (_still) {
      _delayTimer?.cancel();
      _holeCtrl.value = 1;
      _cardCtrl.value = 1;
    }
  }

  @override
  void didChangeMetrics() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ensureTargetVisible();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _delayTimer?.cancel();
    _holeAnimation.dispose();
    _cardAnimation.dispose();
    _holeCtrl.dispose();
    _cardCtrl.dispose();
    _primary.dispose();
    super.dispose();
  }

  _TargetGeometry? _measureTarget() {
    final obj = widget.steps[_step].targetKey.currentContext?.findRenderObject();
    if (obj is! RenderBox || !obj.hasSize || !obj.attached) return null;
    final RenderObject? viewport = RenderAbstractViewport.maybeOf(obj);
    return (
      bounds: obj.localToGlobal(Offset.zero) & obj.size,
      viewport: viewport is RenderBox ? viewport.localToGlobal(Offset.zero) & viewport.size : null,
    );
  }

  void _ensureTargetVisible() {
    final targetContext = widget.steps[_step].targetKey.currentContext;
    final target = _measureTarget();
    final viewport = target?.viewport;
    if (targetContext != null && target != null && viewport != null) {
      final rect = target.bounds;
      if (_step == 2) {
        // Keep the first category row in view. Scrolling to fit the last row can remove the room for the coach.
        if (rect.top < viewport.top || rect.top >= viewport.bottom) {
          final position = Scrollable.of(targetContext).position;
          position.jumpTo(position.minScrollExtent);
        }
      } else if (rect.top < viewport.top || rect.bottom > viewport.bottom) {
        unawaited(Scrollable.ensureVisible(targetContext, alignment: rect.top < viewport.top ? 0 : 1));
      }
    }
    final next = _measureTarget();
    if (next != _target) setState(() => _target = next);
  }

  void _go(int next) {
    final render = _spotlightKey.currentContext?.findRenderObject();
    if (render is _RenderSpotlight) {
      _fromHole = render.currentHole;
    }
    setState(() {
      _step = next;
      _target = _measureTarget();
    });
    if (_still) {
      _delayTimer?.cancel();
      _holeCtrl.value = 1;
      _cardCtrl.value = 1;
    } else {
      _holeCtrl.forward(from: 0);
      _cardCtrl.value = 0;
      _delayTimer?.cancel();
      _delayTimer = Timer(const Duration(milliseconds: 220), () {
        if (mounted) _cardCtrl.forward(from: 0);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ensureTargetVisible();
      _primary.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final step = widget.steps[_step];
    final last = _step == widget.steps.length - 1;
    final inset = context.isTiny
        ? 10.0
        : context.isPhone
            ? 14.0
            : kS16;
    return SizedBox.expand(
      child: AnimatedBuilder(
        animation: _holeAnimation,
        builder: (context, child) => _SpotlightFrame(
          key: _spotlightKey,
          target: _target,
          padding: step.circular ? 6.0 : 10.0,
          circular: step.circular,
          isPhone: context.isPhone,
          preferSide: _step == 2,
          fromHole: _fromHole,
          t: _holeAnimation.value,
          scrim: c.scrim,
          outline: c.mark.withValues(alpha: 0.6),
          child: child!,
        ),
        child: FadeTransition(
          opacity: _cardAnimation,
          alwaysIncludeSemantics: true,
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: step.title,
            child: Container(
              key: const ValueKey('tutorial-card'),
              padding: const EdgeInsets.fromLTRB(kS20, kS20, kS20, 14),
              decoration: BoxDecoration(
                color: c.bgElevated,
                borderRadius: BorderRadius.circular(kRadiusGlass),
                border: Border.all(color: c.borderSubtle),
                boxShadow: c.raisedShadow,
              ),
              // Scrolls when the window is lower than the card, as at 400 % zoom.
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        ExcludeSemantics(
                          child: Container(
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: c.tint),
                            child: AppIcon(step.icon, size: kIconSize, color: c.accent),
                          ),
                        ),
                        const SizedBox(width: kS12),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: BalancedText(
                              step.title,
                              textAlign: TextAlign.left,
                              style: Theme.of(context).textTheme.titleLarge!,
                            ),
                          ),
                        ),
                        const SizedBox(width: kS12),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            '${_step + 1} de ${widget.steps.length}',
                            style: appText(14, 500, height: 1.5, color: c.textSecondary).copyWith(
                              fontFeatures: const [FontFeature.tabularFigures(), FontFeature.liningFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      step.description,
                      textAlign: TextAlign.left,
                      style: appText(15, 500, height: 1.55, color: c.textSecondary),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Wrap(
                        alignment: _step > 0 ? WrapAlignment.spaceBetween : WrapAlignment.end,
                        spacing: kS4,
                        runSpacing: kS4,
                        children: [
                          if (_step > 0)
                            AppButton(
                              'Anterior',
                              kind: AppButtonKind.text,
                              compact: true,
                              inset: inset,
                              onPressed: () => _go(_step - 1),
                            ),
                          Wrap(
                            alignment: WrapAlignment.end,
                            spacing: kS4,
                            runSpacing: kS4,
                            children: [
                              AppButton(
                                last ? 'Tanca' : 'Omet',
                                kind: AppButtonKind.text,
                                compact: true,
                                inset: inset,
                                muted: true,
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                              AppButton(
                                last ? 'Entesos' : 'Següent',
                                key: const ValueKey('primary'),
                                compact: true,
                                inset: inset,
                                autofocus: true,
                                focusNode: _primary,
                                onPressed: last ? () => Navigator.of(context).pop() : () => _go(_step + 1),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpotlightFrame extends SingleChildRenderObjectWidget {
  final _TargetGeometry? target;
  final double padding;
  final bool circular;
  final bool isPhone;
  final bool preferSide;
  final RRect? fromHole;
  final double t;
  final Color scrim;
  final Color outline;

  const _SpotlightFrame({
    super.key,
    required this.target,
    required this.padding,
    required this.circular,
    required this.isPhone,
    required this.preferSide,
    required this.fromHole,
    required this.t,
    required this.scrim,
    required this.outline,
    required super.child,
  });

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSpotlight(
        target: target,
        padding: padding,
        circular: circular,
        isPhone: isPhone,
        preferSide: preferSide,
        fromHole: fromHole,
        t: t,
        scrim: scrim,
        outline: outline,
      );

  @override
  void updateRenderObject(BuildContext context, _RenderSpotlight renderObject) {
    renderObject
      ..target = target
      ..padding = padding
      ..circular = circular
      ..isPhone = isPhone
      ..preferSide = preferSide
      ..fromHole = fromHole
      ..t = t
      ..scrim = scrim
      ..outline = outline;
  }
}

class _RenderSpotlight extends RenderShiftedBox {
  _RenderSpotlight({
    required _TargetGeometry? target,
    required double padding,
    required bool circular,
    required bool isPhone,
    required bool preferSide,
    required RRect? fromHole,
    required double t,
    required Color scrim,
    required Color outline,
  })  : _target = target,
        _padding = padding,
        _circular = circular,
        _isPhone = isPhone,
        _preferSide = preferSide,
        _fromHole = fromHole,
        _t = t,
        _scrim = scrim,
        _outline = outline,
        super(null);

  _TargetGeometry? _target;
  set target(_TargetGeometry? value) {
    if (_target == value) return;
    _target = value;
    markNeedsLayout();
  }

  double _padding;
  set padding(double value) {
    if (_padding == value) return;
    _padding = value;
    markNeedsLayout();
  }

  bool _circular;
  set circular(bool value) {
    if (_circular == value) return;
    _circular = value;
    markNeedsLayout();
  }

  bool _isPhone;
  set isPhone(bool value) {
    if (_isPhone == value) return;
    _isPhone = value;
    markNeedsLayout();
  }

  bool _preferSide;
  set preferSide(bool value) {
    if (_preferSide == value) return;
    _preferSide = value;
    markNeedsLayout();
  }

  RRect? _fromHole;
  set fromHole(RRect? value) {
    if (_fromHole == value) return;
    _fromHole = value;
    markNeedsPaint();
  }

  double _t;
  set t(double value) {
    if (_t == value) return;
    _t = value;
    markNeedsPaint();
  }

  Color _scrim;
  set scrim(Color value) {
    if (_scrim == value) return;
    _scrim = value;
    markNeedsPaint();
  }

  Color _outline;
  set outline(Color value) {
    if (_outline == value) return;
    _outline = value;
    markNeedsPaint();
  }

  RRect _finalHole = RRect.zero;

  RRect get currentHole => _fromHole == null || _t >= 1.0 ? _finalHole : RRect.lerp(_fromHole, _finalHole, _t)!;

  @override
  void performLayout() {
    final screen = constraints.biggest;
    final frame = (Offset.zero & screen).deflate(4);
    final viewport = _target?.viewport;
    final clip = viewport == null ? frame : frame.intersect(viewport);
    final hole = _target?.bounds.inflate(_padding).intersect(clip) ?? Rect.zero;
    final defaultWidth = min(360.0, max(0.0, screen.width - 24));
    final defaultHeight = child!.getDryLayout(BoxConstraints.tightFor(width: defaultWidth)).height;

    final top = hole.isEmpty ? screen.height / 2 : hole.top;
    var bot = hole.isEmpty ? top : hole.bottom;
    final lf = hole.isEmpty ? screen.width / 2 : hole.left;
    final rt = hole.isEmpty ? lf : hole.right;

    final below = bot + 14 + defaultHeight <= screen.height - 12;
    final above = top - 14 - defaultHeight >= 12;
    final tight = !below && !above;
    final right = (tight || _preferSide) && rt + 16 + defaultWidth <= screen.width - 12;
    final left = tight && !right && lf - 28 >= 280;
    final w = left ? min(360.0, lf - 28) : defaultWidth;
    final h = left ? child!.getDryLayout(BoxConstraints.tightFor(width: w)).height : defaultHeight;

    final double cardTop;
    if (left || right) {
      cardTop = (top + (bot - top - h) / 2).clamp(12.0, max(12.0, screen.height - h - 12));
    } else if (below) {
      cardTop = bot + 14;
    } else if (above) {
      cardTop = top - 14 - h;
    } else {
      cardTop = max(12.0, screen.height - h - 12);
      // On a narrow phone, keep the coach in the reserved lower band of the screen.
      if (_isPhone) bot = min(bot, cardTop - 14);
    }

    final rawLeft = left ? lf - 16 - w : (right ? rt + 16 : (lf + rt - w) / 2);
    final cardLeft = rawLeft.clamp(12.0, max(12.0, screen.width - w - 12)).toDouble();

    final holeRadius = _circular ? max(rt - lf, bot - top) / 2 : kRadius18;
    _finalHole = hole.isEmpty || bot <= top
        ? RRect.zero
        : RRect.fromRectAndRadius(Rect.fromLTRB(lf, top, rt, bot), Radius.circular(holeRadius));

    child!.layout(
      BoxConstraints(minWidth: w, maxWidth: w, maxHeight: max(0.0, screen.height - 24)),
      parentUsesSize: true,
    );
    (child!.parentData as BoxParentData).offset = Offset(cardLeft, cardTop);
    size = screen;
  }

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final hole = currentHole.shift(offset);
    final full = offset & size;
    final bg = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(full)
      ..addRRect(hole);
    context.canvas
      ..drawPath(bg, Paint()..color = _scrim)
      ..drawRRect(
        hole.inflate(0.75),
        Paint()
          ..color = _outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    super.paint(context, offset);
  }
}
