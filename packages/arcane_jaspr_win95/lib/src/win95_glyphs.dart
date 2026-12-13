/// Small, original toolbar and message symbols on a 16-unit pixel grid.
/// Keys are Lucide font IDs from assets/fonts/lucide/info.json. Unlisted
/// glyphs and all custom/brand artwork keep their normal rendering.
library;

const Map<String, String> win95GlyphNames = <String, String>{
  'e0d7': 'folder',
  'e247': 'folder',
  'e14d': 'save',
  'e0c0': 'page',
  'e0cc': 'page',
  'e0f6': 'picture',
  'e31c': 'picture',
  'e18d': 'trash',
  'e18e': 'trash',
  'e154': 'settings',
  'e245': 'settings',
  'e04a': 'up',
  'e042': 'down',
  'e0b2': 'download',
  'e19e': 'upload',
  'e151': 'search',
  'e0f5': 'home',
  'e115': 'menu',
  'e059': 'bell',
  'e1f9': 'edit',
  'e13d': 'add',
  'e0f9': 'info',
  'e077': 'warning',
  'e193': 'warning',
  'e084': 'error',
  'e226': 'success',
  'e07c': 'success',
};

const String _disk =
    'M5 0h6v1h2v1h1v1h1v2h1v6h-1v2h-1v1h-1v1h-2v1H5v-1H3v-1H2v-1H1v-2H0V5h1V3h1V2h1V1h2Z';
const String _up =
    'M7 1h2v1h1v1h1v1h1v1h1v1h1v1h1v1h-5v6H6V8H1V7h1V6h1V5h1V4h1V3h1V2h1Z';
const String _tray = 'M0 12h2v2h12v-2h2v4H0Z';

String _path(String color, String d) => '<path fill="#$color" d="$d"/>';
String _round(String color, String mark) =>
    '${_path("101010", _disk)}<g transform="translate(1 1) scale(.875)">'
    '${_path(color, _disk)}</g>${_path("fff", mark)}';

final Map<String, String> _art = <String, String>{
  'folder':
      _path('111', 'M0 2h7v2h8v3h1v3h-1v4H0Z') +
      _path('d89626', 'M1 3h5v2h8v2H2v5H1Z') +
      _path('ffff70', 'M3 8h12v2h-1v3H2v-3h1Z') +
      _path('fff', 'M3 8h12v1H3Z'),
  'save':
      _path('111', 'M1 1h13v1h1v13H1Z') +
      _path('000080', 'M2 2h12v12H2Z') +
      _path('ccc', 'M4 2h8v5H4Z') +
      _path('222', 'M9 2h2v4H9Z') +
      _path('fff', 'M4 9h8v5H4Z') +
      _path('888', 'M5 10h6v1H5ZM5 12h6v1H5Z'),
  'page':
      _path('111', 'M2 0h9v1h1v1h1v1h1v13H2Z') +
      _path('fff', 'M3 1h6v4h4v10H3Z') +
      _path('888', 'M10 1h1v1h1v1h1v1h-3Z') +
      _path('000080', 'M4 7h8v1H4ZM4 9h8v1H4ZM4 11h6v1H4Z'),
  'picture':
      _path('111', 'M0 1h16v14H0Z') +
      _path('fff', 'M1 2h14v12H1Z') +
      _path('59afff', 'M2 3h12v10H2Z') +
      _path('ff0', 'M10 4h3v3h-3Z') +
      _path('007140', 'M2 12l5-6 4 5 3-2v4H2Z'),
  'trash':
      _path('111', 'M5 0h6v2h4v3h-2v10H3V5H1V2h4Z') +
      _path('ccc', 'M2 3h12v1H2ZM4 5h8v9H4Z') +
      _path('fff', 'M4 5h1v9H4Z') +
      _path('666', 'M6 6h1v7H6ZM9 6h1v7H9Z'),
  'settings':
      _path('111', 'M0 1h16v14H0Z') +
      _path('ccc', 'M1 2h14v12H1Z') +
      _path(
        '333',
        'M2 4h12v1H2ZM2 8h12v1H2ZM2 12h12v1H2ZM4 3h4v3H4ZM9 7h4v3H9ZM5 11h4v3H5Z',
      ) +
      _path('00ffff', 'M5 4h2v1H5ZM6 12h2v1H6Z') +
      _path('ff0', 'M10 8h2v1h-2Z'),
  for (final bool down in <bool>[false, true])
    for (final bool transfer in <bool>[false, true])
      (transfer ? (down ? 'download' : 'upload') : (down ? 'down' : 'up')):
          '${transfer ? _path("111", _tray) : ""}<g transform="scale(1 ${transfer ? 0.82 : 1})">'
          '${down ? '<g transform="translate(0 16) scale(1 -1)">' : "<g>"}'
          '<path d="$_up" stroke="#111" fill="#35c152"/></g></g>',
  'search':
      _path('111', 'M3 0h5v1h2v2h1v5h-1l6 6-2 2-6-6v1H3v-1H1V8H0V3h1V1h2Z') +
      _path('7bdfff', 'M3 1h5v1h1v1h1v5H9v1H8v1H3V9H2V8H1V3h1V2h1Z') +
      _path('fff', 'M3 3h3v1H4v2H3Z'),
  'home':
      _path('111', 'M0 7l8-7 8 7v2h-2v6H2V9H0Z') +
      _path('c63825', 'M1 7l7-6 7 6Z') +
      _path('ffefa8', 'M3 8h10v6H3Z') +
      _path('000080', 'M5 9h3v5H5ZM9 9h3v3H9Z'),
  'menu':
      _path('111', 'M0 1h16v14H0Z') +
      _path('fff', 'M1 2h14v12H1Z') +
      _path('000080', 'M1 2h14v3H1Z') +
      _path('333', 'M3 7h10v1H3ZM3 10h10v1H3Z'),
  'bell':
      _path('111', 'M7 0h2v2h2v1h1v2h1v5h2v3H1v-3h2V5h1V3h1V2h2ZM6 13h4v2H6Z') +
      _path('ffcf21', 'M6 3h4v1h1v1h1v6h2v1H2v-1h2V5h1V4h1Z') +
      _path('fff', 'M5 5h1v5H5Z'),
  'edit':
      _path('111', 'M1 11L12 0l4 4-11 11H1Z') +
      _path('ffdc49', 'M3 11l8-8 2 2-8 8Z') +
      _path('f77', 'M11 2l1-1 3 3-1 1Z'),
  'add':
      _path('111', 'M5 1h6v4h4v6h-4v4H5v-4H1V5h4Z') +
      _path('22b040', 'M6 2h4v4h4v4h-4v4H6v-4H2V6h4Z'),
  'warning':
      _path('111', 'M7 0h2l7 14v1H0v-1Z') +
      _path('ffde00', 'M8 1l7 13H1Z') +
      _path('111', 'M7 5h2v5H7ZM7 11h2v2H7Z'),
  'error': _round(
    'c02020',
    'M3 5l2-2 3 3 3-3 2 2-3 3 3 3-2 2-3-3-3 3-2-2 3-3Z',
  ),
  'info': _round('1242ba', 'M7 3h2v2H7ZM6 6h3v6h1v1H6v-1h1V7H6Z'),
  'success': _round('008040', 'M2 8l2-2 3 3 5-6 2 2-7 8Z'),
};

/// Keep the font glyph in the DOM for forced colors and omit image requests.
String win95GlyphCss() {
  final StringBuffer css = StringBuffer('''
@media (forced-colors: none) {
  #arcane-root.arcane-theme-win95 i.win95-glyph {
    color: transparent !important;
    text-shadow: none !important;
    background: center / contain no-repeat;
    image-rendering: pixelated;
    flex-shrink: 0;
  }
  #arcane-root.arcane-theme-win95 :is(:disabled,[aria-disabled=true]) i.win95-glyph {
    filter: grayscale(1);
    opacity: .55;
  }
''');
  for (final MapEntry<String, String> glyph in _art.entries) {
    final String svg = Uri.encodeComponent(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" shape-rendering="crispEdges">${glyph.value}</svg>',
    );
    css.writeln(
      '#arcane-root.arcane-theme-win95 i.win95-glyph-${glyph.key} { background-image: url("data:image/svg+xml,$svg"); }',
    );
  }
  return '${css.toString()}}';
}
