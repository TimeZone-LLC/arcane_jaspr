part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

Map<String, String> _calendarButton(CalendarButton button) {
  final face = button.face;
  final high = face.dark ? '#8e8e8e' : '#fff';
  final low = face.dark ? '#1c1c1c' : '#808080';
  final mid = face.dark ? '#646464' : '#dfdfdf';
  final up =
      'inset -1px -1px #000,inset 1px 1px $high,inset -2px -2px $low,inset 2px 2px $mid';
  final down =
      'inset -1px -1px $high,inset 1px 1px #000,inset -2px -2px $mid,inset 2px 2px $low';
  return {
    'display': 'inline-flex',
    'box-sizing': 'border-box',
    'align-items': 'center',
    'justify-content': 'center',
    'width': _px(button.width),
    'height': _px(button.height),
    'min-width': '0',
    'min-height': '0',
    'padding': '0',
    'font-family': face.minimal ? _family('Hack') : 'inherit',
    'font-size': _px(button.sizePx),
    'font-weight': button.bold ? '700' : '400',
    'line-height': '1',
    'letter-spacing': face.comic && button.todayAction ? '.585px' : 'normal',
    'text-transform': 'none',
    'border-radius': _px(face.corner),
    'border': '${_px(button.lineWidth)} solid ${_color(button.lineColor)}',
    'background': _color(button.fill),
    'color': _color(button.ink),
    if (button.opacity < 1) 'opacity': '${button.opacity}',
    '--control-rest': button.raised
        ? up
        : button.shadow > 0
        ? '${button.shadow}px ${button.shadow}px ${_color(face.edge)}'
        : 'none',
    '--control-hover': button.raised ? up : 'inset 0 0 0 1px currentColor',
    '--control-pressed': button.raised ? down : 'inset 0 0 0 2px currentColor',
    '--control-lift': 'none',
    '--control-push': 'none',
  };
}

const _calendarCss = '''
.arcane-ui button[data-calendar]:enabled:hover {
  opacity:1!important;
}
.arcane-ui button[data-calendar=ascii]:enabled:hover {
  color:var(--accent)!important;
}
''';
