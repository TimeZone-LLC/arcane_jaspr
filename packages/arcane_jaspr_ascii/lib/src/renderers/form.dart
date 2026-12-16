import 'package:jaspr/jaspr.dart';
import 'package:jaspr/dom.dart' as dom;

import 'package:arcane_jaspr/core/props/field_wrapper_props.dart';

class AsciiForm extends StatelessComponent {
  final FormProps props;

  const AsciiForm(this.props, {super.key});

  @override
  Component build(BuildContext context) {
    return dom.form(
      classes: 'ascii-form',
      styles: dom.Styles(
        raw: {
          'display': 'flex',
          'flex-direction': 'column',
          'gap': '${props.spacing}px',
        },
      ),
      events: props.onSubmit != null
          ? {
              'submit': (event) {
                event.preventDefault();
                props.onSubmit!();
              },
            }
          : null,
      [
        ...props.children,

        if (props.showActions)
          dom.div(
            classes: 'ascii-form-actions',
            styles: const dom.Styles(
              raw: {
                'display': 'flex',
                'gap': '0.75rem',
                'margin-top': '0.5rem',
                'justify-content': 'flex-end',
              },
            ),
            [
              if (props.onCancel != null)
                dom.button(
                  classes: 'ascii-form-cancel-btn ascii-button',
                  attributes: {'type': 'button', 'data-variant': 'outline'},
                  styles: const dom.Styles(
                    raw: {
                      'padding': '0.7rem 1.4rem',
                      'font-size': 'var(--font-size-sm)',
                      'font-weight': 'var(--font-weight-semibold)',
                      'color': 'var(--foreground)',
                      'background': 'var(--background)',
                      'border': 'none',
                    },
                  ),
                  events: {'click': (_) => props.onCancel!()},
                  [Component.text(props.cancelText ?? 'Cancel')],
                ),
              dom.button(
                type: dom.ButtonType.submit,
                classes: 'ascii-form-submit-btn ascii-button',
                attributes: {'data-variant': 'primary'},
                styles: const dom.Styles(
                  raw: {
                    'padding': '0.7rem 1.4rem',
                    'font-size': 'var(--font-size-sm)',
                    'font-weight': 'var(--font-weight-semibold)',
                    'color': 'var(--primary-foreground)',
                    'background': 'var(--primary)',
                    'border': 'none',
                  },
                ),
                [Component.text(props.submitText ?? 'Submit')],
              ),
            ],
          ),
      ],
    );
  }
}
