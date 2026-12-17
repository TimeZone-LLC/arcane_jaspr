part of 'app.dart';

typedef _Group = ({String name, String? parent, List<LexiconPage> pages});
_Group _group(String name, List<String> ids, [String? parent]) =>
    (name: name, parent: parent, pages: [for (final id in ids) _pages[id]!]);
List<String> _under(String path) => [
  for (final id in _pages.keys)
    if (id.startsWith('$path/')) id,
];
final _jasprGroups = [
  _group('Pages', ['jaspr/ascii', 'jaspr/minimalism', 'jaspr/styling']),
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

extension _Navigation on _Layout {
  Widget navItem(
    String label,
    VoidCallback tap, {
    bool active = false,
    bool menu = false,
    bool heading = false,
    bool nested = false,
    String? id,
    bool last = false,
  }) {
    final pages = heading && label == 'Pages';
    final open = !state.collapsed.contains(label);
    final color = active
        ? css.activeInk
        : heading && ascii
        ? accent
        : css.navInk;
    final groupFill =
        heading && !pages && !ascii && !brutal && !classic && !neon && open;
    final name = heading && !ascii && (!nested || classic) && !pages
        ? label.toUpperCase()
        : label;
    final double indent = menu
        ? 10.0
        : classic
        ? (heading ? 5 : 18)
        : ascii
        ? (heading ? 0 : 12)
        : brutal
        ? (heading ? 16 : 19)
        : heading
        ? 10
        : 18;
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: ascii
          ? 6
          : classic
          ? 4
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
                : active
                ? '└▶'
                : last
                ? '└─'
                : '├─',
            color: css.link,
            size: 14,
            weight: active || heading ? 700 : 400,
          )
        else if (classic && heading)
          text(open ? '[-]' : '[+]', size: 11, color: css.navInk)
        else if (pages)
          icon(ArcaneIcon.fileText, ink: color)
        else if (menu && active)
          icon(ArcaneIcon.check, ink: color),
        Expanded(
          child: text(
            pages && !classic && !ascii ? 'PAGES' : name,
            color: color,
            wrap: true,
            size: pages && !classic && !ascii ? 12 : css.navSize,
            height: classic ? 1.1 : 1.35,
            weight: active
                ? css.activeWeight
                : heading && !classic
                ? brutal
                      ? 900
                      : 700
                : css.navWeight,
          ),
        ),
        if (heading && !pages && !ascii && !classic)
          icon(
            open ? ArcaneIcon.chevronDown : ArcaneIcon.chevronRight,
            ink: color,
          ),
      ],
    );
    final height = menu
        ? math.max(36.0, css.navHeight)
        : heading
        ? (brutal
              ? 48.0
              : classic
              ? 22.0
              : ascii
              ? 32.0
              : 36.0)
        : css.navHeight;
    final border = active && neon || groupFill;
    final item = Container(
      margin: EdgeInsets.fromLTRB(
        (nested
            ? (classic
                  ? 16
                  : ascii
                  ? 24
                  : brutal
                  ? 0
                  : 16)
            : 0),
        0,
        0,
        classic || brutal || ascii || menu ? 0 : 4,
      ),
      constraints: BoxConstraints(minHeight: height),
      padding: EdgeInsets.fromLTRB(indent, 0, classic || ascii ? 2 : 10, 0),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: Color(
          active || groupFill
              ? css.active
              : pages && brutal
              ? css.tokens.muted
              : css.sidebar,
        ),
        borderRadius: css.navRadius == 6
            ? Radius.sm
            : css.navRadius > 0
            ? Radius.xs
            : Radius.none,
        border: border
            ? Border(color: Color(active ? css.activeInk : css.border))
            : null,
      ),
      child: row,
    );
    final cell = brutal
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                constraints: BoxConstraints(minHeight: height - stroke),
                child: rowWithPadding(
                  row,
                  indent,
                  active,
                  pages,
                  height - stroke,
                ),
              ),
              rule(),
            ],
          )
        : item;
    return pages
        ? cell
        : click(label, cell, tap, id: id, radius: css.navRadius);
  }

  Widget rowWithPadding(
    Widget row,
    double indent,
    bool active,
    bool pages,
    double height,
  ) => Container(
    constraints: BoxConstraints(minHeight: height),
    alignment: Alignment.centerLeft,
    color: Color(
      active
          ? css.active
          : pages
          ? css.tokens.muted
          : css.sidebar,
    ),
    padding: EdgeInsets.symmetric(horizontal: indent),
    child: row,
  );

  Widget entry(
    LexiconPage entry, {
    bool nested = false,
    bool last = false,
    bool result = false,
  }) {
    final title = result
        ? entry.title
        : entry.id == 'lexicon'
        ? 'Home'
        : (entry.id == _start || entry.isIndex && lexicon)
        ? 'Overview'
        : entry.title;
    return navItem(
      title,
      () => state.open(entry),
      active: entry == state.page,
      nested: nested,
      last: last,
      id: entry.id,
    );
  }

  Widget sidebar(double height, bool mobile) {
    final filtering = state.query.trim().isNotEmpty || state.showSaved;
    final results = filtering
        ? book
              .search(state.query)
              .where((p) => !state.showSaved || state.saved.contains(p.id))
              .toList()
        : <LexiconPage>[];
    final other = lexicon ? 'Jaspr' : 'Lexicon';
    final left = ascii
        ? 15.0
        : classic
        ? 4.0
        : brutal
        ? 0.0
        : neon
        ? 4.0
        : 8.0;
    final links = <Widget>[
      if (!toolbarSearch) ...[
        Padding(padding: const EdgeInsets.all(12), child: searchField()),
      ],
      if (!toolbarPickers) ...[
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            spacing: 8,
            children: [
              Expanded(child: picker(false, compact: true)),
              Expanded(child: picker(true, compact: true)),
            ],
          ),
        ),
      ],
      if (mobile || filtering) ...[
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
        for (final p in results)
          entry(p, result: true, last: p == results.last),
      ] else
        for (final group in _groups(lexicon))
          if (!state.collapsed.contains(group.parent)) ...[
            if (ascii && group.parent == null && group.name != 'Pages')
              const SizedBox(height: 24),
            if (!ascii &&
                !classic &&
                !brutal &&
                group.parent == null &&
                group.name != 'Pages')
              const SizedBox(height: 10),
            navItem(
              group.name,
              () => state.toggleGroup(group.name),
              heading: true,
              nested: group.parent != null,
            ),
            if (!state.collapsed.contains(group.name))
              for (final p in group.pages)
                entry(
                  p,
                  nested: group.parent != null,
                  last: p == group.pages.last,
                ),
          ],
      const SizedBox(height: 16),
      if (!mobile && !filtering) ...[
        navItem(
          'Arcane $other',
          () => state.open(_pages[lexicon ? _start : 'lexicon']!),
        ),
        navItem('Saved pages', state.toggleSaved),
      ],
      navItem(
        state.saved.contains(state.page.id)
            ? 'Unsave this article'
            : 'Save this article',
        state.bookmark,
      ),
      navItem(
        'Built with Arcane Lexicon',
        () => state.open(_pages['lexicon']!),
      ),
    ];
    final body = Container(
      color: Color(css.sidebar),
      child: ArcaneScrollArea(
        height: height - (classic ? 4 : 0),
        scrollbarSize: 4,
        label: 'Documentation navigation',
        padding: EdgeInsets.fromLTRB(
          left,
          ascii
              ? 18
              : brutal
              ? 0
              : 4,
          left,
          32,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: links,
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
        rule(vertical: true, length: height),
      ],
    );
  }

  Widget crumbs() {
    final page = state.page;
    final home = lexicon ? 'lexicon' : 'jaspr';
    final path = page.id.split('/');
    final color = classic
        ? css.navInk
        : ascii
        ? accent
        : css.body;
    return Container(
      color: classic ? Color(css.sidebar) : null,
      padding: classic
          ? const EdgeInsets.symmetric(horizontal: 6, vertical: 3)
          : null,
      child: Wrap(
        spacing: 8,
        children: [
          click(
            'Home',
            text(
              'Home',
              color: classic ? css.navInk : css.link,
              size: 14,
              height: 1.6,
              weight: brutal ? 800 : 400,
              underline: brutal,
            ),
            () => state.open(_pages[home]!),
            id: home,
          ),
          for (var i = 2; i < path.length; i++)
            if (_pages[path.take(i).join('/')] case final parent?) ...[
              text(
                ascii
                    ? '/'
                    : classic
                    ? '>'
                    : '›',
                size: 14,
                height: 1.6,
                color: css.tokens.mutedForeground,
              ),
              click(
                parent.title,
                text(parent.title, color: css.link, size: 14, height: 1.6),
                () => state.open(parent),
                id: parent.id,
              ),
            ],
          text(
            ascii
                ? '/'
                : classic
                ? '>'
                : '›',
            size: 14,
            height: 1.6,
            color: css.tokens.mutedForeground,
          ),
          text(
            page.title,
            size: 14,
            height: 1.6,
            color: color,
            weight: ascii ? 700 : 400,
            wrap: true,
          ),
        ],
      ),
    );
  }

  Widget toc(List<String> titles, {bool inline = false}) {
    final open = inline ? state.contentsOpen : !state.contentsOpen;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        click(
          'On this page',
          Container(
            padding: EdgeInsets.symmetric(horizontal: brutal ? 16 : 0),
            height: brutal ? 56 : 22,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              spacing: 8,
              children: [
                if (ascii)
                  text(
                    open ? '[−]' : '[+]',
                    color: css.link,
                    weight: 700,
                    size: 14,
                  ),
                Flexible(
                  flex: 3,
                  child: text(
                    ascii || classic || brutal
                        ? 'On this page'
                        : 'ON THIS PAGE',
                    color: ascii ? accent : css.heading,
                    weight: 700,
                    size: ascii
                        ? 14
                        : brutal
                        ? 17
                        : 12,
                  ),
                ),
                if (ascii)
                  Expanded(
                    child: Container(
                      height: 1,
                      color: Color(css.link).withAlpha(140),
                    ),
                  ),
              ],
            ),
          ),
          state.toggleContents,
        ),
        if (open) ...[
          if (brutal) rule() else const SizedBox(height: 12),
          for (final (index, title) in titles.indexed)
            if (brutal)
              navItem(title, () => state.selectHeading(title))
            else
              click(
                title,
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 7,
                    children: [
                      if (ascii)
                        text(
                          title == (state.selectedHeading ?? titles.first)
                              ? '→'
                              : (index + 1).toString().padLeft(2, '0'),
                          size: 13,
                          color:
                              title == (state.selectedHeading ?? titles.first)
                              ? css.link
                              : css.tokens.mutedForeground,
                        ),
                      Expanded(
                        child: text(
                          title,
                          wrap: true,
                          size: 13,
                          height: 1.5,
                          color:
                              title == (state.selectedHeading ?? titles.first)
                              ? css.link
                              : ascii
                              ? css.tokens.mutedForeground
                              : css.navInk,
                        ),
                      ),
                    ],
                  ),
                ),
                () => state.selectHeading(title),
              ),
        ],
      ],
    );
  }

  Widget reader() {
    final page = state.page;
    final titles = [
      for (final node in articleNodes(page).whereType<md.Element>())
        if (node.tag == 'h2') node.textContent,
    ];
    final sequence = [
      if (!lexicon) _pages['jaspr']!,
      for (final group in _groups(lexicon)) ...group.pages,
    ];
    final index = sequence.indexOf(page);
    final inline = ascii && !showToc && titles.isNotEmpty;
    final articleWidth = available - tocWidth - gap;
    final padding = brutal ? math.max(padX, (articleWidth - 760) / 2) : padX;
    final maxText = ascii || classic || brutal
        ? double.infinity
        : lexicon
        ? 710.0
        : 606.0;
    final article = ArcaneScrollArea(
      key: Key(page.id),
      height: height,
      label: 'Article',
      scrollbarSize: 5,
      padding: EdgeInsets.fromLTRB(
        padding,
        padY,
        brutal
            ? padding
            : showToc && !ascii && !classic
            ? 0
            : padX,
        52,
      ),
      child: Container(
        child: Container(
          width: double.infinity,
          constraints: BoxConstraints(maxWidth: maxText),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (inline) ...[
                toc(titles, inline: true),
                const SizedBox(height: 18),
              ],
              if (page.id != 'lexicon' && page.id != 'jaspr') ...[
                crumbs(),
                SizedBox(height: classic ? 12 : 16),
              ],
              ScrollTargets(
                controller: state.targets,
                child: Article(
                  key: Key(page.id),
                  page: page,
                  open: state.open,
                  viewportWidth: width,
                ),
              ),
              const SizedBox(height: 36),
              Container(height: 1, color: Color(line)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 16,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  if (index > 0) navItemLink(sequence[index - 1], false),
                  if (index + 1 < sequence.length)
                    navItemLink(sequence[index + 1], true),
                  click(
                    state.saved.contains(page.id)
                        ? 'Unsave this article'
                        : 'Save this article',
                    icon(
                      state.saved.contains(page.id)
                          ? ArcaneIcon.bookmarkCheck
                          : ArcaneIcon.bookmark,
                    ),
                    state.bookmark,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return Container(
      color: Color(css.articleBackground),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: classic ? bevel(article) : article),
          if (tocWidth > 0)
            SizedBox(
              width: tocWidth + gap,
              child: showToc && titles.isNotEmpty
                  ? ArcaneScrollArea(
                      height: height,
                      padding: EdgeInsets.fromLTRB(
                        gap,
                        brutal ? 0 : padY,
                        ascii
                            ? 16
                            : brutal
                            ? 0
                            : 24,
                        20,
                      ),
                      child: toc(titles),
                    )
                  : null,
            ),
        ],
      ),
    );
  }

  Widget navItemLink(LexiconPage item, bool next) => click(
    item.title,
    text(
      next ? '${item.title} →' : '← ${item.title}',
      color: css.link,
      wrap: true,
    ),
    () => state.open(item),
    id: item.id,
  );
}
