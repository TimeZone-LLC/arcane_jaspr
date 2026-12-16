import 'dart:async';
import 'dart:convert';

import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart'
    show AsciiStylesheet;
import 'package:arcane_lexicon/arcane_lexicon.dart' show KBLayout;
import 'package:crypto/crypto.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/server.dart';
import 'package:jaspr_content/jaspr_content.dart';

/// Emit the docs styles once per build. Both the development server and
/// static generator use the same URLs, including on GitHub Pages.
ContentApp withThemeAssets(ContentApp site) {
  final assets = _ThemeAssets();
  ServerApp.addMiddleware(
    (next) => (request) {
      final css = assets.files[request.url.path];
      if (css == null) return next(request);
      return Response.ok(
        css,
        headers: {
          'content-type': 'text/css; charset=utf-8',
          'jaspr-sitemap-data': 'false',
        },
      );
    },
  );
  return ContentApp.custom(
    loaders: site.loaders,
    eagerlyLoadAllPages: site.eagerlyLoadAllPages,
    routerBuilder: site.routerBuilder,
    configResolver: (source) {
      final config = site.configResolver(source);
      return PageConfig(
        enableFrontmatter: config.enableFrontmatter,
        dataLoaders: config.dataLoaders,
        templateEngine: config.templateEngine,
        rawOutputPattern: config.rawOutputPattern,
        secondaryOutputs: config.secondaryOutputs,
        parsers: config.parsers,
        extensions: config.extensions,
        components: config.components,
        theme: config.theme,
        layouts: [
          for (final layout in config.layouts)
            if (layout is KBLayout) _LinkedStyles(layout, assets) else layout,
        ],
      );
    },
  );
}

class _ThemeAssets {
  final files = <String, String>{};
  final _paths = <String, String>{};

  String register(String id, String css) => _paths.putIfAbsent(id, () {
    final hash = sha256.convert(utf8.encode(css)).toString().substring(0, 20);
    final path = 'assets/themes/$hash.css';
    if (!files.containsKey(path)) {
      files[path] = css;
      unawaited(ServerApp.requestRouteGeneration('/$path'));
    }
    return path;
  });
}

class _LinkedStyles extends PageLayoutBase {
  final KBLayout layout;
  final _ThemeAssets assets;
  const _LinkedStyles(this.layout, this.assets);

  @override
  Pattern get name => layout.name;

  @override
  Component buildBody(Page page, Component child) =>
      layout.buildBody(page, child);

  @override
  // Lexicon supplies the page metadata, title and theme initialization.
  // ignore: must_call_super
  Iterable<Component> buildHead(Page page) sync* {
    final head = layout.buildHead(page).toList();
    final styles = <String, String>{};
    for (final node in head) {
      if (node case DomComponent(
        tag: 'style',
        attributes: {'id': final id},
        children: [dom.RawText(:final text)],
      )) {
        styles[id] = text;
      }
    }
    for (final node in head) {
      if (node is! DomComponent ||
          node.tag != 'style' ||
          !styles.containsKey(node.attributes?['id'])) {
        yield node;
        continue;
      }
      final attrs = node.attributes!;
      final id = attrs['id']!;
      var css = styles[id]!;
      // Arcane's standalone base sheet includes the component sheet. Lexicon
      // installs that sheet again after the KB layout, where it takes priority.
      if (id.startsWith('arcane-theme-vars-')) {
        final components =
            styles[id.replaceFirst('theme-vars-', 'component-styles-')]
                ?.trimRight();
        if (components != null &&
            components.isNotEmpty &&
            css.trimRight().endsWith(components)) {
          css = css.substring(0, css.lastIndexOf(components));
        }
      }
      // Keep the scoped component rules mounted. Replacing a live sheet of
      // :has() selectors during palette changes can crash mobile WebKit.
      if (id == 'arcane-kb-styles') {
        css = '$css\n${AsciiStylesheet.sharedCss}';
      } else if (id.startsWith('arcane-component-styles-ascii-') &&
          styles.containsKey('arcane-kb-styles')) {
        css = css.replaceFirst(AsciiStylesheet.sharedCss, '');
      }
      final path = assets.register(id, css);
      yield Component.element(
        tag: 'link',
        attributes: {
          ...attrs,
          'rel': 'stylesheet',
          if (attrs['media'] == 'not all')
            'data-theme-src': path
          else
            'href': path,
        },
      );
    }
    // Browsers download even nonmatching <link media="not all"> sheets.
    // Lexicon sets media during initialization and after every palette change.
    yield dom.script(
      content: r'''
(() => {
  for (const link of document.querySelectorAll('link[data-theme-src]')) {
    const load = () => {
      if (link.media !== 'all') return;
      watcher.disconnect();
      if (document.readyState === 'loading') link.setAttribute('blocking', 'render');
      link.href = link.dataset.themeSrc;
    };
    const watcher = new MutationObserver(load);
    watcher.observe(link, {attributes: true, attributeFilter: ['media']});
    load();
  }
})();
''',
    );
  }
}
