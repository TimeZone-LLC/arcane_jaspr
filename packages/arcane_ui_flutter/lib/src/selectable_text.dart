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
