import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import 'app_icons.dart';

/// A whole page that says one thing: a round icon, a title, a line of text and what can be done.
class MessageView extends StatelessWidget {
  final AppIcons icon;
  final String title;
  final String body;
  final List<Widget> actions;

  /// Something went wrong: the icon is red and the title is read out.
  final bool alert;

  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actions = const [],
    this.alert = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final side = context.isSide;
    final phone = context.isPhone;
    final bubble = side ? 56.0 : 88.0;
    final size = phone ? 30.0 : 36.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: bubble,
          height: bubble,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c.glassBg,
            border: Border.all(color: c.borderSubtle),
          ),
          child: AppIcon(icon, size: side ? 24 : 32, stroke: 1.3, color: alert ? c.low : c.accent),
        ),
        SizedBox(height: side ? kS12 : 28),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: size * 20),
          child: Semantics(
            container: true,
            header: true,
            liveRegion: alert,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineLarge!.copyWith(fontSize: size, letterSpacing: size * -.015),
            ),
          ),
        ),
        const SizedBox(height: kS12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 34 * 16),
          child: Text(body, textAlign: TextAlign.center, style: appText(16, 500, height: 1.55, color: c.textSecondary)),
        ),
        if (actions.isNotEmpty) ...[
          SizedBox(height: side ? kS16 : kS32),
          // On a phone each button takes the whole width.
          if (phone)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, action) in actions.indexed) ...[if (i > 0) const SizedBox(height: kS12), action],
              ],
            )
          else
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: kS12,
              runSpacing: kS12,
              children: actions,
            ),
        ],
      ],
    );
  }
}
