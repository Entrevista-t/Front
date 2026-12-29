import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'app_icons.dart';
import 'app_pressable.dart';

/// A labelled text field: label above, 48 px box, the error under it.
///
/// The box is painted here and not by the input decoration: the design's border fades in .2 s or not at all,
/// and it does not change on focus, where the outline of every other control is drawn around it.
class AppField extends StatefulWidget {
  /// Shown above the box; also the field's accessible name.
  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Turns the border red and is shown under the box.
  final String? error;

  /// Under the error: a note or a list of criteria.
  final Widget? helper;

  /// A button inside the right edge, such as the one that shows the password.
  final Widget? suffix;
  final String? hint;
  final bool enabled;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const AppField({
    super.key,
    required this.label,
    this.controller,
    this.focusNode,
    this.error,
    this.helper,
    this.suffix,
    this.hint,
    this.enabled = true,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  FocusNode? _own;
  bool _focused = false;
  bool _hovered = false;

  FocusNode get _node => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _node.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(AppField old) {
    super.didUpdateWidget(old);
    if (old.focusNode == widget.focusNode) return;
    (old.focusNode ?? _own)?.removeListener(_onFocus);
    _node.addListener(_onFocus);
    _onFocus();
  }

  @override
  void dispose() {
    _node.removeListener(_onFocus);
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final error = widget.error;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: Text(widget.label, style: appText(14, 600, color: c.textPrimary))),
        const SizedBox(height: kS6),
        _buildBox(context),
        if (error != null) ...[
          const SizedBox(height: kS6),
          _buildError(context, error),
        ],
        if (widget.helper != null) ...[
          const SizedBox(height: kS6),
          widget.helper!,
        ],
      ],
    );
  }

  void _onFocus() {
    if (_focused != _node.hasFocus) setState(() => _focused = _node.hasFocus);
  }

  Widget _buildBox(BuildContext context) {
    final c = context.colors;
    final still = MediaQuery.disableAnimationsOf(context);
    final radius = BorderRadius.circular(kRadiusMd);
    final border = widget.error != null
        ? Border.all(color: c.low, width: 2)
        : Border.all(
            color: !widget.enabled
                ? c.borderSubtle
                : _hovered
                    ? c.textPrimary
                    : c.borderStrong,
          );
    return CustomPaint(
      foregroundPainter: _focused ? FocusRing(c.accent, radius) : null,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: still ? Duration.zero : const Duration(milliseconds: 200),
          curve: Curves.ease,
          constraints: const BoxConstraints(minHeight: kInputHeight),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.bgElevated, borderRadius: radius),
          // In front, so that a wider border does not move the text
          foregroundDecoration: BoxDecoration(border: border, borderRadius: radius),
          child: Stack(
            alignment: Alignment.centerRight,
            children: [
              _buildInput(context),
              if (widget.suffix != null) Padding(padding: const EdgeInsets.only(right: 2), child: widget.suffix),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInput(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: widget.label,
      child: TextField(
        controller: widget.controller,
        focusNode: _node,
        enabled: widget.enabled,
        obscureText: widget.obscureText,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        autofillHints: widget.autofillHints,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        style: appText(16, 500, height: 1.5, color: c.textPrimary),
        decoration: InputDecoration(
          hintText: widget.hint,
          isDense: true,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          // 24 of text and twice 12 make the 48 px box clickable everywhere
          contentPadding: EdgeInsets.fromLTRB(15, kS12, widget.suffix == null ? 15 : 52, kS12),
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, String error) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: AppIcon(AppIcons.warn, size: 18, color: c.low),
          ),
          const SizedBox(width: kS6),
          Expanded(child: Text(error, style: appText(14, 500, color: c.low))),
        ],
      ),
    );
  }
}
