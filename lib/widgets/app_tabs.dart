import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import 'app_pressable.dart';

/// The row of tabs of a report or a profile. Tab stops only on the current one; the arrows, Home and End choose
/// another one, which gets the focus. The panel is the caller's.
class AppTabs extends StatefulWidget {
  /// Accessible name of the group.
  final String label;
  final List<String> ids;
  final List<String> labels;
  final String current;
  final ValueChanged<String> onChange;

  const AppTabs({
    super.key,
    required this.label,
    required this.ids,
    required this.labels,
    required this.current,
    required this.onChange,
  });

  @override
  State<AppTabs> createState() => _AppTabsState();
}

class _AppTabsState extends State<AppTabs> {
  late final _nodes = [for (final _ in widget.ids) FocusNode()];

  @override
  void didUpdateWidget(AppTabs old) {
    super.didUpdateWidget(old);
    // Whatever chose the tab, the keyboard goes on from there.
    if (old.current != widget.current) _nodes[widget.ids.indexOf(widget.current)].requestFocus();
  }

  @override
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A phone on its side has a narrow column for them; a narrow phone centres the rows they wrap into.
    final side = context.isSide;
    final spread = context.isPhone && !context.isTiny && !side;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: widget.label,
        child: Padding(
          padding: EdgeInsets.all(context.isPhone || side ? 0 : 3),
          child: SizedBox(
            width: context.isPhone || side ? double.infinity : null,
            child: Wrap(
              alignment: spread ? WrapAlignment.spaceBetween : (side ? WrapAlignment.start : WrapAlignment.center),
              spacing: spread || context.isTiny ? 0 : (side ? 2 : kS4),
              children: [for (var i = 0; i < widget.ids.length; i++) _buildTab(context, i)],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTab(BuildContext context, int i) {
    final c = context.colors;
    final on = widget.ids[i] == widget.current;
    final side = context.isSide;
    final inset = context.isTiny
        ? 13.0
        : side
            ? 12.0
            : context.isPhone
                ? (MediaQuery.sizeOf(context).width * .021).clamp(5.0, 10.0)
                : 18.0;
    final fade = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200);
    return ExcludeFocusTraversal(
      excluding: !on,
      child: AppPressable(
        onPressed: () => widget.onChange(widget.ids[i]),
        selected: on,
        pressedScale: 1,
        focusNode: _nodes[i],
        builder: (context, states) => AnimatedContainer(
          duration: fade,
          curve: Curves.ease,
          constraints: const BoxConstraints(minHeight: kTapTarget, minWidth: kTapTarget),
          padding: EdgeInsets.symmetric(horizontal: inset),
          decoration: BoxDecoration(
            color: c.bgElevated.withValues(alpha: on ? 1 : 0),
            // Outside, as the design's shadow line: it takes no room.
            border: Border.all(
              color: c.borderStrong.withValues(alpha: on ? 1 : 0),
              strokeAlign: BorderSide.strokeAlignOutside,
            ),
            borderRadius: BorderRadius.circular(kRadiusPill),
            boxShadow: on ? kShadowTab : null,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: AnimatedDefaultTextStyle(
              duration: fade,
              style: appText(
                side || context.isPhone ? 14 : 15,
                600,
                color: on || states.contains(WidgetState.hovered) ? c.textPrimary : c.textSecondary,
              ),
              child: Text(widget.labels[i], softWrap: false),
            ),
          ),
        ),
      ),
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final at = widget.ids.indexOf(widget.current), count = widget.ids.length;
    final to = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => (at + 1) % count,
      LogicalKeyboardKey.arrowLeft => (at - 1 + count) % count,
      LogicalKeyboardKey.home => 0,
      LogicalKeyboardKey.end => count - 1,
      _ => null,
    };
    if (to == null) return KeyEventResult.ignored;
    _nodes[to].requestFocus();
    widget.onChange(widget.ids[to]);
    return KeyEventResult.handled;
  }
}
