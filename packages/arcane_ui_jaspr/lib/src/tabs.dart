part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

Map<String, String> _tabStrip(TabFace f, bool fill) => {
  'display': 'flex',
  'flex-wrap': 'wrap',
  'align-items': f.modern ? 'center' : 'end',
  'width': fill ? '100%' : 'fit-content',
  'max-width': '100%',
  'gap': _px(f.gap),
  'padding': _px(f.inset),
  'background': _color(f.frameFill),
  'border-radius': _px(f.frameRadius),
  if (f.frame > 0)
    'border': '${_px(f.frame)} solid ${_color(f.palette.border)}',
  if (f.modern) 'min-height': '36px',
};

Map<String, String> _tabStyle(TabFace f, bool selected) {
  final (up, _) = _classicBevel(f.dark);
  return {
    'display': 'inline-flex',
    'align-items': 'center',
    'justify-content': 'center',
    'font-family': _family(f.font),
    'font-weight': '${f.weight}',
    'font-size': '${f.fontSize / 16}rem',
    'line-height': '${f.lineHeight / f.fontSize}',
    'color': _color(f.ink(selected)),
    'background': _color(f.fill(selected)),
    'border': '${_px(f.edge)} solid ${_color(f.border(selected))}',
    'border-radius': _px(f.radius),
    'padding': '0 ${_px(f.horizontal(selected))}',
    'gap': f.modern ? '6px' : '8px',
    'min-height': _px(f.height(selected)),
    'min-width': '0',
    'max-width': '100%',
    if (f.classic) 'box-shadow': up,
    if (f.modern && !f.minimal && selected) 'box-shadow': '0 1px 2px #0000000d',
    if (f.comic) ...{
      'letter-spacing': '.045em',
      'text-transform': 'uppercase',
      if (selected) ...{
        'transform': 'rotate(-.7deg)',
        'background-image': 'radial-gradient(circle at 1px 1px,color-mix(in srgb,currentColor 12%,transparent) .6px,transparent .8px)',
        'background-size': '4px 4px',
      },
    },
    if (selected && (f.brutal || f.comic))
      'box-shadow':
          '${_px(f.shadowOffset)} ${_px(f.shadowOffset)} ${_color(f.shadow)}',
  };
}

Map<String, String> _tabPanel(TabFace f) => {
  'min-width': '0',
  if (f.classic) ...{
    'margin-top': '-2px',
    'padding': '13.6px',
    'background': _color(f.palette.card),
    'box-shadow': _classicBevel(f.dark).$1,
  },
};
