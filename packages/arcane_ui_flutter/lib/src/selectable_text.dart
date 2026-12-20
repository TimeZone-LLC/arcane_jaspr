import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';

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
