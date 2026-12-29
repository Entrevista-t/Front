import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'app_pressable.dart';

/// A pill with a few choices of equal width, one of them selected.
class Segmented<T> extends StatelessWidget {
  /// Accessible name of the group.
  final String label;

  /// Value and text of each choice, in order.
  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onChanged;

  const Segmented({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: label,
      child: Container(
        // With the border this is the design's 3 px inside a 1 px line.
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: c.glassBg,
          border: Border.all(color: c.borderSubtle),
          borderRadius: BorderRadius.circular(kRadiusPill),
        ),
        // Equal widths, and as high as the highest when a text wraps.
        child: IntrinsicWidth(
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final option in options.entries) Expanded(child: _buildOption(context, option.key, option.value)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOption(BuildContext context, T value, String text) {
    final c = context.colors;
    final on = value == selected;
    return AppPressable(
      onPressed: () => onChanged(value),
      // Announced as a radio button; `toggled` would be a switch.
      selected: on,
      pressedScale: 1,
      builder: (context, states) => AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
        curve: Curves.ease,
        constraints: const BoxConstraints(minHeight: kTapTarget),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: c.bgElevated.withValues(alpha: on ? 1 : 0),
          // Outside, as the design's shadow line: it takes no room.
          border: Border.all(
            color: c.borderStrong.withValues(alpha: on ? 1 : 0),
            strokeAlign: BorderSide.strokeAlignOutside,
          ),
          borderRadius: BorderRadius.circular(kRadiusPill),
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: appText(16, 600, color: on ? c.textPrimary : c.textSecondary),
          ),
        ),
      ),
    );
  }
}
