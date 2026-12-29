import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Keeps line lengths balanced when [text] wraps onto two or more lines.
class BalancedText extends SingleChildRenderObjectWidget {
  final String text;
  final TextStyle style;
  final TextAlign textAlign;
  final int? maxLines;

  const BalancedText._({
    required this.text,
    required this.style,
    required this.textAlign,
    this.maxLines,
    required Widget child,
  }) : super(child: child);

  factory BalancedText(
    String text, {
    required TextStyle style,
    TextAlign textAlign = TextAlign.center,
    int? maxLines,
    TextOverflow? overflow,
  }) =>
      BalancedText._(
        text: text,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        child: Text(text, textAlign: textAlign, maxLines: maxLines, overflow: overflow, style: style),
      );

  @override
  RenderObject createRenderObject(BuildContext context) => RenderBalancedText(
        text: text,
        style: style,
        textAlign: textAlign,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: maxLines,
      );

  @override
  void updateRenderObject(BuildContext context, RenderBalancedText renderObject) {
    renderObject
      ..text = text
      ..style = style
      ..textAlign = textAlign
      ..textDirection = Directionality.of(context)
      ..textScaler = MediaQuery.textScalerOf(context)
      ..maxLines = maxLines;
  }
}

class RenderBalancedText extends RenderShiftedBox {
  RenderBalancedText({
    required String text,
    required TextStyle style,
    required TextAlign textAlign,
    required TextDirection textDirection,
    required TextScaler textScaler,
    int? maxLines,
  })  : _text = text,
        _style = style,
        _textAlign = textAlign,
        _textDirection = textDirection,
        _textScaler = textScaler,
        _maxLines = maxLines,
        super(null);

  String _text;
  set text(String value) {
    if (_text == value) return;
    _text = value;
    markNeedsLayout();
  }

  TextStyle _style;
  set style(TextStyle value) {
    if (_style == value) return;
    _style = value;
    markNeedsLayout();
  }

  TextAlign _textAlign;
  set textAlign(TextAlign value) {
    if (_textAlign == value) return;
    _textAlign = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (_textDirection == value) return;
    _textDirection = value;
    markNeedsLayout();
  }

  TextScaler _textScaler;
  set textScaler(TextScaler value) {
    if (_textScaler == value) return;
    _textScaler = value;
    markNeedsLayout();
  }

  int? _maxLines;
  set maxLines(int? value) {
    if (_maxLines == value) return;
    _maxLines = value;
    markNeedsLayout();
  }

  double _balancedWidth(double maxWidth) {
    if (!maxWidth.isFinite || maxWidth <= 0) return maxWidth;
    TextPainter paintAt(double w) => TextPainter(
          text: TextSpan(text: _text, style: _style),
          textAlign: _textAlign,
          textDirection: _textDirection,
          textScaler: _textScaler,
          maxLines: _maxLines,
        )..layout(maxWidth: w);
    final full = paintAt(maxWidth);
    final lines = full.computeLineMetrics().length;
    var lo = full.minIntrinsicWidth.clamp(0.0, maxWidth);
    if (lines <= 1 || full.didExceedMaxLines || lo >= maxWidth) return maxWidth;
    var hi = maxWidth;
    for (var i = 0; i < 12; i++) {
      final mid = (lo + hi) / 2;
      final probe = paintAt(mid);
      if (!probe.didExceedMaxLines && probe.computeLineMetrics().length <= lines) {
        hi = mid;
      } else {
        lo = mid;
      }
    }
    return (hi + 0.5).clamp(0.0, maxWidth);
  }

  BoxConstraints _childConstraints(BoxConstraints constraints) {
    final w = _balancedWidth(constraints.maxWidth);
    return BoxConstraints(
      maxWidth: w,
      minHeight: constraints.minHeight,
      maxHeight: constraints.maxHeight,
    );
  }

  @override
  double computeMinIntrinsicHeight(double width) => super.computeMinIntrinsicHeight(_balancedWidth(width));

  @override
  double computeMaxIntrinsicHeight(double width) => super.computeMaxIntrinsicHeight(_balancedWidth(width));

  bool get _fromStart => _textAlign == TextAlign.left || _textAlign == TextAlign.start;

  /// Like any wrapped text, one that begins at the start keeps the whole width although its lines are shorter.
  Size _sizeFor(Size text, BoxConstraints inner, BoxConstraints constraints) => constraints.constrain(
      _fromStart && inner.maxWidth < constraints.maxWidth ? Size(constraints.maxWidth, text.height) : text);

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final inner = _childConstraints(constraints);
    return _sizeFor(child!.getDryLayout(inner), inner, constraints);
  }

  @override
  void performLayout() {
    final inner = _childConstraints(constraints);
    child!.layout(inner, parentUsesSize: true);
    size = _sizeFor(child!.size, inner, constraints);
    final dx = _fromStart ? 0.0 : (size.width - child!.size.width) / 2;
    (child!.parentData as BoxParentData).offset = Offset(dx, 0);
  }
}
