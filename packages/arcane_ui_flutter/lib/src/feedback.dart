import 'dart:ui' show SemanticsValidationResult;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';

typedef Renderer = Widget Function(a.Widget);

Widget statusBadge(
  a.ArcaneStatusBadge badge,
  a.ArcaneTheme theme,
  Renderer render,
) {
  final colors = badge.resolve(theme.colors);
  final size = badge.fontSize;
  return Align(
    widthFactor: 1,
    heightFactor: 1,
    alignment: AlignmentDirectional.centerStart,
    // Keep the full border outside the label padding, as on the web.
    child: Container(
      decoration: BoxDecoration(
        color: Color(colors.background),
        borderRadius: BorderRadius.circular(theme.radius.clamp(0, 6)),
        border: Border.all(color: Color(colors.border)),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: size * .6,
        vertical: size * .25,
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontSize: size,
          color: Color(colors.label),
          fontWeight: FontWeight.w600,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: size * .45,
          children: [
            if (badge.icon != null)
              render(badge.icon!)
            else if (badge.hasDot)
              SizedBox.square(
                dimension: size / 2,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(colors.mark),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            Flexible(child: Text(badge.label)),
          ],
        ),
      ),
    ),
  );
}

Widget inlineAlert(a.AlertBody body, a.ArcaneTheme theme, Renderer render) {
  final alert = body.alert, colors = alert.resolve(theme.colors);
  final mark = alert.mark, actions = body.actions;
  return Container(
    decoration: BoxDecoration(
      color: Color(colors.background),
      border: Border.all(color: Color(colors.border)),
      borderRadius: BorderRadius.circular(theme.radius),
    ),
    padding: const EdgeInsets.all(12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Semantics(
          liveRegion: true,
          container: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              if (mark != null)
                DefaultTextStyle.merge(
                  style: TextStyle(color: Color(colors.mark)),
                  child: render(mark),
                ),
              Expanded(
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: Color(colors.label)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (alert.title != null)
                        Text(
                          alert.title!,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      if (alert.message != null) Text(alert.message!),
                      if (alert.child != null) render(alert.child!),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (actions.isNotEmpty)
          render(a.Wrap(spacing: 8, runSpacing: 8, children: actions)),
      ],
    ),
  );
}

class FieldSetState extends InheritedWidget {
  final bool disabled;
  const FieldSetState({
    required this.disabled,
    required super.child,
    super.key,
  });
  static bool disabledOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FieldSetState>()?.disabled ??
      false;
  @override
  bool updateShouldNotify(FieldSetState oldWidget) =>
      disabled != oldWidget.disabled;
}

Widget fieldSet(
  BuildContext context,
  a.ArcaneFieldSet fields,
  Renderer render,
) {
  final disabled = fields.disabled || FieldSetState.disabledOf(context);
  final legend = fields.legend;
  return FieldSetState(
    disabled: disabled,
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      label: legend?.text,
      enabled: disabled ? false : null,
      child: ExcludeFocus(
        excluding: disabled,
        child: IgnorePointer(
          ignoring: disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (legend != null) ExcludeSemantics(child: render(legend)),
              render(fields.content),
            ],
          ),
        ),
      ),
    ),
  );
}

class NativeField extends StatefulWidget {
  final a.ArcaneFormField field;
  final Renderer render;
  const NativeField(this.field, this.render, {super.key});
  @override
  State<NativeField> createState() => _FieldState();
}

class _FieldState extends State<NativeField> {
  final control = FocusNode();
  @override
  void dispose() {
    control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FieldTarget(
    node: control,
    child: FieldSetState(
      disabled: widget.field.disabled || FieldSetState.disabledOf(context),
      child: widget.render(widget.field.scope('native-field')),
    ),
  );
}

class FieldTarget extends InheritedWidget {
  final FocusNode node;
  const FieldTarget({required this.node, required super.child, super.key});
  static FocusNode? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FieldTarget>()?.node;
  @override
  bool updateShouldNotify(FieldTarget oldWidget) => node != oldWidget.node;
}

Widget fieldLayout(a.FieldLayout layout, Renderer render, a.ArcaneTheme theme) {
  final styled = theme.fieldFace(a.ButtonSize.md) != null;
  final labelGap = styled ? 12.0 : theme.controls?.labelGap ?? 8.0;
  if (layout.label == null) return render(layout.content);
  return LayoutBuilder(
    builder: (context, bounds) {
      final horizontal =
          bounds.hasBoundedWidth &&
          switch (layout.orientation) {
            a.FieldOrientation.vertical => false,
            a.FieldOrientation.horizontal => true,
            a.FieldOrientation.responsive =>
              bounds.maxWidth >= MediaQuery.textScalerOf(context).scale(448),
          };
      final autoLabel = horizontal && styled && layout.labelWidth == null;
      // Retain the subtree across the breakpoint so selection and IME survive.
      return Flex(
        direction: horizontal ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: autoLabel
                ? BoxConstraints(maxWidth: bounds.maxWidth * .55)
                : BoxConstraints.tightFor(
                    width: horizontal
                        ? (layout.labelWidth ?? bounds.maxWidth * .32).clamp(
                            0,
                            bounds.maxWidth * .48,
                          )
                        : null,
                  ),
            child: render(layout.label!),
          ),
          SizedBox(
            width: horizontal ? labelGap : 0,
            height: horizontal ? 0 : labelGap,
          ),
          // Match flex:auto on the label and flex:1 on the field content.
          Flexible(
            flex: autoLabel ? 1 : 0,
            fit: autoLabel ? FlexFit.tight : FlexFit.loose,
            child: const SizedBox.shrink(),
          ),
          Flexible(
            flex: horizontal ? 1 : 0,
            fit: horizontal ? FlexFit.tight : FlexFit.loose,
            child: render(layout.content),
          ),
        ],
      );
    },
  );
}

Widget fieldLabel(
  BuildContext context,
  a.ArcaneFieldLabel label,
  a.ArcaneFieldScope? scope,
  Renderer render,
  a.FieldFace? face,
) {
  final node = FieldTarget.of(context);
  return Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      GestureDetector(
        excludeFromSemantics: true,
        onTap: node == null || scope?.disabled == true
            ? null
            : () => node.requestFocus(),
        child: Wrap(
          spacing: 4,
          children: [
            if (label.text != null)
              ExcludeSemantics(
                excluding: scope != null,
                child: Text(
                  face?.comic == true ? label.text!.toUpperCase() : label.text!,
                  style: face == null
                      ? const TextStyle(fontWeight: FontWeight.w600)
                      : TextStyle(
                          fontFamily: face.comic ? face.font : face.labelFont,
                          fontWeight: FontWeight
                              .values[face.formLabelWeight ~/ 100 - 1],
                          fontSize: face.formLabelSize,
                          height: face.formLabelHeight,
                          letterSpacing: face.comic ? .66 : 0,
                        ),
                ),
              )
            else
              render(label.child!),
            if (label.required) const ExcludeSemantics(child: Text('*')),
          ],
        ),
      ),
      ...label.trailing.map(render),
    ],
  );
}

Widget fieldSemantics(
  a.ArcaneFieldScope? scope,
  Widget child, {
  required bool required,
  required String? error,
  required bool hasLabel,
  bool invalid = false,
  required String? identifier,
}) {
  return Semantics(
    identifier: identifier ?? scope?.identifier,
    // Keep nearby text out of the field's label and touch target.
    container: true,
    label: hasLabel ? null : scope?.label?.text,
    hint: scope?.hint,
    isRequired: required || scope?.label?.required == true ? true : null,
    validationResult: invalid || scope?.invalid == true || error != null
        ? SemanticsValidationResult.invalid
        : SemanticsValidationResult.none,
    child: child,
  );
}
