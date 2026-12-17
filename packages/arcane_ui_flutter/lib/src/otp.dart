import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class NativeOtpSlots extends StatefulWidget {
  final a.OtpSlots slots;
  final a.ArcaneTheme theme;
  final a.ArcaneFieldScope? scope;
  final bool disabled;
  const NativeOtpSlots(
    this.slots,
    this.theme,
    this.scope,
    this.disabled, {
    super.key,
  });

  @override
  State<NativeOtpSlots> createState() => _NativeOtpSlotsState();
}

class _NativeOtpSlotsState extends State<NativeOtpSlots> {
  final controllers = <TextEditingController>[];
  final nodes = <FocusNode>[];
  FocusNode? first;
  bool get disabled =>
      widget.disabled ||
      widget.scope?.disabled == true ||
      widget.slots.config.disabled;

  @override
  void initState() {
    super.initState();
    sync();
  }

  @override
  void didUpdateWidget(NativeOtpSlots oldWidget) {
    super.didUpdateWidget(oldWidget);
    sync();
  }

  void sync() {
    final digits = widget.slots.values;
    while (nodes.length > digits.length) {
      nodes.removeLast().dispose();
      controllers.removeLast().dispose();
    }
    for (final (i, value) in digits.indexed) {
      if (i == nodes.length) {
        nodes.add(FocusNode());
        controllers.add(TextEditingController());
      }
      write(i, value);
    }
  }

  @override
  void dispose() {
    for (final node in nodes) {
      node.dispose();
    }
    for (final controller in controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  FocusNode node(int i) => i == 0 && first != null ? first! : nodes[i];

  void write(int i, String value) {
    final controller = controllers[i];
    if (controller.text == value) return;
    controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  void select(int i) {
    final controller = controllers[i];
    controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: controller.text.length,
    );
  }

  void focus(int index) {
    final i = index.clamp(0, nodes.length - 1);
    node(i).requestFocus();
    select(i);
  }

  KeyEventResult key(int i, KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    if (disabled ||
        event is KeyUpEvent ||
        keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed ||
        !controllers[i].value.composing.isCollapsed) {
      return KeyEventResult.ignored;
    }
    final code = event.logicalKey;
    if (code == LogicalKeyboardKey.arrowLeft ||
        (code == LogicalKeyboardKey.backspace &&
            controllers[i].text.isEmpty &&
            !widget.slots.config.readOnly)) {
      focus(i - 1);
    } else if (code == LogicalKeyboardKey.arrowRight) {
      focus(i + 1);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void change(int i, String raw) {
    if (disabled || !controllers[i].value.composing.isCollapsed) return;
    final result = widget.slots.edit(i, raw);
    if (result == null || !mounted) return;
    write(i, result.value);
    if (result.focus case final next?) focus(next);
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.slots.config;
    first = widget.scope == null ? null : FieldTarget.of(context);
    final size = a.ComponentSize.values.byName(config.size.name).buttonSize;
    final side = math.max(44.0, widget.theme.controlHeight(size));
    final font = widget.theme.controls?.fontSize ?? 16.0;
    final width = math.max(
      side,
      MediaQuery.textScalerOf(context).scale(font) + 20,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        if (config.label case final label?) Text(label),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (var i = 0; i < nodes.length; i++) ...[
              if (i == config.separatorPosition && config.separator != null)
                ExcludeSemantics(child: Text(config.separator!)),
              SizedBox(
                key: ValueKey(i),
                width: width,
                child: Semantics(
                  label: widget.slots.name(i, widget.scope?.label?.text),
                  child: Focus(
                    skipTraversal: true,
                    canRequestFocus: false,
                    onKeyEvent: (_, event) => key(i, event),
                    onFocusChange: (focused) {
                      if (focused && i < controllers.length) select(i);
                    },
                    child: TextField(
                      controller: controllers[i],
                      focusNode: node(i),
                      enabled: !disabled,
                      readOnly: config.readOnly,
                      onTap: () => select(i),
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      autofillHints: i == 0
                          ? const [AutofillHints.oneTimeCode]
                          : null,
                      obscureText: config.obscure,
                      enableSuggestions: false,
                      autocorrect: false,
                      style: TextStyle(fontSize: font),
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (text) => change(i, text),
                      decoration: InputDecoration(
                        constraints: BoxConstraints(minHeight: side),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 2,
                        ),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        if (config.error case final message?)
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }
}
