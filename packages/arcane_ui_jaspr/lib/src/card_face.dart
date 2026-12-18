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
    'padding': _insets(card.padding ?? a.EdgeInsets.all(face.padding)),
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
