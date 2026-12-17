part of 'app.dart';

extension _Toolbar on _Layout {
  Widget icon(IconData data, {int? ink}) => Icon.catalogue(
    data,
    size: IconSize.sm,
    tint: Color(ink ?? css.topbarInk),
  );

  // Win95 panels have opposite edges for raised and recessed surfaces.
  Widget bevel(Widget child, {bool inset = false}) {
    final hi = Container(
      width: double.infinity,
      height: double.infinity,
      color: Color(night ? 0xff808080 : 0xffffffff),
    );
    final lo = Container(
      width: double.infinity,
      height: double.infinity,
      color: Color(night ? 0xff111111 : 0xff202020),
    );
    return Stack(
      children: [
        Padding(padding: const EdgeInsets.all(2), child: child),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 1,
          child: inset ? lo : hi,
        ),
        Positioned(
          left: 0,
          bottom: 0,
          top: 0,
          width: 1,
          child: inset ? lo : hi,
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 1,
          child: inset ? hi : lo,
        ),
        Positioned(
          right: 0,
          bottom: 0,
          top: 0,
          width: 1,
          child: inset ? hi : lo,
        ),
      ],
    );
  }

  bool get minimal => css.id == 'minimalism';
  double get scale => bounds.textScale;
  double get controlHeight => math.max(
    !desktop && !brutal && !neon && !classic ? 44 : css.searchHeight,
    (classic ? 18 : 20) * scale + (classic ? 4 : 0),
  );
  int get quiet =>
      ascii || classic || brutal ? css.topbarInk : css.tokens.mutedForeground;
  int get frameInk => minimal
      ? Color(line).withAlpha(115).value
      : css.id == 'shadcn'
      ? Color(line).withAlpha(97).value
      : line;
  Radius get corner => comic || neon
      ? Radius.sm
      : css.id == 'shadcn'
      ? Radius.md
      : Radius.none;

  Widget control(
    Widget child, {
    double? width,
    bool active = false,
    bool nav = false,
    double padding = 0,
  }) {
    final frame = !ascii && !classic && (!nav || brutal);
    final fill = active && (classic || brutal)
        ? css.active
        : nav && !brutal || ascii || classic
        ? css.topbar
        : css.searchBackground;
    final height = nav ? math.max(44.0, controlHeight) : controlHeight;
    final shadow = active && nav ? 5.0 : 3.0;
    final inner = Container(
      height: height - (classic && !nav ? 4 : 0),
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: padding),
      decoration: BoxDecoration(
        color: Color(fill),
        borderRadius: frame ? corner : Radius.none,
        border: frame ? Border(color: Color(frameInk), width: stroke) : null,
        boxShadow: brutal && !comic
            ? [BoxShadow(color: Color(line), offsetX: shadow, offsetY: shadow)]
            : null,
      ),
      child: child,
    );
    return SizedBox(
      width: width,
      height: height,
      child: classic && !nav ? bevel(inner, inset: active) : inner,
    );
  }

  // Original stylesheet and palette select widths at desktop size. A long
  // selected palette can enlarge its field without losing its last word.
  double pickerWidth(bool palette) {
    final label = palette ? state.style.label : state.style.name;
    final (theme, colors) = switch (css.id) {
      'ascii' => (61, 95),
      'minimalism' => (168, 153),
      'win95' => (112, 96),
      'neon' => (lexicon ? 158 : 156, 111),
      'neucomic' => (160, 99),
      'neubrutalism' => (lexicon ? 165 : 164, 140),
      _ => (lexicon ? 158 : 156, 129),
    };
    final content =
        label.length *
        (classic
            ? 9.5
            : ascii
            ? 8.7
            : minimal
            ? 7.85
            : 7.7);
    return math.max(
          (palette ? colors : theme).toDouble(),
          content + (ascii || classic ? 17 : 40),
        ) *
        scale;
  }

  Widget picker(bool palette, {bool compact = false}) {
    final label = palette ? state.style.label : state.style.name;
    final color = ascii ? (palette ? css.link : accent) : quiet;
    return click(
      palette ? 'Palette' : 'Reader theme',
      control(
        Row(
          children: [
            Expanded(
              child: text(
                label,
                color: color,
                size: classic
                    ? 16.5
                    : ascii
                    ? 14.4
                    : 13,
                height: classic ? 1 : 1.25,
                weight: brutal
                    ? 800
                    : ascii || classic
                    ? 400
                    : 500,
                family: minimal ? css.codeFont : null,
              ),
            ),
            icon(ArcaneIcon.chevronDown, ink: color),
          ],
        ),
        width: compact ? null : pickerWidth(palette),
        padding: ascii
            ? 0
            : classic
            ? 2
            : compact
            ? 5
            : 10,
      ),
      () => state.toggleMenu(palette),
      radius: css.navRadius,
    );
  }

  Widget menu() {
    final palettes = state.paletteMenu!;
    final options = <String, OriginalStyle>{};
    for (final item in state.styles) {
      if (palettes && item.id != state.style.id) continue;
      options.putIfAbsent(palettes ? item.label : item.name, () => item);
    }
    final box = Container(
      decoration: BoxDecoration(
        color: Color(css.sidebar),
        border: Border(color: Color(line), width: stroke),
        borderRadius: css.navRadius > 0 ? Radius.sm : Radius.none,
        boxShadow: brutal && !comic
            ? [BoxShadow(color: Color(line), offsetX: 4, offsetY: 4)]
            : null,
      ),
      child: ArcaneScrollArea(
        label: palettes ? 'Palettes' : 'Stylesheets',
        maxHeight: math.max(1, height - 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final option in options.entries)
              navItem(
                option.key,
                () => state.choose(option.value),
                active: palettes
                    ? option.value == state.style
                    : option.value.id == state.style.id,
                menu: true,
              ),
          ],
        ),
      ),
    );
    return classic ? bevel(box) : box;
  }

  Widget searchField() {
    final input = Container(
      height: controlHeight - (classic ? 4 : 0),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: Color(css.searchBackground),
        borderRadius: corner,
        border: ascii || classic
            ? null
            : Border(color: Color(frameInk), width: stroke),
        boxShadow: brutal && !comic
            ? [BoxShadow(color: Color(line), offsetX: 3, offsetY: 3)]
            : null,
      ),
      child: SizedBox(
        width: double.infinity,
        child: TextInput(
          borderless: true,
          type: TextInputType.search,
          value: state.query,
          id: 'docs-search',
          name: 'Search docs',
          placeholder: 'Search docs...',
          fullWidth: true,
          size: classic ? ComponentSize.sm : ComponentSize.md,
          prefix: SizedBox(
            width: classic
                ? 16
                : ascii
                ? 30
                : brutal
                ? 26
                : 23,
            height: classic ? 16 : 22,
            child: Center(
              child: ascii
                  ? text('>_', color: css.tokens.mutedForeground, size: 16)
                  : icon(
                      ArcaneIcon.search,
                      ink: classic ? css.searchInk : css.tokens.mutedForeground,
                    ),
            ),
          ),
          onChanged: state.search,
          onSubmitted: (query) {
            final match = book.search(query).firstOrNull;
            if (match != null) state.open(match);
          },
        ),
      ),
    );
    return classic ? bevel(input, inset: true) : input;
  }

  String get repository =>
      'https://github.com/TimeZone-LLC/arcane_${lexicon ? "lexicon" : "jaspr"}';

  Map<String, String> get siteLinks => {
    if (!lexicon) 'Ascii': 'jaspr/ascii',
    'Docs': lexicon ? 'lexicon' : _start,
    if (!lexicon) 'Components': 'jaspr/docs/components-catalog',
    if (!lexicon) 'Styling': 'jaspr/styling',
  };

  Widget github(Widget child) => Card(
    href: repository,
    isExternal: true,
    ariaLabel: 'GitHub',
    variant: CardVariant.ghost,
    border: false,
    padding: EdgeInsets.zero,
    child: child,
  );

  List<Widget> toolbarLinks() => [
    for (final item in siteLinks.entries)
      navItem(
        item.key,
        () => state.open(_pages[item.value]!),
        id: item.value,
        active: item.value == state.page.id,
      ),
    if (ascii && !toolbarPickers)
      github(
        Padding(
          padding: const EdgeInsets.all(12),
          child: text('GitHub', color: css.link),
        ),
      ),
  ];

  Widget brandLabel(bool narrow) {
    final brand = lexicon ? 'Example Docs' : 'ArcaneJaspr';
    final home = lexicon ? 'lexicon' : 'jaspr';
    final ink = brutal ? css.activeInk : css.topbarInk;
    final logo = Row(
      spacing: classic ? 5 : 8,
      children: [
        if (ascii)
          text('·', color: css.link, size: 24, height: 1)
        else if (brutal)
          SizedBox(
            width: 26,
            child: Center(
              child: text('A', color: ink, weight: 900, size: 18.88, height: 1),
            ),
          )
        else if (classic)
          icon(ArcaneIcon.appWindow, ink: css.link),
        if (!narrow || (!classic && !brutal))
          Expanded(
            child: text(
              ascii ? brand.toUpperCase() : brand,
              family: ascii || brutal && !comic
                  ? css.headingFont
                  : css.bodyFont,
              size: ascii
                  ? (desktop
                        ? 17.92
                        : scaled < 600
                        ? 14.4
                        : 16)
                  : brutal
                  ? 18.88
                  : classic
                  ? 16.5
                  : 14,
              height: classic || brutal ? 1 : 1.2,
              weight: ascii
                  ? 400
                  : brutal
                  ? 900
                  : classic
                  ? 700
                  : 600,
              color: ink,
            ),
          ),
      ],
    );
    return click(
      brand,
      Container(
        alignment: Alignment.centerLeft,
        child: brutal || classic
            ? control(
                logo,
                width: narrow
                    ? 44
                    : (classic
                              ? 144.0
                              : comic
                              ? 165.0
                              : lexicon
                              ? 185.0
                              : 173.0) *
                          scale,
                active: brutal,
                padding: classic
                    ? 3
                    : narrow
                    ? 3
                    : 8,
              )
            : logo,
      ),
      () => state.open(_pages[home]!),
      id: home,
    );
  }

  Widget siteNavigation() {
    final gap = classic || ascii
        ? 2.0
        : brutal
        ? 8.8
        : neon
        ? 12.0
        : 20.0;
    // Bound each link to the source's measured text and padding. Platform
    // fallback fonts can be wider while the bundled typeface is loading.
    final widths = switch (css.id) {
      'ascii' => const [55, 46, 97, 72, 63],
      'win95' => const [50, 52, 104, 61, 70],
      'neucomic' => const [61, 61, 113, 74, 75],
      'neubrutalism' => const [65, 66, 117, 78, 79],
      _ => const [34, 36, 87, 47, 48],
    };
    Widget item(String name, String? id) {
      final index = const [
        'Ascii',
        'Docs',
        'Components',
        'Styling',
        'GitHub',
      ].indexOf(name);
      final active = id == state.page.id;
      final ink = active ? (ascii ? accent : css.activeInk) : quiet;
      final child = control(
        text(
          name,
          size: classic ? 16.5 : 14,
          weight: classic
              ? 400
              : brutal
              ? 800
              : ascii
              ? (active ? 700 : 400)
              : (active ? 600 : 500),
          color: ink,
          underline: active && !classic && !brutal && !neon,
        ),
        width: widths[index] * scale,
        active: active,
        nav: true,
      );
      return id == null
          ? github(child)
          : click(name, child, () => state.open(_pages[id]!), id: id);
    }

    return Row(
      spacing: gap,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final e in siteLinks.entries) item(e.key, e.value),
        if (lexicon) item('GitHub', null),
      ],
    );
  }

  Widget toolbar() {
    final browse = state.current.browse;
    final compact = scaled < 600;
    final gap = classic
        ? 3.0
        : brutal
        ? 8.8
        : neon && lexicon
        ? 14.0
        : 8.0;
    final button = compact
        ? 44.0
        : classic
        ? 22.0
        : brutal
        ? 39.0
        : neon || ascii
        ? 40.0
        : !desktop
        ? 44.0
        : 36.0;
    final pad = classic
        ? 4.0
        : ascii
        ? (compact ? 10.0 : 16.0)
        : brutal
        ? 20.0
        : neon && !lexicon || !desktop && !neon
        ? 12.0
        : 24.0;
    final palette =
        !lexicon ||
        state.styles.where((s) => s.id == state.style.id).length > 1;
    final pickGap = classic
        ? 3.0
        : ascii
        ? 0.0
        : brutal
        ? 8.8
        : 6.0;
    final pickWidth = toolbarPickers
        ? pickerWidth(false) + (palette ? pickerWidth(true) + pickGap : 0)
        : 0.0;
    // Keep the original breakpoints, but reserve a readable brand and search
    // before showing the inline navigation. Narrow layouts use the drawer.
    final room =
        width -
        2 * (outer + pad) -
        pickWidth -
        2 * button -
        (ascii && !lexicon ? 44 : 0) -
        (brutal
                ? 195
                : classic || ascii
                ? 165
                : 115) *
            scale -
        6 * gap;
    final navWidth =
        (lexicon
            ? (brutal ? 155.0 : 112.0)
            : brutal
            ? 360.0
            : ascii || classic
            ? 280.0
            : 255.0) *
        scale;
    final nav = scaled > (ascii ? 1120 : 1024) && room > navWidth + 150;
    final desired = ascii
        ? math.min(352.0, scaled * .33)
        : brutal
        ? css.searchWidth
        : scaled <= 1024
        ? 288.0
        : scaled <= 1280
        ? 320.0
        : 400.0;
    final searchWidth = math.max(
      100.0,
      math.min(desired, room - (nav ? navWidth : 0)),
    );
    final row = Row(
      spacing: gap,
      children: [
        if (!desktop)
          click(
            browse ? 'Close navigation' : 'Browse docs',
            control(
              ascii
                  ? text(browse ? '[×]' : '[≡]', color: css.link, size: 16)
                  : icon(browse ? ArcaneIcon.x : ArcaneIcon.menu, ink: quiet),
              width: button,
            ),
            state.toggleBrowse,
          ),
        Expanded(child: brandLabel(scaled < (brutal ? 390 : 335))),
        if (toolbarSearch)
          SizedBox(
            width:
                searchWidth +
                (brutal && nav
                    ? math.min(
                        180.0,
                        math.max(0.0, room - navWidth - searchWidth),
                      )
                    : 0),
            child: Container(
              alignment: Alignment.centerLeft,
              child: SizedBox(width: searchWidth, child: searchField()),
            ),
          ),
        if (nav) siteNavigation(),
        if (toolbarPickers)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: pickGap,
            children: [picker(false), if (palette) picker(true)],
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (ascii && !lexicon)
              click(
                state.motionPaused ? 'Resume motion' : 'Pause motion',
                control(
                  icon(
                    state.motionPaused ? ArcaneIcon.play : ArcaneIcon.pause,
                    ink: css.tokens.warning,
                  ),
                  width: 44,
                ),
                state.toggleMotion,
              ),
            click(
              night ? 'Light mode' : 'Dark mode',
              control(
                icon(
                  night ? ArcaneIcon.sun : ArcaneIcon.moon,
                  ink: ascii ? css.tokens.warning : quiet,
                ),
                width: button,
              ),
              () => state.persist(() => state.dark = !night),
            ),
          ],
        ),
        if ((!ascii || toolbarPickers) && scaled >= 260)
          github(
            control(
              ascii
                  ? text('<↗>', color: css.link, size: 16)
                  : icon(ArcaneIcon.github, ink: quiet),
              width: button,
            ),
          ),
      ],
    );
    return Container(
      height: top,
      color: Color(css.topbar),
      padding: EdgeInsets.symmetric(horizontal: classic ? 5 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: top - (classic ? 0 : stroke),
            alignment: Alignment.center,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: classic ? 0 : pad),
              child: classic
                  ? bevel(Padding(padding: const EdgeInsets.all(2), child: row))
                  : row,
            ),
          ),
          if (!classic) rule(length: width - outer * 2),
        ],
      ),
    );
  }
}
