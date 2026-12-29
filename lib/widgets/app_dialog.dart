import 'dart:math' show min;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import 'app_button.dart';
import 'balanced_text.dart';

/// Opens [child] as a modal dialog: fades in 350 ms and out 200 ms, keeps the focus inside and
/// closes with Escape. [closeOnBackdrop] says whether a click outside also closes it.
/// [barrierColor] replaces the scrim, for a [child] that paints its own.
Future<T?> showAppDialog<T>(BuildContext context, {required Widget child, bool closeOnBackdrop = false, Color? barrierColor}) {
  return Navigator.of(context, rootNavigator: true).push(_AppDialogRoute<T>(
    still: MediaQuery.disableAnimationsOf(context),
    barrierColor: barrierColor ?? context.colors.scrim,
    pageBuilder: (_, __, ___) => Stack(children: [
      if (!closeOnBackdrop)
        Positioned.fill(child: ExcludeSemantics(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () {}))),
      Center(child: Material(type: MaterialType.transparency, child: child)),
    ]),
  ));
}

class _AppDialogRoute<T> extends RawDialogRoute<T> {
  _AppDialogRoute({required this.still, required super.pageBuilder, required super.barrierColor})
      : super(
          barrierDismissible: true, // also what enables Escape
          barrierLabel: 'Tanca',
          transitionDuration: still ? Duration.zero : const Duration(milliseconds: 350),
          // The default lets Tab leave the page on the web.
          traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
          transitionBuilder: (_, animation, __, child) => FadeTransition(
            // Flipped on the way out, so that leaving eases the same way as entering.
            opacity: CurvedAnimation(parent: animation, curve: Curves.ease, reverseCurve: Curves.ease.flipped),
            child: child,
          ),
        );

  final bool still;

  @override
  Duration get reverseTransitionDuration => still ? Duration.zero : const Duration(milliseconds: 200);
}

/// The card of a dialog: [child] scrolls when the screen is too low, [footer] stays under it.
class AppDialog extends StatelessWidget {
  /// Accessible name, the title of the dialog.
  final String label;
  final Widget child;
  final Widget? footer;
  final double width;
  final EdgeInsets padding;

  const AppDialog({
    super.key,
    required this.label,
    required this.child,
    this.footer,
    this.width = 480,
    this.padding = const EdgeInsets.symmetric(horizontal: 28, vertical: 26),
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final screen = MediaQuery.sizeOf(context);
    return Semantics(
      // Both: the web takes the name of a dialog only from a node that has the two.
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: label,
      child: Container(
        width: min(width, screen.width - 32),
        constraints: BoxConstraints(maxHeight: screen.height - 24),
        padding: padding,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.bgElevated,
          borderRadius: BorderRadius.circular(kRadiusGlass),
          border: Border.all(color: c.borderSubtle),
          boxShadow: c.raisedShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The next card starts at its top, wherever the last one was scrolled to.
            Flexible(child: SingleChildScrollView(key: ValueKey(label), child: child)),
            if (footer != null) footer!,
          ],
        ),
      ),
    );
  }
}

/// Asks before something that cannot be undone. The focus starts on [keep]; only [confirm] answers true.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String keep,
  required String confirm,
}) async =>
    await showAppDialog<bool>(context, child: _ConfirmDialog(title, body, keep, confirm)) ?? false;

class _ConfirmDialog extends StatelessWidget {
  final String title;
  final String body;
  final String keep;
  final String confirm;

  const _ConfirmDialog(this.title, this.body, this.keep, this.confirm);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final keepButton = AppButton(
      keep,
      kind: AppButtonKind.text,
      autofocus: true,
      onPressed: () => Navigator.of(context).pop(false),
    );
    final confirmButton = AppButton(confirm, danger: true, onPressed: () => Navigator.of(context).pop(true));
    return AppDialog(
      label: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: BalancedText(title, textAlign: TextAlign.start, style: Theme.of(context).textTheme.headlineSmall!),
          ),
          const SizedBox(height: kS8),
          Text(body, style: appText(16, 500, height: 1.55, color: c.textSecondary)),
          const SizedBox(height: kS24),
          // On a phone two long texts do not fit beside each other.
          if (context.isPhone) ...[
            keepButton,
            const SizedBox(height: kS12),
            confirmButton,
          ] else
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: kS12,
              overflowSpacing: kS12,
              children: [keepButton, confirmButton],
            ),
        ],
      ),
    );
  }
}
