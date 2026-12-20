part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

Map<String, String> _cardStyle(CardFace face, a.Card card, bool interactive) {
  final high = face.dark ? '#8e8e8e' : '#fff';
  final mid = face.dark ? '#646464' : '#dfdfdf';
  final low = face.dark ? '#1c1c1c' : '#808080';
  final shadow = face.classic
      ? 'inset -1px -1px #000,inset 1px 1px $high,inset -2px -2px $low,inset 2px 2px $mid'
      : face.shadows.isEmpty
      ? 'none'
      : face.shadows
            .map(
              (s) =>
                  '${_px(s.offsetX)} ${_px(s.offsetY)} ${_px(s.blurRadius)} ${_color(s.color.value)}',
            )
            .join(',');
  return {
    'box-sizing': 'border-box',
    'padding': face.ascii && card.padding == null
        ? 'var(--ascii-card-padding, ${_px(face.padding)})'
        : _insets(card.padding ?? a.EdgeInsets.all(face.padding)),
    'background': _color(face.background),
    'border': '${_px(face.border)} solid ${_color(face.edge)}',
    'border-radius': _px(face.radius),
    (interactive ? '--card-shadow' : 'box-shadow'): shadow,
    if (card.child is a.Text) 'display': 'grid',
    if (face.ascii) ...{
      'position': 'relative',
      '--card-edge': _color(face.edge),
    },
  };
}

final _cardCss =
    '''
@media (max-width:500px){
  .arcane-ui [data-card-style=ascii]{--ascii-card-padding:1.15rem}
}
.arcane-ui [data-card-style=ascii]>[data-ascii-frame]{
  --tl:"╭─ ✦ ";--tr:"╮";--bl:"╰";--br:"─╯";
  --across:"${'─' * 200}";--down:"${'│' * 100}";color:var(--card-edge)
}
''';

h.Component _emptyIllustration(EmptyIllustration art, a.ArcaneTheme theme) =>
    _el(
      'pre',
      attrs: {'aria-hidden': 'true'},
      css: {
        'margin': '0',
        'align-self': 'stretch',
        'max-width': '100%',
        'overflow': 'hidden',
        'font': '16px/1 ArcaneMono, monospace',
        'white-space': 'pre',
        'text-align': 'center',
        'color': _color(theme.colors.accent),
      },
      children: [h.Component.text(art.text)],
    );

// Keep the Win95 toolbar artwork on its own 16-unit grid. Scaling the
// individual rectangles to 24px moves every other edge by half a pixel.
final _searchImage = Uri.encodeComponent(
  '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" shape-rendering="crispEdges">'
  '<path fill="#111" d="M3 0h5v1h2v2h1v5h-1l6 6-2 2-6-6v1H3v-1H1V8H0V3h1V1h2Z"/>'
  '<path fill="#7bdfff" d="M3 1h5v1h1v1h1v5H9v1H8v1H3V9H2V8H1V3h1V2h1Z"/>'
  '<path fill="#fff" d="M3 3h3v1H4v2H3Z"/></svg>',
);

h.Component _searchGlyph(ClassicSearchGlyph glyph) => _el(
  'span',
  attrs: {'aria-hidden': 'true'},
  css: {
    'display': 'block',
    'width': _px(glyph.width!),
    'height': _px(glyph.height!),
    'background':
        'url("data:image/svg+xml,$_searchImage") center / contain no-repeat',
    'image-rendering': 'pixelated',
  },
);
