import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:flutter/material.dart';

/// Observe the existing control instead of competing for taps, drags or focus.
/// This also works with the internal focus nodes of ListTile and DropdownButton.
class FieldFeedback extends StatefulWidget {
  const FieldFeedback({
    required this.theme,
    required this.child,
    required this.enabled,
    this.focused,
    super.key,
  });

  final a.ArcaneTheme theme;
  final Widget child;
  final bool enabled;
  final bool? focused;

  @override
  State<FieldFeedback> createState() => _FieldFeedbackState();
}

class _FieldFeedbackState extends State<FieldFeedback> {
  bool hover = false, focus = false;
  int? pointer;

  void stop(PointerEvent event) {
    if (pointer == event.pointer) setState(() => pointer = null);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    final states = <WidgetState>{
      if (!enabled) WidgetState.disabled,
      if (hover) WidgetState.hovered,
      if (pointer != null) WidgetState.pressed,
      if (widget.focused ?? focus) WidgetState.focused,
    };
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: (value) => setState(() => focus = value),
      child: MouseRegion(
        onEnter: (_) => setState(() => hover = true),
        onExit: (_) => setState(() {
          hover = false;
          pointer = null;
        }),
        child: Listener(
          onPointerDown: enabled
              ? (event) => setState(() => pointer = event.pointer)
              : null,
          onPointerUp: stop,
          onPointerCancel: stop,
          child: buttonFeedback(
            widget.theme,
            a.ButtonVariant.ghost,
            field: true,
          )(context, states, widget.child),
        ),
      ),
    );
  }
}

/// DropdownButton owns the popup's InkWell and keyboard traversal. Its selected
/// item in the closed field is rendered separately by selectedItemBuilder.
class NativeSelectOption extends DropdownMenuItem<String> {
  const NativeSelectOption({
    required this.theme,
    required this.selected,
    required super.value,
    required super.enabled,
    required super.child,
    super.key,
  });

  final a.ArcaneTheme theme;
  final bool selected;

  @override
  Widget build(BuildContext context) => FieldFeedback(
    theme: theme,
    enabled: enabled,
    focused: Focus.maybeOf(context)?.hasFocus ?? false,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: selected ? Color(theme.colors.accent) : null,
        borderRadius: BorderRadius.circular(theme.radius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: DefaultTextStyle.merge(
          style: TextStyle(
            color: Color(
              !enabled
                  ? theme.colors.muted
                  : selected
                  ? theme.colors.onAccent
                  : theme.colors.ink,
            ),
          ),
          child: super.build(context),
        ),
      ),
    ),
  );
}
