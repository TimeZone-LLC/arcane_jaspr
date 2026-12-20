import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Text can take focus for copying without adding a tab stop before each
/// control. Embedded links and buttons keep their own traversal behavior.
class NativeSelectableText extends StatefulWidget {
  final Widget child;
  const NativeSelectableText(this.child, {super.key});

  @override
  State<NativeSelectableText> createState() => _NativeSelectableTextState();
}

class _NativeSelectableTextState extends State<NativeSelectableText> {
  final _selection = FocusNode(skipTraversal: true);

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SelectionArea(focusNode: _selection, child: widget.child);
}

/// Flutter rounds each line's advance separately. Round the cumulative
/// advance instead, so a fractional pixel does not accumulate over a long
/// source listing. Leave wrapping prose and mixed line metrics to Flutter.
List<TextSpan>? codeLines(
  BuildContext context,
  a.TextStyle? metrics,
  List<a.Widget> tokens,
  TextStyle Function(a.Text) styleOf,
) {
  bool isCode(a.Widget? item) =>
      item is a.Text &&
      (item.role == a.TextRole.code || item.whiteSpace == a.WhiteSpace.pre);
  final size = metrics?.fontSize;
  final height = metrics?.height;
  if (size == null ||
      height == null ||
      height <= 1 ||
      !isCode(tokens.firstOrNull)) {
    return null;
  }
  final direction = Scrollable.maybeOf(context)?.axisDirection;
  if (direction != AxisDirection.left && direction != AxisDirection.right) {
    return null;
  }
  final scaled = MediaQuery.textScalerOf(context).scale(size);
  final advance = scaled * height;
  if (!advance.isFinite || advance < 1 || advance == advance.round()) {
    return null;
  }
  final result = <TextSpan>[];
  var line = 0;
  for (final token in tokens) {
    if (token is! a.Text ||
        !isCode(token) ||
        token is a.TextSpan && token.decorated ||
        token.style?.fontSize != size ||
        token.style?.height != height) {
      return null;
    }
    final style = styleOf(token);
    final text = token.displayed;
    var start = 0;
    while (start < text.length) {
      final newline = text.indexOf('\n', start);
      final end = newline < 0 ? text.length : newline + 1;
      final pixels = ((line + 1) * advance).round() - (line * advance).round();
      result.add(
        TextSpan(
          text: text.substring(start, end),
          style: style.copyWith(height: pixels / scaled),
        ),
      );
      if (newline >= 0) line++;
      start = end;
    }
  }
  return line == 0 ? null : result;
}

/// Match the CSS block height without splitting a selectable paragraph or
/// scaling glyphs. Flutter rounds the line advance before it wraps the text.
Widget fractionalBlock(BuildContext context, a.TextStyle? style, Widget child) {
  final size = style?.fontSize;
  final height = style?.height;
  if (size == null || height == null || height < 1) return child;
  final advance = MediaQuery.textScalerOf(context).scale(size) * height;
  if (!advance.isFinite || advance < 1 || advance == advance.round()) {
    return child;
  }
  return _LineBox(advance, child: child);
}

class _LineBox extends SingleChildRenderObjectWidget {
  final double advance;
  const _LineBox(this.advance, {required super.child});

  @override
  _RenderLineBox createRenderObject(BuildContext context) =>
      _RenderLineBox(advance);

  @override
  void updateRenderObject(BuildContext context, _RenderLineBox renderObject) {
    renderObject.advance = advance;
  }
}

class _RenderLineBox extends RenderShiftedBox {
  double _advance;
  _RenderLineBox(this._advance) : super(null);

  set advance(double value) {
    if (_advance == value) return;
    _advance = value;
    markNeedsLayout();
  }

  double _height(double height) {
    final rounded = _advance.round();
    // A taller inline widget or a clipped final line breaks the uniform grid.
    if (height % rounded != 0) return height;
    // Keep the adjustment inside the surrounding leading for long paragraphs.
    final delta = height / rounded * (_advance - rounded);
    return height + delta.clamp(-_advance * .12, _advance * .12);
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _height(super.computeMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _height(super.computeMaxIntrinsicHeight(width));

  Size _size(BoxConstraints constraints, Size natural) =>
      constraints.constrain(Size(natural.width, _height(natural.height)));

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _size(constraints, child!.getDryLayout(constraints));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final natural = child!.getDryLayout(constraints);
    final value = child!.getDryBaseline(constraints, baseline);
    return value == null
        ? null
        : value + (_size(constraints, natural).height - natural.height) / 2;
  }

  @override
  void performLayout() {
    final text = child!..layout(constraints, parentUsesSize: true);
    size = _size(constraints, text.size);
    (text.parentData! as BoxParentData).offset = Offset(
      0,
      (size.height - text.size.height) / 2,
    );
  }
}
