import 'package:flutter/material.dart';

import 'balanced_text.dart';

/// The title of a screen. It takes the focus when the screen opens, so that a screen reader reads it first and Tab
/// goes on from there. It shows no ring, because nothing can be done with it.
class ScreenTitle extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign textAlign;

  /// Read out at once, for a message that something went wrong.
  final bool alert;

  const ScreenTitle(this.text, {super.key, this.style, this.textAlign = TextAlign.center, this.alert = false});

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        header: true,
        liveRegion: alert,
        child: Focus(
          autofocus: true,
          skipTraversal: true,
          child: BalancedText(text, textAlign: textAlign, style: style ?? Theme.of(context).textTheme.headlineLarge!),
        ),
      );
}
