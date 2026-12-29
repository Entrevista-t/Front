import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/breakpoints.dart';

/// The card under the tabs of a report or a profile. A change of [tab] fades the new content in while the card takes
/// its new height.
class TabPanel extends StatelessWidget {
  final String tab;
  final Widget child;

  const TabPanel({super.key, required this.tab, required this.child});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final still = MediaQuery.disableAnimationsOf(context);
    final side = context.isSide, phone = context.isPhone;
    final radius = side || phone ? kRadiusXl : kRadiusGlass;
    Widget content = Padding(
      padding: side
          ? const EdgeInsets.symmetric(horizontal: 22, vertical: kS16)
          : phone
              ? const EdgeInsets.symmetric(horizontal: 18, vertical: kS16)
              : EdgeInsets.symmetric(horizontal: context.isShort ? 28 : kS32, vertical: context.isShort ? 22 : 28),
      child: TweenAnimationBuilder<double>(
        key: ValueKey(tab),
        tween: Tween(begin: 0, end: 1),
        duration: still ? Duration.zero : const Duration(milliseconds: 250),
        curve: Curves.ease,
        builder: (_, opacity, child) => Opacity(opacity: opacity, child: child),
        child: DefaultTextStyle.merge(textAlign: TextAlign.start, child: child),
      ),
    );
    if (!still) {
      content = AnimatedSize(
        duration: const Duration(milliseconds: 280),
        curve: const Cubic(.33, 1, .68, 1),
        alignment: Alignment.topCenter,
        child: content,
      );
    }
    return Container(
      width: double.infinity,
      decoration: c.cardShadow(radius),
      // A Container, so that the border takes its own pixel as in the design.
      child: Container(
        decoration: BoxDecoration(
          color: c.glassBg,
          border: Border.all(color: c.glassBorder),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: content,
      ),
    );
  }
}
