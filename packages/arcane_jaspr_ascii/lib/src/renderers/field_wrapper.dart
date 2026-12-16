import 'package:jaspr/jaspr.dart';
import 'package:jaspr/dom.dart' as dom;

import 'package:arcane_jaspr/core/props/field_wrapper_props.dart';
import 'package:arcane_jaspr/core/rendering/base/field_wrapper_render_base.dart';

class AsciiFieldWrapper extends FieldWrapperRenderBase {
  const AsciiFieldWrapper(super.props, {super.key});

  @override
  String get cssClass => 'ascii-field-wrapper';

  @override
  Map<String, String> get wrapperStyles => const <String, String>{};

  @override
  Component? buildLabelRow(FieldWrapperProps props, bool hasError) {
    if (props.labelText == null) {
      return null;
    }
    return dom.label(
      attributes: <String, String>{
        if (props.fieldId != null) 'for': props.fieldId!,
      },
      <Component>[Component.text(props.labelText!)],
    );
  }

  @override
  Component? buildDescription(FieldWrapperProps props) {
    if (props.description == null) {
      return null;
    }
    return dom.p(<Component>[Component.text(props.description!)]);
  }

  @override
  Component buildFieldContent(FieldWrapperProps props) => props.field;

  @override
  Component? buildError(FieldWrapperProps props, bool hasError) {
    if (!(hasError && props.showValidation)) {
      return null;
    }
    return dom.p(<Component>[Component.text(props.error!)]);
  }
}

class AsciiFormSection extends FormSectionRenderBase {
  const AsciiFormSection(super.props, {super.key});

  @override
  String get headerClass => 'ascii-form-section-header';

  @override
  Component build(BuildContext context) => buildRoot(<Component>[
    if (props.title != null) buildTitle(props),
    if (props.description != null)
      dom.div(
        classes: headerClass,
        styles: const dom.Styles(
          raw: <String, String>{'margin-bottom': '0.5rem'},
        ),
        <Component>[buildDescription(props)],
      ),
    ...props.children,
  ]);

  @override
  Component buildRoot(List<Component> children) =>
      dom.fieldset(classes: 'ascii-form-section', children);

  @override
  Component buildTitle(FormSectionProps props) =>
      dom.legend(<Component>[Component.text(props.title!)]);

  @override
  Component buildDescription(FormSectionProps props) =>
      dom.p(<Component>[Component.text(props.description!)]);
}

class AsciiInputGroup extends InputGroupRenderBase {
  const AsciiInputGroup(super.props, {super.key});

  @override
  String get groupClass => 'ascii-input-group';

  @override
  String get itemClass => 'ascii-input-group-item';
}
