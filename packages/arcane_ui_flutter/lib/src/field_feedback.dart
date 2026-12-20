import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:flutter/gestures.dart' show computeHitSlop, kPrimaryButton;
import 'package:flutter/material.dart';

/// Observe the existing control instead of competing for taps, drags or focus.
/// This also works with the internal focus nodes of ListTile and DropdownButton.
class FieldFeedback extends StatefulWidget {
  const FieldFeedback({
    required this.theme,
    required this.child,
    required this.enabled,
    this.focused,
    this.tracksDrag = false,
    this.focusOnly = false,
    super.key,
  });

  final a.ArcaneTheme theme;
  final Widget child;
  final bool enabled;
  final bool? focused;
  final bool tracksDrag;
  final bool focusOnly;

  @override
  State<FieldFeedback> createState() => _FieldFeedbackState();
}

class _FieldFeedbackState extends State<FieldFeedback> {
  bool hover = false, focus = false;
  PointerDownEvent? down;

  @override
  void didUpdateWidget(FieldFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) down = null;
  }

  void start(PointerDownEvent event) {
    if (event.buttons == kPrimaryButton && down == null) {
      setState(() => down = event);
    }
  }

  void move(PointerMoveEvent event) {
    final start = down;
    if (start == null || start.pointer != event.pointer) return;
    // A scrollable can win the gesture without sending a pointer cancel.
    // Match Flutter's tap threshold without competing for the gesture.
    final slop = computeHitSlop(
      start.kind,
      MediaQuery.gestureSettingsOf(context),
    );
    if ((event.position - start.position).distance > slop) stop(event);
  }

  void stop(PointerEvent event) {
    if (down?.pointer == event.pointer) setState(() => down = null);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    final states = <WidgetState>{
      if (!enabled) WidgetState.disabled,
      if (!widget.focusOnly && hover) WidgetState.hovered,
      if (!widget.focusOnly && down != null) WidgetState.pressed,
      if (widget.focused ?? focus) WidgetState.focused,
    };
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: (value) => setState(() => focus = value),
      child: MouseRegion(
        onEnter: widget.focusOnly ? null : (_) => setState(() => hover = true),
        onExit: (_) => setState(() {
          hover = false;
          down = null;
        }),
        child: Listener(
          onPointerDown: enabled && !widget.focusOnly ? start : null,
          onPointerMove: widget.tracksDrag ? null : move,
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
