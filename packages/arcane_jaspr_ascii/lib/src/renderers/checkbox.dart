import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';

import 'package:arcane_jaspr/core/props/checkbox_props.dart';
import 'package:arcane_jaspr/core/rendering/base/checkbox_render_base.dart';

class AsciiCheckbox extends CheckboxRenderBase {
  const AsciiCheckbox(super.props, {super.key});

  @override
  String wrapperClasses(CheckboxProps props) =>
      'ascii-checkbox-wrapper ${props.disabled ? 'disabled' : ''}';

  @override
  Map<String, String> extraWrapperAttrs(CheckboxProps props) =>
      <String, String>{
        'data-variant': props.color.name,
        'data-size': props.size.name,
      };

  @override
  Map<String, String> wrapperStyles(CheckboxProps props) => <String, String>{
    'display': 'flex',
    'align-items': props.description == null ? 'center' : 'flex-start',
    'gap': '0.5rem',
    'min-height': '24px',
  };

  @override
  Map<String, String> labelTextStyles(CheckboxProps props) =>
      const <String, String>{'display': 'block'};

  @override
  Map<String, String> descriptionTextStyles(CheckboxProps props) =>
      const <String, String>{
        'display': 'block',
        'margin-top': '0.2rem',
        'color': 'var(--muted-foreground)',
        'font-size': '0.875em',
        'line-height': '1.4',
      };

  @override
  Component buildBox(CheckboxProps props, Map<String, String> itemAttrs) =>
      dom.div(
        classes: 'ascii-checkbox-box',
        attributes: itemAttrs,
        styles: dom.Styles(
          raw: <String, String>{
            'display': 'flex',
            'align-items': 'center',
            'justify-content': 'center',
            'flex-shrink': '0',

            if (props.description != null) 'margin-top': '2px',
            ...?props.decoration?.universalStyles(),
            ...?props.styles?.toMap(),
          },
        ),
        const <Component>[],
      );
}
