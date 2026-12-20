part of 'app.dart';

typedef _Group = ({String name, String? parent, List<LexiconPage> pages});
_Group _group(String name, List<String> ids, [String? parent]) =>
    (name: name, parent: parent, pages: [for (final id in ids) _pages[id]!]);
List<String> _under(String path) => [
  for (final id in _pages.keys)
    if (id.startsWith('$path/')) id,
];
final _jasprGroups = [
  _group('Pages', ['jaspr']),
  _group('Documentation', [
    'jaspr/docs/components-catalog',
    'jaspr/docs/installation',
    _start,
    'jaspr/docs/quick-start',
    'jaspr/docs/why-jaspr',
  ]),
  _group('Concepts', _under('jaspr/docs/concepts'), 'Documentation'),
  _group('Style Reference', _under('jaspr/docs/styles'), 'Documentation'),
  _group('Components', _under('jaspr/docs/components'), 'Documentation'),
  _group('Guides', _under('jaspr/guides')),
];
final _lexiconGroups = [
  _group('Pages', ['lexicon']),
  _group('Guide', ['lexicon/guide']),
  _group('Basics', _under('lexicon/guide/basics'), 'Guide'),
  _group('Advanced', [
    'lexicon/guide/advanced',
    ..._under('lexicon/guide/advanced'),
  ], 'Guide'),
  _group('Features', ['lexicon/features', ..._under('lexicon/features')]),
  _group('Reference', ['lexicon/reference', ..._under('lexicon/reference')]),
];
List<_Group> _groups(bool lexicon) => lexicon ? _lexiconGroups : _jasprGroups;

// The offline book carries the same icon names as the Lexicon sidebar.
// Unknown names use Lexicon's file glyph. Pages without an icon stay plain.
const _pageIcons = <String, IconData>{
  'book': ArcaneIcon.book,
  'code': ArcaneIcon.code,
  'compass': ArcaneIcon.compass,
  'component': ArcaneIcon.blocks,
  'download': ArcaneIcon.download,
  'file-text': ArcaneIcon.fileText,
  'film': ArcaneIcon.film,
  'folder': ArcaneIcon.folder,
  'globe': ArcaneIcon.globe,
  'info': ArcaneIcon.info,
  'layers': ArcaneIcon.layers,
  'link': ArcaneIcon.link,
  'play': ArcaneIcon.play,
  'search': ArcaneIcon.search,
  'settings': ArcaneIcon.settings,
  'sliders': ArcaneIcon.slidersHorizontal,
  'table': ArcaneIcon.table,
  'tags': ArcaneIcon.tags,
  'terminal': ArcaneIcon.terminal,
  'type': ArcaneIcon.typeIcon,
  'wrench': ArcaneIcon.wrench,
  'zap': ArcaneIcon.zap,
};

extension _Navigation on _Layout {
  // Win95 tree controls are square outlines, independent of fallback fonts.
  Widget _treeExpander(bool open) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(
      color: Color(css.sidebar),
      border: Border.all(color: Color(css.border)),
    ),
    child: Stack(
      children: [
        Positioned(
          left: 1,
          right: 1,
          top: 3,
          height: 1,
          child: Container(color: Color(css.navInk)),
        ),
        if (!open)
          Positioned(
            left: 3,
            top: 1,
            height: 6,
            width: 1,
            child: Container(color: Color(css.navInk)),
          ),
      ],
    ),
  );

  // Shadcn mixes its border with transparency, including in dark palettes
  // where the border itself is already translucent.
  Color _navigationLine({bool contents = false}) {
    final ink = Color(css.border);
    final factor = switch (css.id) {
      'shadcn' => contents ? (night ? .46 : .38) : (night ? .64 : .52),
      'minimalism' when contents => .45,
      _ => 1.0,
    };
    return ink.withAlpha((ink.alpha * factor).round());
  }

  Widget navItem(
    String label,
    VoidCallback tap, {
    bool active = false,
    bool menu = false,
    bool heading = false,
    bool nested = false,
    String? id,
    String? pageIcon,
    bool last = false,
  }) {
    final pages = heading && label == 'Pages';
    final open = !state.collapsed.contains(label);
    final groupFill = standard && heading && !pages && open;
    final withIcon = !ascii && pageIcon != null;
    // Neon sizes undecorated links from the line box and 6px vertical
    // padding. The taller Lexicon icon must only affect rows that have one.
    final linkHeight = neon && !withIcon ? 32.8 : css.navHeight;
    final height = menu
        ? math.max(36.0, linkHeight)
        : !desktop && (!pages || classic) && (!ascii || scaled <= 720)
        ? math.max(44.0, linkHeight)
        : !heading
        ? linkHeight
        : brutal
        ? (pages ? 48.0 : css.navHeight)
        : classic
        ? (pages ? 20.0 : 18.0)
        : ascii
        ? 32.0
        : pages
        ? 27.6
        : neon
        ? (nested ? 27.2 : 35.2)
        : 36.0;
    final edge = neon && active && !lexicon
        ? Color(css.activeInk)
        : _navigationLine();
    final margin = brutal
        ? EdgeInsets.zero
        : EdgeInsets.fromLTRB(
            menu
                ? 0
                : ascii
                ? (nested
                      ? (heading ? 24 : 26)
                      : heading
                      ? 0
                      : 10.6)
                : classic
                ? (nested
                      ? (heading ? 16 : 20)
                      : heading
                      ? 0
                      : 16)
                : nested && !heading
                ? 20
                : !heading || nested
                ? 16
                : 0,
            0,
            nested && !ascii ? 12 : 0,
            !standard || menu || nested && heading && !neon && open ? 0 : 4,
          );
    Widget face(bool feedback) {
      final color = active
          ? css.activeInk
          : feedback && ascii
          ? css.link
          : feedback && brutal
          ? css.activeInk
          : feedback
          ? css.tokens.foreground
          : pages && standard
          ? css.tokens.mutedForeground
          : groupFill
          ? css.tokens.foreground
          : heading && ascii
          ? accent
          : css.navInk;
      final name = heading && !ascii && !nested && !pages
          ? label.toUpperCase()
          : label;
      final border = standard && (active || groupFill || feedback);
      final headingOpacity = nested && heading && !ascii ? .9 : 1.0;
      final chevronOpacity = standard && !open && !feedback ? .6 : 1.0;
      final double indent = menu
          ? 10
          : classic
          ? (pages
                ? 4
                : heading
                ? 10
                : 6)
          : ascii
          ? 0
          : brutal
          ? (heading
                ? 16
                : nested
                ? 30.4
                : 19.2)
          : pages
          ? 8
          : border
          ? 9
          : 10;
      final topAligned = withIcon && standard;
      final row = Row(
        crossAxisAlignment: topAligned
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        spacing: ascii
            ? 6.743
            : classic
            ? 6
            : withIcon && neon
            ? 3.25
            : (withIcon || pages) && brutal
            ? 9.6
            : 8,
        children: [
          if (ascii)
            text(
              heading
                  ? (pages
                        ? '[#]'
                        : open
                        ? '[−]'
                        : '[+]')
                  : active || feedback
                  ? '└▶'
                  : last
                  ? '└─'
                  : '├─',
              decorative: true,
              color: heading || active || feedback
                  ? css.link
                  : asciiRuleColor(css).value,
              size: 14,
              weight: active || heading || feedback ? 700 : 400,
            )
          else if (classic && heading)
            _treeExpander(open)
          else if (pages)
            icon(ArcaneIcon.fileText, ink: color)
          else if (menu && active)
            icon(ArcaneIcon.check, ink: color)
          else if (withIcon)
            Padding(
              // Leave the line's remaining leading below the 16px icon.
              // Neon has 6px padding per side and a shorter dark line.
              padding: neon
                  ? EdgeInsets.only(bottom: css.navHeight - 12 - 16)
                  : EdgeInsets.only(top: topAligned ? 2 : 0),
              child: icon(
                _pageIcons[pageIcon.trim().toLowerCase()] ??
                    ArcaneIcon.fileText,
                ink: color,
              ),
            ),
          Expanded(
            child: text(
              pages && !classic && !ascii ? 'PAGES' : name,
              decorative: !pages,
              family: pages && brutal && !comic ? css.headingFont : null,
              color: headingOpacity == 1
                  ? color
                  : Color(color).withOpacity(headingOpacity).value,
              wrap: true,
              size: !heading || ascii
                  ? css.navSize
                  : classic
                  ? 16.5
                  : brutal
                  ? (pages ? 12.8 : 14.4)
                  : pages
                  ? 11
                  : 12,
              letterSpacing: !heading || ascii || nested
                  ? null
                  : pages
                  ? (classic
                        ? null
                        : brutal
                        ? .384
                        : .88)
                  : classic
                  ? .4125
                  : brutal
                  ? .36
                  : .3,
              height: classic
                  ? (heading ? 16 / 16.5 : 17 / 16)
                  : brutal
                  ? 1.2
                  : ascii
                  ? 1.4
                  : neon || pages
                  ? 1.6
                  : 1.5,
              weight: active || feedback && ascii
                  ? css.activeWeight
                  : !heading
                  ? css.navWeight
                  : ascii || pages && classic
                  ? 700
                  : brutal
                  ? (pages ? 900 : 800)
                  : pages
                  ? 600
                  : 500,
            ),
          ),
          if (heading && !pages && !ascii && !classic)
            icon(
              open ? ArcaneIcon.chevronDown : ArcaneIcon.chevronRight,
              ink: Color(standard ? css.tokens.foreground : color)
                  .withOpacity(headingOpacity * chevronOpacity)
                  .value,
            ),
        ],
      );
      // Preserve both insets when the label wraps beyond the minimum height.
      // The active border occupies one pixel inside each inset.
      final inset = heading || menu
          ? 0.0
          : ascii
          ? 4.48
          : classic
          ? 1.0
          : (neon ? 6.0 : 8.0) - (border ? 1 : 0);
      final trailing = heading && standard && !pages
          ? (nested ? 7.0 : 11.0)
          : 10.0;
      final item = Container(
        constraints: BoxConstraints(minHeight: height),
        padding: EdgeInsets.fromLTRB(
          indent,
          inset,
          classic || ascii ? 2 : trailing - (border ? 1 : 0),
          inset,
        ),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: Color(
            feedback && !ascii && !(active && (classic || neon && !lexicon))
                ? css.tokens.muted
                : active || groupFill
                ? css.active
                : pages && brutal
                ? css.tokens.muted
                : css.sidebar,
          ),
          borderRadius: css.navRadius == 6 || neon && !menu
              ? Radius.sm
              : css.navRadius > 0
              ? Radius.xs
              : Radius.none,
          border: border ? Border(color: edge) : null,
        ),
        child: row,
      );
      if (!brutal) return item;
      // On a selected printed link the full border replaces the separator.
      // The inset stripe sits inside that border.
      final frame = active && !menu ? (comic ? 1.0 : 2.0) : 0.0;
      final tile = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            constraints: BoxConstraints(
              minHeight: frame > 0 ? height : height - stroke,
            ),
            alignment: Alignment.centerLeft,
            padding: EdgeInsets.fromLTRB(indent, 12, pages ? 16 : 12.8, 12),
            decoration: BoxDecoration(
              color: Color(
                active || feedback
                    ? css.active
                    : pages
                    ? css.tokens.muted
                    : css.sidebar,
              ),
              border: frame > 0
                  ? Border.all(color: Color(line), width: frame)
                  : null,
            ),
            child: row,
          ),
          if (frame == 0) rule(),
        ],
      );
      if (!active) return tile;
      return Stack(
        children: [
          tile,
          Positioned(
            right: frame,
            top: frame,
            bottom: frame > 0 ? frame : stroke,
            width: 6,
            child: Container(color: Color(line)),
          ),
        ],
      );
    }

    final cell = face(false);
    final link = Padding(
      padding: margin,
      child: pages
          ? cell
          : click(
              label,
              cell,
              tap,
              id: id,
              radius: css.navRadius,
              fillWidth: menu,
              pressed: menu ? active : null,
              feedbackChild: () => face(true),
              currentPage: id == state.current.id,
              restingOffset: brutal && active && !menu ? 2 : 0,
              feedbackOffset: brutal && !menu ? 2 : 0,
            ),
    );
    if (menu && active) return _target(link);
    if (!classic || !nested || menu) return link;
    final ink = Color(css.border);
    return Stack(
      children: [
        link,
        Positioned(
          left: 7,
          top: 0,
          bottom: heading && last ? height / 2 : 0,
          width: 1,
          child: Container(color: ink),
        ),
        if (heading)
          Positioned(
            left: 7,
            top: height / 2,
            width: 9,
            height: 1,
            child: Container(color: ink),
          ),
      ],
    );
  }

  Widget entry(
    LexiconPage entry, {
    bool nested = false,
    bool last = false,
    String? resultRoute,
  }) {
    final id = resultRoute ?? entry.id;
    final title = resultRoute == 'lexicon'
        ? 'Arcane Lexicon Home'
        : resultRoute != null
        ? entry.title
        : entry.id == 'lexicon' || entry.id == 'jaspr'
        ? 'Home'
        : (entry.id == _start || entry.isIndex && lexicon)
        ? 'Overview'
        : entry.title;
    return navItem(
      title,
      () => state.openRoute(id),
      active: id == state.current.id,
      nested: nested,
      last: last,
      id: id,
      pageIcon: entry.icon,
    );
  }

  Widget sidebar(double height, bool mobile) {
    final filtering = state.query.trim().isNotEmpty || state.showSaved;
    // Search the Markdown index, but reopen bookmarks at their saved route.
    final results = <String>[
      if (filtering)
        for (final page in book.search(state.query)) ...[
          if (state.showSaved &&
              page.id == 'lexicon' &&
              state.saved.contains(page.id))
            page.id,
          if (!state.showSaved || state.saved.contains(_articleRoute(page)))
            _articleRoute(page),
        ],
    ];
    final other = lexicon ? 'Jaspr' : 'Lexicon';
    final left = ascii
        ? 16.0
        : classic
        ? 3.0
        : brutal
        ? 0.0
        : neon
        ? 2.0
        : 8.0;
    final links = <Widget>[
      if (filtering) ...[
        navItem(
          'Arcane $other',
          () => state.open(_pages[lexicon ? _start : 'lexicon']!),
        ),
        navItem(
          state.showSaved ? 'All pages' : 'Saved pages',
          state.toggleSaved,
        ),
      ],
      if (filtering) ...[
        if (results.isEmpty)
          Padding(
            padding: const EdgeInsets.all(14),
            child: text('No pages found'),
          ),
        for (final id in results)
          entry(_pageFor(id)!, resultRoute: id, last: id == results.last),
      ] else
        for (final group in _groups(lexicon))
          if (!state.collapsed.contains(group.parent)) ...[
            if (group.name != 'Pages' && !brutal)
              SizedBox(
                height: group.parent != null
                    ? 3
                    : ascii
                    ? 24
                    : classic
                    ? 3
                    : 8,
              ),
            navItem(
              group.name,
              () => state.toggleGroup(group.name),
              heading: true,
              nested: group.parent != null,
              last:
                  group.parent != null &&
                  group ==
                      _groups(lexicon)
                          .lastWhere((g) => g.parent == group.parent),
            ),
            if (!state.collapsed.contains(group.name))
              for (final p in group.pages)
                entry(
                  p,
                  nested: group.parent != null,
                  last: p == group.pages.last,
                ),
            if (group.parent != null && (standard || classic))
              SizedBox(height: classic ? 2 : 6),
          ],
      const SizedBox(height: 16),
      if (!filtering) ...[
        navItem(
          'Arcane $other',
          () => state.open(_pages[lexicon ? _start : 'lexicon']!),
        ),
        navItem('Saved pages', state.toggleSaved),
        if (mobile && ascii && !toolbarPickers)
          github(
            Padding(
              padding: const EdgeInsets.all(12),
              child: text('GitHub', color: css.link),
            ),
          ),
      ],
      navItem(
        state.saved.contains(state.current.id)
            ? 'Unsave this article'
            : 'Save this article',
        state.bookmark,
      ),
      if (mobile && lexicon)
        navItem('Docs', () => state.openRoute(_lexiconDocs), id: _lexiconDocs),
    ];
    // Drawer controls span the panel independently of the tree indent.
    // Include the space below each control before the Pages heading.
    final searchPadding = switch (css.id) {
      'ascii' when lexicon => const EdgeInsets.fromLTRB(14, 14, 14, 15),
      'ascii' => const EdgeInsets.fromLTRB(16, 16, 16, 17),
      'neon' => const EdgeInsets.fromLTRB(10, 10, 10, 16),
      'minimalism' || 'shadcn' => const EdgeInsets.fromLTRB(10, 10, 10, 20),
      _ => const EdgeInsets.all(12),
    };
    final pickerPadding = switch (css.id) {
      'ascii' => const EdgeInsets.fromLTRB(28, 12, 28, 13),
      'neon' => const EdgeInsets.fromLTRB(20, 10, 20, 11),
      'neucomic' || 'neubrutalism' => const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      _ => const EdgeInsets.fromLTRB(12, 12, 12, 13),
    };
    // The tree has a style-specific inset. The footer spans the entire pane.
    final treeInset = EdgeInsets.fromLTRB(
      left,
      ascii
          ? 18.4
          : brutal
          ? 0
          : classic
          ? 3
          : 6,
      // The desktop rail now occupies a full character in the right gutter.
      ascii && !mobile
          ? math.max(0, 21.6 - 9.64 * bounds.textScale)
          : ascii
          ? 20.6
          : left,
      12,
    );
    final body = Container(
      color: Color(css.sidebar),
      child: ArcaneScrollArea(
        height: classic && !mobile ? null : height - (classic ? 4 : 0),
        maxHeight: classic && !mobile ? height - 4 : null,
        scrollbarSize: 4,
        label: 'Documentation navigation',
        // Opt out of the standalone NeuComic and NeuBrutalism scroll frame.
        padding: EdgeInsets.zero,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!toolbarSearch)
              Padding(padding: searchPadding, child: searchField()),
            if (!toolbarPickers)
              Padding(padding: pickerPadding, child: drawerPickers()),
            Padding(
              padding: treeInset,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: links,
              ),
            ),
            sidebarFooter(),
          ],
        ),
      ),
    );
    if (classic) {
      return Padding(
        padding: EdgeInsets.only(right: 3),
        child: bevel(body, inset: true),
      );
    }
    if (mobile || !ascii && !brutal) return body;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: body),
        if (brutal)
          Container(width: comic ? 2 : 4, height: height, color: Color(line))
        else
          rule(vertical: true, length: height),
      ],
    );
  }

  Widget crumbs() {
    final page = state.page;
    final home = lexicon ? 'lexicon' : 'jaspr';
    final lineHeight = brutal ? (comic ? 1.5 : 1.7) : 1.6;
    final path = page.id.split('/');
    final parents = <(String, LexiconPage)>[];
    for (var depth = 2; depth < path.length; depth++) {
      final id = path.take(depth).join('/');
      final parent = _pages[id];
      if (id == 'jaspr/docs') {
        parents.add(('Documentation', _pages[_start]!));
      } else if (parent != null) {
        parents.add((parent.title, parent));
      } else {
        final group = _groups(lexicon)
            .where((g) => g.pages.contains(page))
            .firstOrNull;
        if (group != null && group.parent != null) {
          parents.add((
            group.name,
            id == 'jaspr/docs/components'
                ? _pages['jaspr/docs/components-catalog']!
                : group.pages.first,
          ));
        }
      }
    }
    final color = ascii ? accent : css.tokens.foreground;
    // All ancestors share the same link style. The separator stays at
    // regular weight even when the navigation rail uses bold labels.
    Widget destination(String label, LexiconPage target, {bool root = false}) {
      return click(
        label,
        text(
          label,
          decorative: true,
          size: 14,
          height: lineHeight,
          color: brutal
              ? css.body
              : ascii
              ? css.link
              : css.tokens.mutedForeground,
          weight: brutal ? 700 : 400,
          underline: brutal,
          wrap: !root,
        ),
        () => state.open(target),
        id: target.id,
      );
    }

    // Keep a breadcrumb separator with its destination across line breaks.
    Widget crumb(Widget label) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        text(
          ascii ? '/' : '›',
          size: 14,
          weight: 400,
          height: lineHeight,
          color: css.tokens.mutedForeground,
        ),
        Flexible(
          // Lay out the label as a block so a larger inherited line height
          // cannot add extra leading to every wrapped breadcrumb.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [label],
          ),
        ),
      ],
    );
    final trail = Container(
      color: classic ? Color(css.sidebar) : null,
      padding: classic
          ? const EdgeInsets.symmetric(horizontal: 6, vertical: 3)
          : null,
      child: Wrap(
        spacing: 8,
        runSpacing: ascii && scaled <= 1024 ? 5.6 : 0,
        children: [
          destination('Home', _pages[home]!, root: true),
          for (final (label, parent) in parents)
            crumb(destination(label, parent)),
          crumb(
            text(
              page.title,
              size: 14,
              height: lineHeight,
              color: color,
              weight: ascii ? 700 : 400,
              wrap: true,
            ),
          ),
        ],
      ),
    );
    return NavigationRegion(label: 'Breadcrumb', child: trail);
  }

  Widget toc(List<md.Element> titles, {bool inline = false}) {
    final ids = HeadingIds();
    final minimal = css.id == 'minimalism';
    // Lexicon keeps the ASCII table of contents expanded on phones.
    final expandedByDefault = !inline || (ascii && lexicon);
    final open = expandedByDefault != state.contentsToggled;
    final frame = comic ? 2.0 : 4.0;
    final headingHeight = inline
        ? 44.0
        : ascii
        ? 22.32
        : brutal
        ? (comic ? 55.6 : 58.96)
        : classic
        ? 24.0
        : neon
        ? 19.2
        : minimal
        ? 15.0
        : 18.0;
    final heading = click(
      'On this page',
      Container(
        padding: EdgeInsets.symmetric(horizontal: brutal ? 16 : 0),
        color: brutal ? Color(css.tokens.muted) : null,
        constraints: BoxConstraints(minHeight: headingHeight),
        alignment: Alignment.centerLeft,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 8,
          children: [
            if (ascii)
              text(
                open ? '[−]' : '[+]',
                decorative: true,
                color: css.link,
                weight: 700,
                size: 14.4,
              ),
            Flexible(
              flex: 3,
              child: text(
                standard ? 'ON THIS PAGE' : 'On this page',
                decorative: true,
                color: ascii
                    ? accent
                    : standard
                    ? css.tokens.secondaryForeground
                    : css.heading,
                family: minimal
                    ? (lexicon ? 'monospace' : css.codeFont)
                    : brutal && !comic
                    ? 'Space Grotesk'
                    : null,
                letterSpacing: minimal
                    ? .8
                    : standard
                    ? .3
                    : null,
                height: classic || neon
                    ? 1.6
                    : ascii
                    ? 1.55
                    : brutal && !comic
                    ? 1.7
                    : 1.5,
                weight: brutal ? 900 : 700,
                size: ascii
                    ? 14.4
                    : brutal
                    ? 16.8
                    : classic
                    ? 15
                    : minimal
                    ? 10
                    : 12,
              ),
            ),
            if (ascii) Expanded(child: asciiRule(css)),
          ],
        ),
      ),
      state.toggleContents,
    );
    Widget item(int index, md.Element node) {
      final title = node.textContent.trim();
      final id = ids.next(title);
      final selected = state.selectedHeading == null
          ? ascii && index == 0
          : state.selectedHeading == id;
      final restingInk = selected
          ? (classic || brutal ? css.activeInk : css.link)
          : ascii
          ? css.tokens.mutedForeground
          : css.body;
      final size = classic
          ? 15.0
          : brutal
          ? 13.12
          : standard && !lexicon
          ? 14.0
          : 13.0;
      final leading = classic
          ? 17 / 15
          : brutal
          ? 1.25
          : ascii
          ? 1.45
          : 1.3;
      final double x = classic
          ? 6
          : brutal
          ? 16
          : ascii
          ? 12
          : 28;
      final double y = classic
          ? 1
          : brutal
          ? 11.52
          : ascii && inline
          ? 8
          : inline
          ? 11
          : 8;
      final terminalIndex = ascii && lexicon;
      Widget face(bool feedback) {
        final color = !feedback || classic
            ? restingInk
            : ascii
            ? css.link
            : brutal
            ? css.activeInk
            : css.tokens.foreground;
        final caption = text(
          title,
          decorative: true,
          wrap: !classic || bounds.textScale > 1,
          size: size,
          height: leading,
          weight: brutal ? 800 : 400,
          underline: terminalIndex,
          color: color,
        );
        return Container(
          color: !feedback || ascii || classic
              ? null
              : neon
              ? Color(css.tokens.primary).withAlpha(31)
              : Color(css.active),
          constraints: ascii && inline
              ? const BoxConstraints(minHeight: 40)
              : null,
          padding: EdgeInsets.fromLTRB(x, y, standard || ascii ? 12 : x, y),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6.25,
            children: [
              if (ascii)
                text(
                  selected ? '→\u00a0' : (index + 1).toString().padLeft(2, '0'),
                  decorative: true,
                  size: size,
                  weight: 400,
                  height: leading,
                  underline: terminalIndex,
                  color: color,
                ),
              Expanded(
                child: ascii
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [caption],
                      )
                    : caption,
              ),
            ],
          ),
        );
      }

      final link = click(
        title,
        face(false),
        () => state.selectHeading(id),
        feedbackChild: () => face(true),
        feedbackOffset: brutal ? 2 : 0,
      );
      if (classic && selected) {
        return Container(color: Color(css.active), child: link);
      }
      if (!standard || inline) return link;
      final ink = _navigationLine(contents: true);
      final middle = y + size * leading / 2;
      return Stack(
        children: [
          link,
          Positioned(
            left: 8,
            top: 0,
            bottom: index == titles.length - 1 ? null : 0,
            height: index == titles.length - 1 ? middle : null,
            width: 1,
            child: Container(color: ink),
          ),
          Positioned(
            left: 8,
            top: middle,
            height: 1,
            width: 6,
            child: Container(color: ink),
          ),
        ],
      );
    }

    final body = Container(
      padding: EdgeInsets.symmetric(
        horizontal: ascii && !inline && !lexicon
            ? 6.4
            : classic
            ? 18
            : neon
            ? 16
            : 0,
        vertical: classic
            ? 18
            : neon
            ? 16
            : 0,
      ),
      decoration: BoxDecoration(
        color: brutal
            ? Color(css.sidebar)
            : classic
            ? Color(css.topbar)
            : null,
        border: brutal ? Border(width: frame, color: Color(line)) : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading,
          if (classic) ...[
            const SizedBox(height: 1),
            Container(height: 1, color: Color(night ? 0xff1c1c1c : 0xff808080)),
            Container(height: 1, color: Color(night ? 0xff8e8e8e : 0xffffffff)),
          ],
          if (open) ...[
            if (brutal)
              Container(height: frame, color: Color(line))
            else if (!inline)
              SizedBox(
                height: ascii
                    ? 12
                    : classic
                    ? 5
                    : 16,
              ),
            for (final (index, node) in titles.indexed) ...[
              if (brutal) rule(),
              if (node.tag == 'h3' && !brutal)
                Padding(
                  padding: EdgeInsets.only(left: ascii ? 9.75 : 12),
                  child: item(index, node),
                )
              else
                item(index, node),
            ],
          ],
        ],
      ),
    );
    return classic ? _classicPanel(body) : body;
  }

  Widget _classicPanel(Widget child) =>
      PlatformSlot(classicPanel, child, fallback: bevel(child));

  Widget reader() {
    final page = state.page;
    final home = page.id == 'jaspr';
    final showcase = home && (ascii || css.id == 'minimalism')
        ? _pages['jaspr/${css.id}']
        : null;
    final titles = [
      if (!asciiLanding && (!home || showcase != null))
        for (final node in articleNodes(
          showcase ?? page,
        ).whereType<md.Element>())
          if (node.tag == 'h2' || node.tag == 'h3') node,
    ];
    final inline = ascii && !showToc && titles.isNotEmpty;
    // The two bold styles retain their grid track when the index is hidden.
    final reserve = brutal
        ? desktop
        : titles.isNotEmpty && (classic ? scaled >= 1120 : showToc);
    // The ASCII shell caps at 1728px. Its article and outline share a
    // second 1440px limit, leaving a small inset on either side.
    final gutter = standard || (ascii && !asciiLanding)
        ? math.max(0.0, (available - 1440) / 2)
        : 0.0;
    final tocWidth = reserve
        ? css.tocWidth + columnGap + (brutal || classic ? 0 : padX + gutter)
        : 0.0;
    // The observatory caps its 2vw gutter at two rem on wide displays.
    final landingInset = (viewportWidth * .02).clamp(10.4, 32.0);
    final right = asciiLanding
        ? landingInset
        : reserve && !classic
        ? 0.0
        : padX + gutter;
    final centered = brutal
        ? math.max(0.0, (available - tocWidth - padX - right - 760) / 2)
        : 0.0;
    final wide = home || page.component != null;
    final maxText = asciiLanding
        ? 1280.0
        : brutal
        ? 760.0
        : lexicon && !ascii
        ? 1088.0
        : double.infinity;
    final content = Article(
      key: Key(state.current.id),
      page: page,
      showcase: state.current.id != _lexiconDocs,
      asciiPlayback: ascii && !lexicon
          ? (paused: state.motionPaused, toggle: state.toggleMotion)
          : null,
      open: state.open,
      viewportWidth: viewportWidth,
      viewportHeight: bounds.maxHeight,
    );
    // The original limits the prose column, leaving the breadcrumbs,
    // metadata and pagination free to span the whole article panel.
    final pageBody = !wide && !ascii && !lexicon && css.proseWidth > 0
        ? Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: double.infinity,
              constraints: BoxConstraints(maxWidth: css.proseWidth),
              child: content,
            ),
          )
        : content;
    final body = Container(
      alignment: asciiLanding ? Alignment.topCenter : Alignment.centerLeft,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(maxWidth: maxText),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (inline) ...[
              toc(titles, inline: true),
              const SizedBox(height: 12),
            ],
            if (!asciiLanding &&
                page.id != 'lexicon' &&
                page.id != 'jaspr') ...[
              crumbs(),
              SizedBox(height: classic ? 12 : 16),
            ],
            ScrollTargets(controller: state.targets, child: pageBody),
            if (!home &&
                page.id != 'lexicon' &&
                page.id != 'jaspr/ascii' &&
                page.id != 'jaspr/minimalism')
              ...footer(page),
          ],
        ),
      ),
    );
    final padding = EdgeInsets.fromLTRB(
      asciiLanding ? landingInset : padX + gutter + centered,
      asciiLanding ? landingInset : padY,
      right + centered,
      asciiLanding
          ? landingInset
          : (brutal && !desktop ? 40 : padY) + (page.id == 'lexicon' ? 16 : 0),
    );
    // Web scrolls both columns and the footer as one document. In Flutter
    // each pane scrolls independently, so keep the footer with the article.
    const native = bool.fromEnvironment('dart.library.ui');
    final article = ArcaneScrollArea(
      key: Key(
        home || page.id == 'lexicon'
            ? '${state.current.id}/${css.id}'
            : page.id,
      ),
      height: height,
      label: 'Article',
      scrollbarSize: 5,
      // Flutter applies its inset inside the viewport, above the
      // footer. Null would add the theme's demo frame and a second inset.
      padding: native ? EdgeInsets.zero : padding,
      child: native
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(padding: padding, child: body),
                siteFooter(),
              ],
            )
          : body,
    );
    final panels = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: classic ? _classicPanel(article) : article),
        if (tocWidth > 0)
          _region(
            readerOutline,
            SizedBox(
              width: tocWidth,
              child: showToc && titles.isNotEmpty
                  ? ArcaneScrollArea(
                      height: height,
                      label: 'Page contents',
                      padding: EdgeInsets.fromLTRB(
                        columnGap,
                        brutal || classic ? 0 : padY,
                        brutal || classic ? 0 : padX + gutter,
                        20,
                      ),
                      child: toc(titles),
                    )
                  : null,
            ),
          ),
      ],
    );
    return Container(
      color: Color(css.articleBackground),
      child: !native
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [panels, siteFooter()],
            )
          : panels,
    );
  }
}
