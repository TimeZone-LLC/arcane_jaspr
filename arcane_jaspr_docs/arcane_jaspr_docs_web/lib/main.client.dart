/// The entrypoint for the **client** app (hydration).
library;

import 'dart:js_interop';
import 'dart:async';

import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart' show AsciiMotion;
import 'package:jaspr/client.dart';
import 'package:web/web.dart' as web;
import 'package:arcane_neon_web/main.client.options.dart';

// Markdown links and section anchors are rooted at the site. Lexicon already
// prefixes its navigation links and replaces whole style slots on soft visits.
void _bindProjectLinks() {
  final root = web.document.getElementById('arcane-root');
  final base = Uri.parse(web.document.baseURI).path;
  if (root == null || base == '/') return;
  final prefix = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
  void update() {
    final links = root.querySelectorAll('a[href^="/"]');
    for (var i = 0; i < links.length; i++) {
      final link = links.item(i)! as web.Element;
      final href = link.getAttribute('href')!;
      if (href.startsWith('//') ||
          href == prefix ||
          href.startsWith('$prefix/')) {
        continue;
      }
      link.setAttribute('href', '$prefix$href');
    }
  }

  update();
  web.MutationObserver(
    ((JSArray<web.MutationRecord> records, web.MutationObserver observer) {
      update();
    }).toJS,
  ).observe(root, web.MutationObserverInit(childList: true));
}

// Leave navigation, scroll restoration and history to Lexicon. The overlay
// neither holds a link click nor mutates the reader's text or focus.
void _bindPageMotion() {
  final root = web.document.getElementById('arcane-root');
  if (root == null) return;
  web.HTMLElement? veil;
  bool allowed() =>
      root.classList.contains('arcane-theme-ascii') &&
      AsciiMotion.enabled &&
      AsciiMotion.intensity >= .6;
  void draw(String stage) {
    if (!allowed()) return;
    veil?.remove();
    final width = (web.window.innerWidth / 10).ceil(),
        height = (web.window.innerHeight / 20).ceil();
    const alphabet = '  ·     +   ⠁  ⠃    ⡀   ⠄   ⠈   ✧  ';
    final node = web.HTMLDivElement()
      ..className = 'ascii-page-veil'
      ..setAttribute('aria-hidden', 'true')
      ..setAttribute('stage', stage)
      ..textContent = List.generate(
        height,
        (y) => List.generate(
          width,
          (x) => alphabet[(x * 41 + y * 17 + x * y) % alphabet.length],
        ).join(),
      ).join('\n');
    veil = node;
    root.appendChild(node);
    Timer(const Duration(milliseconds: 205), () => node.remove());
  }

  // A session marker covers full navigations. Soft visits replace the slots.
  const key = 'ascii-arrival';
  try {
    final arrival = web.window.sessionStorage.getItem(key);
    web.window.sessionStorage.removeItem(key);
    if (arrival ==
        web.window.location.pathname.replaceFirst(RegExp(r'/$'), '')) {
      draw('enter');
    }
  } catch (_) {}
  web.document.addEventListener(
    'click',
    ((web.MouseEvent e) {
      if (!allowed() ||
          e.button != 0 ||
          e.ctrlKey ||
          e.metaKey ||
          e.shiftKey ||
          e.altKey) {
        return;
      }
      final link =
          (e.target as web.Element?)?.closest('a[href]')
              as web.HTMLAnchorElement?;
      if (link == null ||
          link.hasAttribute('download') ||
          link.target == '_blank' ||
          link.origin != web.window.location.origin ||
          link.getAttribute('href')!.startsWith('#')) {
        return;
      }
      final path = link.pathname.replaceFirst(RegExp(r'/$'), '');
      if (path ==
          web.window.location.pathname.replaceFirst(RegExp(r'/$'), '')) {
        return;
      }
      try {
        web.window.sessionStorage.setItem(key, path);
      } catch (_) {}
      draw('leave');
    }).toJS,
    true.toJS,
  );
  web.MutationObserver(
    ((JSArray<web.MutationRecord> changes, web.MutationObserver _) {
      if (!changes.toDart.any(
        (c) =>
            c.addedNodes.item(0)?.nodeType == 1 &&
            (c.addedNodes.item(0) as web.Element).hasAttribute(
              'data-kb-style-slot',
            ),
      )) {
        return;
      }
      try {
        web.window.sessionStorage.removeItem(key);
      } catch (_) {}
      draw('enter');
    }).toJS,
  ).observe(root, web.MutationObserverInit(childList: true));
}

void _openShowcase(String theme) {
  final select =
      web.document.querySelector(
            '.kb-style-slot-active [data-kb-stylesheet-select]',
          )
          as web.HTMLSelectElement?;
  if (select == null ||
      web.document
              .getElementById('arcane-root')
              ?.getAttribute('data-arcane-theme') ==
          theme) {
    return;
  }
  select.value = theme;
  select.dispatchEvent(web.Event('change', web.EventInit(bubbles: true)));
}

void _bindMotionControls() {
  final controls = web.document.querySelectorAll('.ascii-motion-toggle');
  if (controls.length == 0) return;
  void update() {
    for (var i = 0; i < controls.length; i++) {
      final button = controls.item(i)! as web.HTMLButtonElement;
      final label = AsciiMotion.reduced
          ? 'Reduced motion'
          : AsciiMotion.enabled
          ? 'Pause motion'
          : 'Play motion';
      button
        ..removeAttribute('hidden')
        ..disabled = AsciiMotion.reduced
        ..title = label
        ..setAttribute('aria-label', label)
        ..setAttribute('data-motion-paused', '${!AsciiMotion.enabled}');
    }
  }

  AsciiMotion.listen(update);
  update();
  final toggle = ((web.Event _) {
    AsciiMotion.enabled = !AsciiMotion.enabled;
  }).toJS;
  for (var i = 0; i < controls.length; i++) {
    controls.item(i)!.addEventListener('click', toggle);
  }
}

// Keep one set of anchors and preserve the reader's choice until the layout changes.
void _bindArticleIndex() {
  final index =
      web.document.querySelector('.ascii-index') as web.HTMLDetailsElement?;
  if (index == null) return;
  final narrow = web.window.matchMedia('(max-width: 64rem)');
  index.open = !narrow.matches;
  narrow.addEventListener(
    'change',
    ((web.Event _) {
      index.open = !narrow.matches;
    }).toJS,
  );
}

// Repeat Markdown column names visually on small screens. The original
// header cells remain in the accessibility tree.
void _labelAsciiTables() {
  final tables = web.document.querySelectorAll(
    '.ascii-kb-article-panel .prose table',
  );
  for (var i = 0; i < tables.length; i++) {
    final table = tables.item(i)! as web.HTMLTableElement;
    final headers = table.tHead?.rows;
    if (headers == null ||
        headers.length != 1 ||
        table.querySelector('[rowspan],[colspan]') != null) {
      continue;
    }
    final row = headers.item(0)! as web.HTMLTableRowElement;
    final columns = [
      for (var j = 0; j < row.cells.length; j++)
        row.cells.item(j)!.textContent?.trim() ?? '',
    ];
    if (columns.isEmpty || columns.any((name) => name.isEmpty)) continue;
    final rows = table.querySelectorAll(':scope > tbody > tr');
    for (var r = 0; r < rows.length; r++) {
      final cells = (rows.item(r)! as web.HTMLTableRowElement).cells;
      if (cells.length != columns.length) continue;
      for (var c = 0; c < columns.length; c++) {
        cells.item(c)!.setAttribute('data-ascii-column', columns[c]);
      }
    }
  }
}

void main() {
  // Initialize the client environment with generated options
  Jaspr.initializeApp(options: defaultClientOptions);

  AsciiMotion.initialize();
  _bindProjectLinks();
  _bindPageMotion();
  _bindMotionControls();
  _bindArticleIndex();
  _labelAsciiTables();
  // Reuse Lexicon's theme selection and change notification for dedicated routes.
  final showcase = web.document
      .querySelector('[data-showcase]')
      ?.getAttribute('data-showcase');
  if (showcase != null) {
    // Lexicon installs the delegated change handler during DOMContentLoaded.
    if (web.document.readyState == 'complete') {
      _openShowcase(showcase);
    } else {
      web.window.addEventListener(
        'load',
        ((web.Event _) => _openShowcase(showcase)).toJS,
        web.AddEventListenerOptions(once: true),
      );
    }
    final buttons = web.document.querySelectorAll('[data-open-showcase]');
    for (int i = 0; i < buttons.length; i++) {
      final button = buttons.item(i)!;
      button.addEventListener(
        'click',
        ((web.Event event) => _openShowcase(showcase)).toJS,
      );
    }
  }
  // ClientApp automatically loads and renders all @client annotated components
  runApp(const ClientApp());
}
