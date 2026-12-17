import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/indicators.dart';
import 'package:arcane_ui/src/otp.dart';
import 'package:arcane_ui/src/selection.dart';

enum FieldLegendVariant { legend, label }

/// Place a legend first so the group has a name on both platforms.
class ArcaneFieldSet extends Widget {
  final List<Widget> children;
  final bool disabled;
  const ArcaneFieldSet({
    required this.children,
    this.disabled = false,
    super.key,
  });

  ArcaneFieldLegend? get legend =>
      children.whereType<ArcaneFieldLegend>().firstOrNull;
  Widget get content {
    final caption = legend;
    return ArcaneFieldGroup(
      children: [
        for (final child in children)
          if (!identical(child, caption)) child,
      ],
    );
  }
}

class ArcaneFieldLegend extends Widget {
  final String text;
  final FieldLegendVariant variant;
  const ArcaneFieldLegend(
    this.text, {
    this.variant = FieldLegendVariant.legend,
    super.key,
  });
}

class ArcaneFieldSeparator extends StatelessWidget {
  final String? text;
  const ArcaneFieldSeparator({this.text, super.key});
  @override
  Widget build(BuildContext context) {
    final line = Container(height: 1, color: Color(context.theme.colors.muted));
    if (text == null || text!.trim().isEmpty) return line;
    return Row(
      spacing: 8,
      children: [
        Expanded(child: line),
        Flexible(flex: 3, child: Text(text!)),
        Expanded(child: line),
      ],
    );
  }
}

enum FieldOrientation { vertical, horizontal, responsive }

class ArcaneFieldGroup extends StatelessWidget {
  final List<Widget> children;
  const ArcaneFieldGroup({required this.children, super.key});
  @override
  Widget build(BuildContext context) => Collection(children: children);
}

class ArcaneFieldContent extends StatelessWidget {
  final List<Widget> children;
  const ArcaneFieldContent({required this.children, super.key});
  @override
  Widget build(BuildContext context) => Collection(
    gap: 6,
    children: [
      for (final child in children)
        if (child is! ArcaneFieldError || child.hasContent) child,
    ],
  );
}

class ArcaneFieldLabel extends Widget {
  final String? text, forId;
  final Widget? child;
  final bool required;
  final List<Widget> trailing;
  const ArcaneFieldLabel(
    String this.text, {
    this.forId,
    this.required = false,
    this.trailing = const [],
    super.key,
  }) : child = null;
  const ArcaneFieldLabel.child(
    Widget this.child, {
    this.forId,
    this.required = false,
    this.trailing = const [],
    super.key,
  }) : text = null;
}

class ArcaneFieldDescription extends Widget {
  final String? text, id;
  final Widget? child;
  const ArcaneFieldDescription(String this.text, {this.id, super.key})
    : child = null;
  const ArcaneFieldDescription.child(Widget this.child, {this.id, super.key})
    : text = null;
}

class ArcaneFieldError extends Widget {
  final String? message, id;
  final List<String> errors;
  final Widget? child;
  const ArcaneFieldError(this.message, {this.id, super.key})
    : errors = const [],
      child = null;
  const ArcaneFieldError.list(this.errors, {this.id, super.key})
    : message = null,
      child = null;
  const ArcaneFieldError.child(Widget this.child, {this.id, super.key})
    : message = null,
      errors = const [];

  List<String> get messages => <String>{
    for (final value in [?message, ...errors])
      if (value.trim().isNotEmpty) value,
  }.toList(growable: false);
  bool get hasContent => child != null || messages.isNotEmpty;
}

/// One labelled control per field. Both adapters keep the same control mounted
/// as a responsive label moves between the top and the side.
class ArcaneFormField extends Widget {
  final List<Widget> children;
  final FieldOrientation orientation;
  final String? controlId;
  final bool invalid, disabled;
  final double? labelWidth;
  const ArcaneFormField({
    required this.children,
    this.orientation = FieldOrientation.vertical,
    this.controlId,
    this.invalid = false,
    this.disabled = false,
    this.labelWidth,
    super.key,
  }) : assert(labelWidth == null || labelWidth > 0);

  ArcaneFieldScope scope(String fallbackId) {
    // Only the field's own control can claim its ID and accessible name.
    // A group may contain many buttons or inputs with their own IDs.
    ({Widget widget, String? id})? findControl(List<Widget> items) {
      for (final item in items) {
        if (item is ArcaneFieldContent) {
          final nested = findControl(item.children);
          if (nested != null) return nested;
          continue;
        }
        switch (item) {
          case ArcaneOtpInput():
            return (widget: item, id: null);
          case ArcaneToggleSwitch(inputId: final id) ||
              ArcaneCheckbox(:final id) ||
              Checkbox(:final id) ||
              TextInput(:final id) ||
              ArcaneSelect(:final id) ||
              ArcaneRadioGroup(:final id) ||
              ArcaneCycleButton(:final id) ||
              ArcaneToggleButton(:final id) ||
              ArcaneToggleGroup(:final id) ||
              ArcaneCalendar(:final id) ||
              ArcaneSlider(:final id) ||
              Button(:final id):
            return (widget: item, id: id);
          default:
            continue;
        }
      }
      return null;
    }

    final control = findControl(children);
    final identifier = control?.id ?? controlId;
    final id = identifier ?? fallbackId;
    final ids = Map<Widget, String>.identity();
    final hints = <String>[];
    var descriptions = 0, errors = 0;
    void collect(List<Widget> items) {
      for (final item in items) {
        if (item is ArcaneFieldContent) {
          collect(item.children);
        } else if (item is ArcaneFieldDescription) {
          descriptions++;
          ids[item] =
              item.id ??
              (descriptions == 1
                  ? '$id-description'
                  : '$id-description-$descriptions');
          if (item.text != null) hints.add(item.text!);
        } else if (item is ArcaneFieldError && item.hasContent) {
          errors++;
          ids[item] =
              item.id ?? (errors == 1 ? '$id-error' : '$id-error-$errors');
          hints.addAll(item.messages);
        }
      }
    }

    collect(children);
    final label = children.whereType<ArcaneFieldLabel>().firstOrNull;
    final content = ArcaneFieldContent(
      children: [
        for (final item in children)
          if (!identical(item, label)) item,
      ],
    );
    return ArcaneFieldScope._(
      control: control?.widget,
      identifier: identifier,
      controlId: id,
      invalid: invalid || errors > 0,
      disabled: disabled,
      label: label,
      hint: hints.isEmpty ? null : hints.join('\n'),
      ids: ids,
      child: FieldLayout(orientation, labelWidth, label, content),
    );
  }
}

class ArcaneFieldScope extends InheritedWidget {
  final String controlId;
  final Widget? control;

  /// Only caller-supplied IDs are stable across native rebuilds.
  final String? identifier;

  bool get grouped =>
      control is ArcaneRadioGroup ||
      control is ArcaneToggleGroup ||
      control is ArcaneCalendar ||
      control is ArcaneSlider && (control as ArcaneSlider).isRange;

  String? get groupLabelId => grouped && label != null && label!.forId == null
      ? '$controlId-label'
      : null;

  /// Associate just the generated primitive with its field. A trailing
  /// action or a button inside a group must keep its own identity.
  static Widget bind(BuildContext context, Widget owner, Widget child) {
    final scope = maybeOf(context);
    if (scope == null || !identical(scope.control, owner)) return child;
    return _FieldPrimitive(scope, child);
  }

  static ArcaneFieldScope? forControl(BuildContext context, Widget widget) {
    final scope = maybeOf(context);
    if (scope == null) return null;
    if (identical(scope.control, widget)) return scope;
    if (widget is SliderTrack && identical(scope.control, widget.slider)) {
      return scope;
    }
    final target = context
        .dependOnInheritedWidgetOfExactType<_FieldPrimitive>();
    return identical(target?.scope, scope) && identical(target?.child, widget)
        ? scope
        : null;
  }

  final bool invalid, disabled;
  final ArcaneFieldLabel? label;
  final String? hint;
  final Map<Widget, String> _ids;
  const ArcaneFieldScope._({
    required this.control,
    required this.identifier,
    required this.controlId,
    required this.invalid,
    required this.disabled,
    required this.label,
    required this.hint,
    required this._ids,
    required super.child,
  });
  static ArcaneFieldScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ArcaneFieldScope>();
  String? idOf(Widget message) => _ids[message];
  List<String> get describedByIds => _ids.values.toList(growable: false);
  String? get describedBy => _ids.isEmpty ? null : _ids.values.join(' ');
  @override
  bool updateShouldNotify(ArcaneFieldScope oldWidget) => oldWidget != this;
}

class _FieldPrimitive extends InheritedWidget {
  final ArcaneFieldScope scope;
  const _FieldPrimitive(this.scope, Widget child) : super(child: child);

  @override
  bool updateShouldNotify(_FieldPrimitive oldWidget) =>
      scope != oldWidget.scope || child != oldWidget.child;
}

class FieldLayout extends Widget {
  final FieldOrientation orientation;
  final double? labelWidth;
  final ArcaneFieldLabel? label;
  final ArcaneFieldContent content;
  const FieldLayout(
    this.orientation,
    this.labelWidth,
    this.label,
    this.content,
  );
}
