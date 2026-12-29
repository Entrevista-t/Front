import 'package:flutter/material.dart';
import '../services/web_bridge.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// The one interactive primitive: pointer, keyboard, focus ring, press scale and semantics.
/// Every button, link, tab, card and row is built on it.
class AppPressable extends StatefulWidget {
  /// Null disables the control.
  final VoidCallback? onPressed;

  /// Receives [WidgetState.hovered], [WidgetState.pressed] and [WidgetState.disabled].
  final Widget Function(BuildContext context, Set<WidgetState> states) builder;

  /// Accessible name. Required when the content is only an icon; replaces the content's own text.
  final String? label;
  final bool link;
  final bool? toggled;

  /// Makes the control one choice of a group, announced as a radio button: Flutter 3.27 for the web says nothing
  /// about `selected`.
  final bool? selected;
  final BorderRadius radius;
  final double pressedScale;
  final FocusNode? focusNode;
  final bool autofocus;

  const AppPressable({
    super.key,
    required this.onPressed,
    required this.builder,
    this.label,
    this.link = false,
    this.toggled,
    this.selected,
    this.radius = const BorderRadius.all(Radius.circular(100)),
    this.pressedScale = .985,
    this.focusNode,
    this.autofocus = false,
  });

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  final _states = <WidgetState>{};

  void _set(WidgetState state, bool on) {
    if (on ? _states.add(state) : _states.remove(state)) setState(() {});
  }

  @override
  void didUpdateWidget(AppPressable old) {
    super.didUpdateWidget(old);
    // Disabled in the middle of a press: its end is no longer heard.
    if (widget.onPressed == null) _states.remove(WidgetState.pressed);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final still = MediaQuery.disableAnimationsOf(context);
    final content = widget.builder(context, {
      if (enabled) ..._states.difference({WidgetState.focused}) else WidgetState.disabled,
    });
    // container: without its own node the tap action merges into the page's root node,
    // and a click anywhere on the background would trigger it.
    return Semantics(
      container: true,
      // Also for a link: the web engine gives a link no role unless it has an address, which would open twice.
      button: widget.selected == null ? true : null,
      link: widget.link,
      enabled: enabled,
      toggled: widget.toggled,
      inMutuallyExclusiveGroup: widget.selected == null ? null : true,
      checked: widget.selected,
      label: widget.label,
      child: FocusableActionDetector(
        enabled: enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowHoverHighlight: (on) => _set(WidgetState.hovered, on),
        onShowFocusHighlight: (on) => _set(WidgetState.focused, on && lastInputWasKey),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onPressed?.call()),
          // Flutter web binds Enter to this one and Space to the one above.
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(onInvoke: (_) => widget.onPressed?.call()),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          onTapDown: enabled ? (_) => _set(WidgetState.pressed, true) : null,
          // Any handler left on a disabled control would still announce it as tappable.
          onTapUp: enabled ? (_) => _set(WidgetState.pressed, false) : null,
          onTapCancel: enabled ? () => _set(WidgetState.pressed, false) : null,
          child: AnimatedScale(
            scale: _states.contains(WidgetState.pressed) ? widget.pressedScale : 1,
            duration: still ? Duration.zero : const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: CustomPaint(
              foregroundPainter:
                  _states.contains(WidgetState.focused) ? FocusRing(context.colors.accent, widget.radius) : null,
              child: Opacity(
                opacity: enabled ? 1 : kDisabledOpacity,
                child: widget.label == null ? content : ExcludeSemantics(child: content),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The 2 px outline at offset 3 around a focused control.
class FocusRing extends CustomPainter {
  final Color color;
  final BorderRadius radius;

  const FocusRing(this.color, this.radius);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
        radius.toRRect(Offset.zero & size).inflate(kFocusOffset + kFocusWidth / 2),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = kFocusWidth,
      );

  @override
  bool shouldRepaint(FocusRing oldDelegate) => oldDelegate.color != color || oldDelegate.radius != radius;
}
