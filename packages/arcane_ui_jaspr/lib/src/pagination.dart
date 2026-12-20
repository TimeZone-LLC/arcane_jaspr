part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

Map<String, String> _pageButton(a.PageButton button) {
  final face = button.face!;
  final current = button.current;
  final (up, down) = _classicBevel(face.dark);
  final edge = _color(face.edge(current));
  final shadow = face.classic
      ? (current ? down : up)
      : face.brutal
      ? '${_px(face.shadow)} ${_px(face.shadow)} $edge'
      : current && face.style == a.ButtonStyleId.shadcn
      ? '0 1px 2px rgb(0 0 0 / 5%)'
      : 'none';
  final icon = face.glyph(button.label!);
  return {
    'display': 'inline-flex',
    'align-items': 'center',
    'justify-content': 'center',
    'box-sizing': 'border-box',
    'height': _px(face.height),
    'min-height': face.minimal ? 'var(--minimalism-touch-height, 0px)' : '0',
    'min-width': _px(face.width(button.label!)),
    'white-space': 'nowrap',
    'padding': icon != null && face.width(button.label!) == 36 ? '0' : '0 12px',
    'font-family': face.minimal
        ? _family('Hack')
        : face.classic || face.neon
        ? 'Arial, sans-serif'
        : 'inherit',
    'font-size': '14px',
    'font-weight': '${face.weight}',
    'font-variant-numeric': 'tabular-nums',
    'letter-spacing': 'normal',
    'text-transform': 'none',
    'line-height': face.modern
        ? '20px'
        : face.ascii
        ? '1.6'
        : 'normal',
    // Use browser chrome for all numbered pages, including the current one.
    if (face.neon && (button.enabled || current)) ...{
      if (current) ...{'cursor': 'default', 'pointer-events': 'none'},
      'appearance': 'auto',
      'color-scheme': face.dark ? 'dark' : 'light',
      'border-radius': 'revert',
      'border': 'revert',
      'background': 'revert',
      'color': 'revert',
    } else ...{
      'border-radius': _px(face.radius),
      'border': '${_px(face.borderWidth(current))} solid $edge',
      'background': _color(face.fill(current)),
      'color': _color(face.ink(current)),
      '--page-hover-ink': _color(face.ink(current, hover: true)),
      '--page-hover-fill': _color(face.fill(current, hover: true)),
    },
    '--control-rest': shadow,
    '--control-hover': shadow,
    '--control-pressed': face.classic ? down : shadow,
    '--control-pressed-filter': 'none',
    '--control-pressed-opacity': '1',
    '--control-lift': 'none',
    '--control-push': 'none',
  };
}

const _paginationCss = '''
.arcane-ui button[data-page-style][aria-current=page]:disabled{opacity:1;filter:none;cursor:default}
.arcane-ui button[data-page-style]:not([data-page-style=neon]):enabled:is(:hover,:active,[data-arcane-held]){
  color:var(--page-hover-ink)!important;background:var(--page-hover-fill)!important
}
.arcane-ui button[data-page-style=neon]:enabled:is(:active,[data-arcane-held]){filter:brightness(.9)}
''';
