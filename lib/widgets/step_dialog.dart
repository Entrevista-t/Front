import 'dart:math' show min;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import 'app_dialog.dart';
import 'app_pressable.dart';

/// One card of a [StepDialog].
class StepCard {
  final String title;
  final Widget body;

  /// Shown above the title; left out on a phone on its side.
  final Widget? picture;

  const StepCard({required this.title, required this.body, this.picture});
}

/// The button texts of a [StepDialog] that depend on its use.
class StepLabels {
  /// Closes before the last card; on the last one it reads "Tanca".
  final String skip;

  /// The main button of the last card.
  final String done;

  const StepLabels({this.skip = 'Omet', this.done = 'Comença'});
}

/// A dialog that is read card by card.
class StepDialog extends StatefulWidget {
  final List<StepCard> steps;

  /// 560 wide (720 on a phone on its side), with the dots under the text.
  final bool wide;
  final bool closeOnBackdrop;
  final StepLabels labels;

  /// Called after the main button of the last card has closed the dialog; not on any other way out.
  final VoidCallback? onDone;

  const StepDialog({
    super.key,
    required this.steps,
    this.wide = false,
    this.closeOnBackdrop = false,
    this.labels = const StepLabels(),
    this.onDone,
  });

  Future<void> show(BuildContext context) => showAppDialog<void>(context, closeOnBackdrop: closeOnBackdrop, child: this);

  @override
  State<StepDialog> createState() => _StepDialogState();
}

class _StepDialogState extends State<StepDialog> {
  final _primary = FocusNode();
  var _step = 0;

  @override
  void dispose() {
    _primary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.steps[_step];
    final side = context.isSide;
    return AppDialog(
      label: card.title,
      width: !widget.wide
          ? 480
          : side
              ? 720
              : 560,
      padding: const EdgeInsets.fromLTRB(kS12, kS12, kS12, 0),
      footer: _buildButtons(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (card.picture != null && !side) card.picture!,
          if (!widget.wide) _buildDots(context),
          _buildText(context, card),
          if (widget.wide) _buildDots(context),
        ],
      ),
    );
  }

  Widget _buildText(BuildContext context, StepCard card) {
    final side = context.isSide;
    final minHeight = side
        ? 0.0
        : widget.wide
            ? min(330.0, MediaQuery.sizeOf(context).height * .6)
            : 190.0;
    return TweenAnimationBuilder<double>(
      key: ValueKey(_step),
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 260),
      curve: Curves.easeOut,
      builder: (_, opacity, child) => Opacity(opacity: opacity, alwaysIncludeSemantics: true, child: child),
      child: Container(
        constraints: BoxConstraints(minHeight: minHeight),
        padding: EdgeInsets.fromLTRB(
          context.isPhone ? kS8 : 14,
          side
              ? kS8
              : widget.wide
                  ? 22
                  : 0,
          context.isPhone ? kS8 : 14,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(card.title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
            ),
            const SizedBox(height: kS8),
            DefaultTextStyle.merge(
              textAlign: TextAlign.center,
              style: appText(15, 500, height: 1.55, color: context.colors.textSecondary),
              child: card.body,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDots(BuildContext context) {
    final c = context.colors;
    // The dots carry the position for screen readers: a node without a size would be dropped.
    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Pas ${_step + 1} de ${widget.steps.length}',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.steps.length; i++)
              Container(
                width: i == _step ? 24 : 14,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: i == _step ? c.cta : c.track,
                  borderRadius: BorderRadius.circular(kRadius6),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildButtons(BuildContext context) {
    final last = _step == widget.steps.length - 1;
    final inset = context.isTiny
        ? 10.0
        : context.isPhone
            ? 14.0
            : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, kS12, 6, kS16),
      // Wraps instead of overflowing with large text.
      child: Wrap(
        alignment: _step == 0 ? WrapAlignment.end : WrapAlignment.spaceBetween,
        spacing: kS4,
        runSpacing: kS4,
        children: [
          if (_step > 0) _StepButton('Anterior', inset: inset, onPressed: () => _go(_step - 1)),
          Wrap(
            spacing: kS4,
            runSpacing: kS4,
            children: [
              _StepButton(
                last ? 'Tanca' : widget.labels.skip,
                inset: inset,
                muted: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
              _StepButton(
                last ? widget.labels.done : 'Següent',
                key: const ValueKey('primary'),
                inset: inset,
                primary: true,
                focusNode: _primary,
                onPressed: last ? _finish : () => _go(_step + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _go(int step) {
    setState(() => _step = step);
    // After the frame: the button pressed may be gone.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _primary.requestFocus();
    });
  }

  void _finish() {
    Navigator.of(context).pop();
    widget.onDone?.call();
  }
}

/// The buttons under a card. `AppButton` has neither the muted text nor the narrower padding of phones.
class _StepButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool primary;
  final bool muted;

  /// Padding at the sides; null is the usual one.
  final double? inset;
  final FocusNode? focusNode;

  const _StepButton(
    this.label, {
    super.key,
    required this.onPressed,
    required this.inset,
    this.primary = false,
    this.muted = false,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppPressable(
      onPressed: onPressed,
      focusNode: focusNode,
      autofocus: primary,
      builder: (context, states) {
        final hover = states.contains(WidgetState.hovered);
        return AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
          curve: Curves.ease,
          constraints: const BoxConstraints(minHeight: kButtonHeightCompact),
          padding: EdgeInsets.symmetric(horizontal: inset ?? (primary ? kS24 : 14), vertical: 10),
          decoration: BoxDecoration(
            color: primary
                ? (hover ? c.ctaHover : c.cta)
                : c.textPrimary.withValues(alpha: hover ? .07 : 0),
            borderRadius: BorderRadius.circular(kRadiusPill),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: appText(
                15,
                600,
                height: 1.2,
                color: primary
                    ? c.onCta
                    : hover
                        ? c.textPrimary
                        : muted
                            ? c.textSecondary
                            : c.accent,
              ),
            ),
          ),
        );
      },
    );
  }
}
