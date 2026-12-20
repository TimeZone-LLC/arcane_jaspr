import 'package:arcane_docs/app.dart';
import 'package:arcane_docs/article.dart'
    show
        HeadingIds,
        articleListing,
        articleNodes,
        asciiSection,
        boxedDemo,
        lexiconProse,
        listingFrame;
import 'package:arcane_docs/book.dart' show book;
import 'package:arcane_docs/home_landing.dart'
    show landingPath, landingSections;
import 'package:arcane_docs/lexicon_blocks.dart'
    show lexiconInlineSlot, lexiconLinkHover, lexiconTabsSlot;
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

part 'article_links.dart';
part 'overlay_focus.dart';

final _slots = webSlots()
  ..registerLayout(
    landingSections,
    (child, render) => dom.div(classes: 'reader-landing', [render(child)]),
  )
  ..registerLayout(
    landingPath,
    (path, render) => dom.div(
      styles: dom.Styles(
        raw: {
          'display': 'grid',
          'grid-template-columns': 'minmax(0,9fr) minmax(0,11fr)',
          'gap': '${path.columnGap}px',
        },
      ),
      [
        render(path.heading),
        dom.div(
          styles: dom.Styles(
            raw: {
              'display': 'grid',
              'grid-template-columns': 'minmax(0,1fr)',
              'gap': '${path.rowGap}px',
              'border-top': '1px solid ${path.edge.hex}',
            },
          ),
          [for (final item in path.items) render(item)],
        ),
      ],
    ),
  )
  ..registerLayout(
    readerPaging,
    (links, render) => dom.div(classes: 'reader-paging', [
      for (final link in links) render(link),
    ]),
  )
  ..registerLayout(
    readerToolbar,
    (child, render) => dom.header(classes: 'reader-toolbar', [render(child)]),
  )
  ..registerLayout(
    readerSidebar,
    (child, render) => dom.aside(classes: 'reader-sidebar', [render(child)]),
  )
  ..registerLayout(
    readerOutline,
    (child, render) => dom.aside(classes: 'reader-outline', [render(child)]),
  )
  ..registerLayout(
    classicPanel,
    (child, render) =>
        dom.div(classes: 'reader-classic-panel', [render(child)]),
  )
  ..registerLayout(
    boxedDemo,
    (demo, render) => dom.div(
      classes: 'reader-boxed-demo',
      attributes: {'data-layout': demo.layout},
      [render(demo.child)],
    ),
  )
  ..registerLayout(
    asciiSection,
    (section, render) => dom.div(
      classes: 'reader-ascii-section',
      styles: dom.Styles(raw: {'--marker-ink': section.ink.hex}),
      [render(section.heading)],
    ),
  )
  ..registerLayout(
    listingFrame,
    (frame, render) => dom.div(
      classes: 'reader-listing-frame',
      attributes: {
        'data-site': frame.lexicon ? 'lexicon' : 'jaspr',
        if (frame.feedback) 'data-feedback': '',
      },
      [render(frame.child)],
    ),
  )
  // Lexicon measures prose in the article font. The advance of a zero
  // varies by operating system and browser, even at the same point size.
  ..registerLayout(lexiconProse, (item, render) {
    final font = item.style.bodyFont;
    return dom.div(
      classes: 'reader-lexicon-prose',
      styles: dom.Styles(
        raw: {
          'width': '100%',
          'max-width': '65ch',
          'font-family': font == 'sans-serif' ? 'system-ui' : font,
          'font-size': '${item.style.bodySize / 16}rem',
        },
      ),
      [render(item.child)],
    );
  })
  ..registerLayout(
    lexiconLinkHover,
    (row, render) => dom.div(styles: const dom.Styles(raw: {'opacity': '.8'}), [
      render(row),
    ]),
  )
  ..registerLayout(lexiconTabsSlot, (item, render) {
    final s = item.style;
    final ascii = s.id == 'ascii';
    final font = s.id == 'minimalism' ? s.codeFont : s.bodyFont;
    return dom.div(
      classes: 'reader-prose-tabs',
      attributes: {if (ascii) 'data-ascii': ''},
      styles: dom.Styles(
        raw: {
          '--tabs-font': font == 'sans-serif' ? 'system-ui' : font,
          '--tabs-line': '${s.bodyLineHeight}px',
          '--tabs-active': a.Color(s.tokens.primary).hex,
          '--tabs-rule': ascii ? 'transparent' : a.Color(s.tokens.border).hex,
          '--tabs-ink': a.Color(s.tokens.foreground).hex,
          'color-scheme': s.tokens.isDark ? 'dark' : 'light',
        },
      ),
      [
        const Component.element(
          tag: 'style',
          children: [
            dom.RawText('''
/* Lexicon's Markdown tabs use the prose baseline and a full-width rule. */
.reader-prose-tabs>div{gap:0!important}
.reader-prose-tabs>div>[role=tablist]{
  width:100%!important;gap:0 1.25rem!important;min-height:0!important;padding:0!important;
  border:0!important;border-bottom:1px solid var(--tabs-rule)!important;
  border-radius:0!important;background:transparent!important
}
.reader-prose-tabs>div>[role=tablist]>button{
  font:700 1rem/var(--tabs-line) var(--tabs-font)!important;
  min-height:0!important;padding:.75rem 0!important;box-shadow:none!important;
  color:ButtonText!important;background:ButtonFace!important;border:revert!important;
  border-bottom:2px solid transparent!important;border-radius:0!important
}
.reader-prose-tabs>div>[role=tablist]>button[aria-selected=true]{
  color:var(--tabs-active)!important;border-bottom-color:currentColor!important
}
.reader-prose-tabs[data-ascii]>div>[role=tablist]>button{
  font-weight:400!important;color:var(--tabs-ink)!important;
  background:transparent!important;border:0!important
}
.reader-prose-tabs[data-ascii]>div>[role=tablist]>button>[aria-hidden]{display:none}
'''),
          ],
        ),
        render(item.tabs),
      ],
    );
  })
  ..registerLayout(lexiconInlineSlot, (item, render) {
    final key = item.icon == null;
    return Component.element(
      tag: key ? 'kbd' : 'code',
      styles: dom.Styles(
        raw: {
          'display': 'inline-flex',
          'box-sizing': 'border-box',
          'align-items': 'center',
          'justify-content': 'center',
          'max-width': '100%',
          'overflow-wrap': 'anywhere',
          'gap': '.32rem',
          if (key) 'min-width': '1.45rem',
          if (key) 'min-height': '1.35rem',
          'padding': '${item.padding.top}px ${item.padding.left}px',
          'background': item.fill.hex,
          'border': '${item.border.width}px solid ${item.border.color.hex}',
          'border-radius': '${item.radius.pixels}px',
          'font-size': '${item.label.style!.fontSize! / 16}rem',
          'vertical-align': key ? '.08em' : '.03em',
        },
      ),
      children: [
        if (item.icon case final icon?)
          dom.span(
            styles: const dom.Styles(
              raw: {
                'display': 'inline-flex',
                'flex-shrink': '0',
                'min-width': '.75rem',
                'justify-content': 'center',
              },
            ),
            [render(icon)],
          ),
        render(item.label),
      ],
    );
  })
  ..registerLayout(articleListing, (listing, render) {
    final s = listing.style;
    // The original pre establishes the baseline at body size. Its inline
    // code runs have smaller glyphs, with a separate line height.
    return dom.pre(
      classes: 'reader-listing',
      // Keyboard users need to pan long code lines at phone widths.
      attributes: const {
        'tabindex': '0',
        'role': 'group',
        'aria-label': 'Code sample',
      },
      styles: dom.Styles(
        raw: {
          'padding':
              '${s.codePaddingTop}px ${listing.trailing}px ${s.codePaddingTop}px ${s.codePadding}px',
          '--code-leading': '${s.codeLineHeight / s.codeSize}',
        },
      ),
      [
        render(
          a.RichText(
            style: listing.text.style!.copyWith(
              fontSize: s.bodySize,
              height: s.bodyLineHeight / s.bodySize,
            ),
            children: listing.text.children,
          ),
        ),
      ],
    );
  })
  ..registerLayout(readerFrame, (frame, render) => _Document(frame, render));

@client
class Screen extends StatelessComponent {
  const Screen({super.key});
  @override
  Component build(BuildContext context) => ArcaneApp(
    services: webServices(),
    slots: _slots,
    child: const bool.fromEnvironment('dart.library.js_interop')
        ? DocsApp(compactToolbar: _compactToolbar)
        : const DocsApp(),
  );
}

bool _compactToolbar() => web.window.matchMedia('(max-width: 720px)').matches;

// The browser draws its main scrollbar on html, outside the themed subtree.
// Keep these rules tied to the mounted document as its palette changes.
String _documentStyle(ReaderFrame frame) {
  final colors = frame.tokens;
  final scheme = frame.dark ? 'dark' : 'light';
  final canvas =
      'html,body{background-color:${a.Color(frame.canvas).hex};color-scheme:$scheme}';
  if (frame.stylesheet == 'win95') return canvas;
  // WebKit can keep a custom document scrollbar after leaving Win95.
  // Give that track the new theme's dimensions and paint on both roots.
  final printed =
      frame.stylesheet == 'neucomic' || frame.stylesheet == 'neubrutalism';
  final muted =
      frame.stylesheet == 'shadcn' || frame.stylesheet == 'minimalism';
  final size = printed
      ? '.55rem'
      : muted
      ? '.5rem'
      : '8px';
  final edge = printed ? a.Color(frame.controlBorder).hex : 'transparent';
  final track = muted ? 'transparent' : a.Color(colors.background).hex;
  final thumb = muted
      ? 'color-mix(in srgb, ${a.Color(frame.canvasBorder).hex} 72%, transparent)'
      : a.Color(colors.primary).hex;
  final ink = printed ? 'auto' : '$thumb $track';
  final radius = switch (frame.stylesheet) {
    'neon' => 2,
    'shadcn' => 4,
    _ => 0,
  };
  return '''
${canvas}html,body{scrollbar-width:thin;scrollbar-color:$ink}
html::-webkit-scrollbar,body::-webkit-scrollbar{width:$size;height:$size}
html::-webkit-scrollbar-track,body::-webkit-scrollbar-track{background:$track}
html::-webkit-scrollbar-thumb,body::-webkit-scrollbar-thumb{
  background:$thumb;border:2px solid $edge;border-radius:${radius}px;
  background-clip:padding-box
}
''';
}

class _Document extends StatefulComponent {
  const _Document(this.frame, this.render);
  final ReaderFrame frame;
  final Component Function(a.Widget) render;

  @override
  State<_Document> createState() => _DocumentState();
}

class _DocumentState extends State<_Document> {
  late final _scroll = ((web.Event event) {
    final frame = component.frame;
    // Only Win95 scrolls its toolbar with the document. The menu's own
    // scroll event does not bubble to the window.
    if (event.type == 'scroll' &&
        frame.stylesheet == 'win95' &&
        frame.picker != null) {
      _placePicker(frame.picker);
    }
    _trackSection();
  }).toJS;
  int? _pending;
  bool _tabExit = false;
  web.MutationObserver? _controlObserver;

  @override
  void initState() {
    super.initState();
    if (const bool.fromEnvironment('dart.library.js_interop')) {
      context.binding.addPostFrameCallback(() {
        if (mounted) _syncControls(null);
      });
      _syncArticle(initial: true);
      web.window.addEventListener('scroll', _scroll);
      web.window.addEventListener('resize', _scroll);
    }
  }

  @override
  void dispose() {
    if (const bool.fromEnvironment('dart.library.js_interop')) {
      _controlObserver?.disconnect();
      web.window.removeEventListener('scroll', _scroll);
      web.window.removeEventListener('resize', _scroll);
      if (_pending case final frame?) web.window.cancelAnimationFrame(frame);
    }
    super.dispose();
  }

  void _placePicker(String? previous) {
    final picker = component.frame.picker;
    final label = picker ?? previous;
    if (label == null) return;
    final button = _control(label);
    final focus = web.FocusOptions(preventScroll: true);
    if (button == null) {
      // On a phone the pickers only exist inside the open drawer.
      if (picker != null) {
        component.frame.dismissPicker();
        (_control('Browse docs') ?? _article)?.focus(focus);
      }
      return;
    }
    final trigger = button.getBoundingClientRect();
    if (trigger.bottom <= 0 || trigger.top >= web.window.innerHeight) {
      // Never focus a trigger that just scrolled out of sight.
      if (picker != null) component.frame.dismissPicker();
      return;
    }
    if (picker == null) {
      button.focus(focus);
      return;
    }
    final layer =
        web.document.querySelector('.reader-layers') as web.HTMLElement?;
    final list = layer?.querySelector(
      '[aria-label="Stylesheets"],[aria-label="Palettes"]',
    ) as web.HTMLElement?;
    if (layer == null || list == null) return;
    final toolbar = button.closest('.reader-toolbar');
    final ceiling =
        toolbar?.getBoundingClientRect().bottom ?? component.frame.top;
    final below = trigger.bottom + 6;
    final above = trigger.top - ceiling - 6;
    final remaining = web.window.innerHeight - below;
    final drawer =
        button.closest('[aria-label="Documentation navigation"]') != null;
    final flip = drawer && above > remaining;
    final room = flip
        ? above
        : web.window.innerHeight - (drawer ? below : ceiling);
    final limit = (room - 16).clamp(1, web.window.innerHeight);
    layer.style.setProperty('--picker-height', '${limit}px');
    final panel = layer.lastElementChild!;
    final top = flip
        ? trigger.top - panel.getBoundingClientRect().height - 6
        : drawer
        ? below
        : ceiling;
    layer.style.setProperty('--picker-top', '${top}px');
    // The menu can be remounted when the drawer becomes a sidebar.
    if (previous == picker && list.contains(web.document.activeElement)) return;
    final selected =
        list.querySelector('button[aria-pressed=true]') as web.HTMLElement?;
    if (selected == null) return;
    selected.focus(focus);
    final row = selected.getBoundingClientRect();
    final bounds = list.getBoundingClientRect();
    if (row.bottom > bounds.bottom) {
      list.scrollTop += row.bottom - bounds.bottom;
    }
  }

  // The original Ascii rail follows the most recent heading above 140px.
  // Check once per paint and keep the rail visible without scrolling the page.
  void _trackSection() {
    if (_pending != null || component.frame.stylesheet != 'ascii') return;
    _pending = web.window.requestAnimationFrame(
      ((num _) {
        _pending = null;
        if (!mounted || component.frame.stylesheet != 'ascii') return;
        final outline = web.document.querySelector(
          '[aria-label="Page contents"]',
        );
        if (outline == null) return;
        final headings = web.document.querySelectorAll(
          '[aria-label="Article"] :is(h2,h3)',
        );
        final buttons = outline.querySelectorAll('button[aria-label]');
        final links = <String, web.Element>{};
        final linkIds = HeadingIds();
        for (int i = 0; i < buttons.length; i++) {
          final link = buttons.item(i) as web.Element;
          links[linkIds.next(link.getAttribute('aria-label')!)] = link;
        }
        final headingIds = HeadingIds();
        String? current;
        for (int i = 0; i < headings.length; i++) {
          final heading = headings.item(i) as web.Element;
          final id = headingIds.next(heading.textContent ?? '');
          if (!links.containsKey(id)) continue;
          if (current != null && heading.getBoundingClientRect().top > 140) {
            break;
          }
          current = id;
        }
        if (current == null) return;
        final item = links[current]!.getBoundingClientRect();
        final rail = outline.getBoundingClientRect();
        if (item.top < rail.top) {
          outline.scrollTop -= rail.top - item.top + 16;
        } else if (item.bottom > rail.bottom) {
          outline.scrollTop += item.bottom - rail.bottom + 16;
        }
        component.frame.trackSection(current);
      }).toJS,
    );
  }

  // Ignore headings inside live controls and showcase examples. Only the
  // Markdown article blocks reserve the inline space for a section link.
  String? _source;
  Set<String> _blocks = {};

  void _syncArticle({bool initial = false, bool changed = false}) {
    context.binding.addPostFrameCallback(() {
      if (!mounted) return;
      if (changed) web.document.scrollingElement?.scrollTop = 0;
      final frame = component.frame;
      final source = switch (frame.page) {
        'lexicon/docs' => 'lexicon',
        'jaspr' => 'jaspr/${frame.stylesheet}',
        _ => frame.page,
      };
      if (_source != source) {
        _source = source;
        final page = book.pages.where((item) => item.id == source).firstOrNull;
        _blocks = page == null
            ? {}
            : articleNodes(page).map((node) => node.textContent.trim()).toSet();
      }
      _linkHeadings(frame.page, _blocks, restore: initial || changed);
    });
  }

  @override
  void didUpdateComponent(_Document oldComponent) {
    super.didUpdateComponent(oldComponent);
    // Opening the drawer also changes the URL. Only article navigation
    // should reset the document, including links back to the current page.
    if (const bool.fromEnvironment('dart.library.js_interop')) {
      final before = oldComponent.frame;
      final after = component.frame;
      context.binding.addPostFrameCallback(() {
        if (!mounted) return;
        _syncControls(before);
        if (before.picker != null || after.picker != null) {
          if (!_tabExit) _placePicker(before.picker);
          _tabExit = false;
        }
      });
      _syncArticle(
        changed: after.page != before.page || after.reopens != before.reopens,
      );
    }
  }

  @override
  Component build(BuildContext context) {
    final frame = component.frame;
    final render = component.render;
    return dom.div(
      classes: 'reader-document',
      events: {
        if (frame.picker != null || frame.dismissDrawer != null)
          'keydown': (event) => _overlayKey(event as web.KeyboardEvent),
      },
      attributes: {
        'data-site': frame.page.split('/').first,
        'data-stylesheet': frame.stylesheet,
        if (frame.reserveScrollbar) 'data-scrollbar': '',
        'data-mode': frame.dark ? 'dark' : 'light',
      },
      styles: dom.Styles(
        raw: {
          '--toolbar-height': '${frame.top}px',
          '--outer': '${frame.outer}px',
          '--reader-border': a.Color(frame.tokens.border).hex,
          '--reader-paper': a.Color(frame.tokens.background).hex,
          '--reader-primary': a.Color(frame.tokens.primary).hex,
          '--reader-ink': a.Color(frame.tokens.foreground).hex,
          '--reader-on-primary': a.Color(frame.tokens.primaryForeground).hex,
          '--reader-line': a.Color(frame.controlBorder).hex,
        },
      ),
      [
        Component.element(
          tag: 'style',
          children: [Component.text(_documentStyle(frame))],
        ),
        _skipLink(frame.page),
        render(frame.body),
        if (frame.layers.isNotEmpty)
          dom.div(
            classes: 'reader-layers',
            attributes: {if (frame.picker != null) 'data-picker': ''},
            frame.layers.map(render).toList(),
          ),
      ],
    );
  }
}
