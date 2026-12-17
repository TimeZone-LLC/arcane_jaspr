part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _themedAlert(
  a.AlertBody body,
  AlertFace f,
  h.Component Function(a.Widget) render,
) {
  final alert = body.alert;
  final symbol = f.symbol;
  return _el(
    'div',
    attrs: {'data-alert': alert.variant.name},
    css: {
      'position': 'relative',
      'display': 'grid',
      'gap': '10px',
      'box-sizing': 'border-box',
      'width': '100%',
      'min-width': '0',
      'padding': '${_px(f.y)} ${_px(f.x)}',
      'color': _color(f.bodyInk),
      'background': _color(f.fill),
      'font-family': '"${f.font}", ${f.ascii ? "monospace" : "sans-serif"}',
      'font-size': '${f.bodySize / 16}rem',
      'font-weight': f.brutal ? '500' : '400',
      'line-height': '${f.bodyHeight}',
      'letter-spacing': 'normal',
      if (f.stroke > 0) 'border': '${_px(f.stroke)} solid ${_color(f.border)}',
      'border-radius': _px(f.radius),
      if (f.shadow > 0)
        'box-shadow': '${_px(f.shadow)} ${_px(f.shadow)} ${_color(f.border)}',
      if (f.classic)
        'box-shadow':
            'inset -1px -1px black, inset 1px 1px ${_color(f.high)}, inset -2px -2px ${_color(f.low)}, inset 2px 2px ${_color(f.middle)}',
    },
    children: [
      if (f.ascii)
        _el(
          'span',
          attrs: {'aria-hidden': 'true'},
          css: {
            'position': 'absolute',
            'inset': '7.5px 5px',
            'pointer-events': 'none',
            'border': '1px solid ${_color(f.tone)}',
          },
        ),
      _el(
        'div',
        attrs: {
          'role': alert.urgent ? 'alert' : 'status',
          'aria-atomic': 'true',
        },
        css: {
          'display': 'flex',
          'gap': _px(f.gap),
          'align-items': 'flex-start',
          'min-width': '0',
        },
        children: [
          if (alert.mark != null)
            _el(
              'span',
              attrs: {'aria-hidden': 'true'},
              css: {
                'display': 'grid',
                'place-items': 'center',
                'flex': 'none',
                'box-sizing': 'border-box',
                'margin-top': _px(f.markTop),
                'color': _color(f.markInk),
                'font-size': f.ascii
                    ? '32px'
                    : f.bold
                    ? '14px'
                    : '16px',
                'font-weight': f.bold
                    ? '900'
                    : f.ascii
                    ? '700'
                    : '400',
                'line-height': f.neon ? '1.6' : '1',
                if (!f.neon) ...{
                  'width': _px(f.markSize),
                  'height': _px(f.markSize),
                },
                if (f.bold) ...{
                  'background': _color(f.tone),
                  'border': '${_px(f.stroke / 2)} solid ${_color(f.border)}',
                  if (f.comic) 'border-radius': '50%',
                },
              },
              children: [
                symbol == null ? render(f.glyph) : h.Component.text(symbol),
              ],
            ),
          _el(
            'div',
            css: {'min-width': '0', 'flex': '1', 'overflow-wrap': 'anywhere'},
            children: [
              if (alert.title != null)
                _el(
                  'strong',
                  css: {
                    'display': 'block',
                    'margin-bottom': _px(f.titleGap),
                    'font-size': '${f.titleSize / 16}rem',
                    'font-weight': '${f.titleWeight}',
                    'line-height': '${f.titleHeight}',
                    'color': _color(f.titleInk),
                    'letter-spacing': _px(f.tracking),
                    if (f.brutal)
                      'font-family':
                          '"Space Grotesk", Arial, Helvetica, sans-serif',
                  },
                  children: [h.Component.text(alert.title!)],
                ),
              if (alert.message != null)
                _el('div', children: [h.Component.text(alert.message!)]),
              if (alert.child != null) render(alert.child!),
            ],
          ),
        ],
      ),
      if (body.actions.isNotEmpty)
        render(a.Wrap(spacing: 8, runSpacing: 8, children: body.actions)),
    ],
  );
}
