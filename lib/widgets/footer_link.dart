import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_pressable.dart';

/// A link in the footer of a page.
class FooterLink extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final FocusNode? focusNode;

  const FooterLink(this.label, {super.key, required this.onPressed, this.focusNode});

  @override
  Widget build(BuildContext context) => AppPressable(
        onPressed: onPressed,
        focusNode: focusNode,
        link: true,
        pressedScale: 1,
        radius: BorderRadius.circular(kRadiusSm),
        builder: (context, states) => ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kTapTarget, minWidth: kTapTarget),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: states.contains(WidgetState.hovered)
                  ? TextStyle(color: context.colors.textPrimary, decoration: TextDecoration.underline)
                  : null,
            ),
          ),
        ),
      );
}
