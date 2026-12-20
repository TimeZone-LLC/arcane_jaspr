part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

Map<String, String> _calendarButton(CalendarButton button) {
  final face = button.face;
  final (up, down) = _classicBevel(face.dark);
  return {
    'display': 'inline-flex',
    'box-sizing': 'border-box',
    'align-items': 'center',
    'justify-content': 'center',
    'width': _px(button.width),
    'height': face.classic && button.todayAction ? 'auto' : _px(button.height),
    // Touch navigation is square. Days still share the seven grid columns.
    'min-width': face.minimal && !button.day
        ? 'var(--minimalism-touch-height, 0px)'
        : '0',
    'min-height': face.minimal
        ? 'max(${_px(button.minHeight)}, var(--minimalism-touch-height, 0px))'
        : _px(button.minHeight),
    if (button.underline) ...{
      'text-decoration': 'underline',
      'text-underline-offset': '.3em',
    },
    'padding': face.classic && button.todayAction ? '2.4px 0' : '0',
    'font-family': face.minimal ? _family('Hack') : 'inherit',
    'font-size': _px(button.sizePx),
    'font-weight': button.bold ? '700' : '400',
    'line-height': '${button.lineHeight}',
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

// Let the browser distribute fractional pixels across the week. Repeating
// one rounded cell width shifts later dates and shortens each row.
const _calendarCss = '''
.arcane-ui div:has(> button[data-calendar][aria-pressed]:nth-child(7)){
  display:grid!important;width:100%!important;grid-template-columns:repeat(7,minmax(0,1fr))
}
.arcane-ui div:has(> button[data-calendar][aria-pressed]:nth-child(8)){
  grid-template-columns:repeat(8,minmax(0,1fr))
}
.arcane-ui button[data-calendar][aria-pressed]{
  width:100%!important;height:auto!important;aspect-ratio:1;align-self:start
}
.arcane-ui button[data-calendar=win95][aria-pressed=true]:not(:focus-visible){
  outline:1px dotted currentColor;outline-offset:-2px
}
.arcane-ui button[data-calendar=win95][aria-pressed=true]:focus-visible{
  outline-color:currentColor
}
.arcane-ui button[data-calendar]:enabled:hover {
  opacity:1!important;
}
.arcane-ui button[data-calendar=ascii]:enabled:hover {
  color:var(--accent)!important;
}
''';
