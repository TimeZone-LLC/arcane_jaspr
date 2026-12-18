part of 'screen.dart';

web.HTMLElement? get _article =>
    web.document.querySelector('[aria-label="Article"]') as web.HTMLElement?;

Component _skipLink(String page) => dom.a(
  href: '#/$page#article-start',
  classes: 'reader-skip',
  events: {
    'click': (event) {
      final article = _article;
      if (article == null) return;
      event.preventDefault();
      web.document.scrollingElement?.scrollTop = 0;
      article.focus(web.FocusOptions(preventScroll: true));
    },
  },
  [const Component.text('Skip to content')],
);

final _separator = RegExp(r'[^\p{L}\p{N}_]+', unicode: true);
final _hexChip = RegExp(r'^#[0-9A-Fa-f]{6}$');

/// The browser sees the whole hash as the fragment. The reader parses its
/// contents as a URI, so /page#section keeps /page as the application route.
/// Match that full fragment to an ID for ordinary links and history traversal.
void _linkHeadings(String page, Set<String> blocks, {required bool restore}) {
  final article = _article;
  if (article == null) return;
  // Lexicon's GFM renderer emits an empty inline swatch after hex codes.
  // Its boundary lets the trailing padding hang without breaking the code.
  if (page.startsWith('lexicon/')) {
    final codes = article.querySelectorAll('td code');
    for (int i = 0; i < codes.length; i++) {
      final code = codes.item(i) as web.Element;
      code.classList.toggle(
        'gfm-color_chip',
        _hexChip.hasMatch(code.textContent ?? ''),
      );
    }
  }
  final prefix = '/$page#';
  article.id = '${prefix}article-start';
  final used = {'article-start'};
  final headings = article.querySelectorAll('h2, h3');
  for (int i = 0; i < headings.length; i++) {
    final heading = headings.item(i) as web.HTMLElement;
    if (heading.closest('button, a, [role="dialog"]') != null) continue;
    final title = heading.textContent?.trim() ?? '';
    if (title.isEmpty || !blocks.contains(title)) continue;
    final base = title
        .toLowerCase()
        .split(_separator)
        .where((s) => s.isNotEmpty)
        .join('-');
    var slug = base.isEmpty ? 'section' : base;
    for (var n = 2; !used.add(slug); n++) {
      slug = '$base-$n';
    }
    final id = '$prefix$slug';
    final next = heading.nextElementSibling;
    if (heading.id == id && next?.className == 'reader-permalink') continue;

    // A sibling keeps the heading's text and accessible name unchanged.
    // The Ascii outline also uses that text to identify the active section.
    heading.id = id;
    heading.tabIndex = -1;
    if (next?.className == 'reader-permalink') next!.remove();
    final link = web.HTMLAnchorElement()
      ..className = 'reader-permalink'
      ..href = '#$id'
      ..setAttribute('aria-label', 'Link to section: $title');
    heading.insertAdjacentElement('afterend', link);
  }

  // A freshly opened deep link may precede hydration of its target article.
  final hash = web.window.location.hash;
  if (!restore || !hash.startsWith('#$prefix')) return;
  final String fragment;
  try {
    fragment = Uri.decodeFull(hash.substring(1));
  } on FormatException {
    return;
  }
  // Restoring the saved stylesheet can replace the article during hydration.
  // Resolve the current heading after layout and font loading have settled.
  web.window.requestAnimationFrame(
    ((num _) {
      web.document.fonts.ready.toDart.then((_) {
        if (web.window.location.hash == hash) {
          web.document.getElementById(fragment)?.scrollIntoView();
        }
      });
    }).toJS,
  );
}
