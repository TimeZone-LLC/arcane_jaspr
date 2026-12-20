part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

Map<String, String> _tabStrip(TabFace f, bool fill) => {
  'display': 'flex',
  'flex-wrap': 'wrap',
  'align-items': f.modern
      ? 'center'
      : f.comic
      ? 'stretch'
      : 'end',
  if (f.classic) ...{'position': 'relative', 'z-index': '2'},
  'width': fill ? '100%' : 'fit-content',
  'max-width': '100%',
  'gap': _px(f.gap),
  'padding': _px(f.inset),
  'background': _color(f.frameFill),
  'border-radius': _px(f.frameRadius),
  if (f.frame > 0)
    'border': '${_px(f.frame)} solid ${_color(f.palette.border)}',
  // The Minimalism frame adds 3px of padding and a 1px rule on each side.
  if (f.modern)
    'min-height': f.minimal
        ? 'calc(var(--minimalism-touch-height, 28px) + 8px)'
        : '36px',
};

Map<String, String> _tabStyle(TabFace f, bool selected, bool hasPanel) {
  final (up, down) = _classicBevel(f.dark);
  final activeTab = f.dark
      ? 'inset 1px 1px #8e8e8e,inset 2px 2px #646464,inset -1px 0 #000,inset -2px 0 #1c1c1c'
      : 'inset 1px 1px #fff,inset 2px 2px #dfdfdf,inset -1px 0 #000,inset -2px 0 #808080';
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
    'min-height': f.minimal
        ? 'var(--minimalism-touch-height, ${_px(f.height(selected))})'
        : _px(f.height(selected)),
    'min-width': '0',
    'max-width': '100%',
    if (f.classic) ...{
      'position': 'relative',
      'line-height': 'normal',
      'min-height': '0',
      'padding': hasPanel
          ? (selected ? '.42rem .95rem .44rem' : '.28rem .85rem')
          : (selected ? '.32rem .87rem' : '.3rem .85rem'),
      if (!selected && hasPanel) 'margin-bottom': '2px',
      'box-shadow': !selected
          ? up
          : hasPanel
          ? activeTab
          : down,
    },
    if (f.modern && !f.minimal && selected) 'box-shadow': '0 1px 2px #0000000d',
    if (f.comic) ...{
      'position': 'relative',
      'padding': '.625rem .95rem',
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
