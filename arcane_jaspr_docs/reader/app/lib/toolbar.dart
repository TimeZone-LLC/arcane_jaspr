part of 'app.dart';

extension _Toolbar on _Layout {
  Widget icon(IconData data, {int? ink}) => Icon.catalogue(
    data,
    size: IconSize.sm,
    tint: Color(ink ?? css.topbarInk),
  );

  // Win95 panels have opposite edges for raised and recessed surfaces.
  Widget bevel(Widget child, {bool inset = false, bool toolbar = false}) {
    final hi = Container(
      width: double.infinity,
      height: double.infinity,
      color: Color(night ? (toolbar ? 0xff8e8e8e : 0xff808080) : 0xffffffff),
    );
    final lo = Container(
      width: double.infinity,
      height: double.infinity,
      color: Color(
        toolbar
            ? (night ? 0xff1c1c1c : 0xff808080)
            : (night ? 0xff111111 : 0xff202020),
      ),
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
    !desktop && !classic ? 44 : css.searchHeight,
    (classic ? 18 : 20) * scale + (classic ? 4 : 0),
  );
  int get quiet =>
      ascii || classic || brutal ? css.topbarInk : css.tokens.mutedForeground;
  int get frameInk => css.controlBorder;
  double get controlShadow => night ? 2 : 3;
  bool get hasPalette =>
      !lexicon || state.styles.where((s) => s.id == state.style.id).length > 1;
  double get pickerGap => classic
      ? 3
      : brutal
      ? 8.8
      : ascii
      ? 4.8
      : 6;
  double get pickerInset => classic
      ? 2
      : ascii || compactToolbar
      ? 6
      : 12;
  double get arrowGap => classic
      ? 2
      : ascii
      ? 5
      : 8;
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
    final fill = active && nav && (classic || brutal)
        ? css.topbarActive
        : active && (classic || brutal)
        ? css.active
        : nav && !brutal || ascii || classic
        ? css.topbar
        : css.searchBackground;
    // Links, pickers, search and icon buttons share the theme’s row height.
    final height = controlHeight;
    final shadow = active && nav ? (night ? 3.0 : 5.0) : controlShadow;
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
      'ascii' => (73, 99),
      'minimalism' => (168, 153),
      'win95' => (night ? 117 : 112, 96),
      'neon' => (lexicon ? 158 : 156, 111),
      'neucomic' => (160, 99),
      'neubrutalism' => (lexicon ? 165 : 164, 140),
      _ => (lexicon ? 158 : 156, 129),
    };
    // At 1x, native text can round the 8.64px mono advance up to 9px.
    // Reserve a little space for the final glyph before the chevron gap.
    final content = ascii
        ? label.length * 9.0 + 3
        : label.length *
              (classic
                  ? 9.0
                  : minimal
                  ? 7.85
                  : 7.7);
    // The source shortens both selects before moving them to the drawer.
    // Keep enough room for longer names even with a compact arrow inset.
    final minimum = compactToolbar && !ascii
        ? (brutal && !palette ? 116 : 112)
        : (palette ? colors : theme);
    return math.max(
          minimum.toDouble(),
          content +
              2 * pickerInset +
              arrowGap +
              (ascii || classic ? 12 : 16) +
              (classic
                  ? 4
                  : ascii
                  ? 0
                  : 2 * stroke),
        ) *
        scale;
  }

  Widget picker(bool palette, {bool compact = false}) {
    final label = palette ? state.style.label : state.style.name;
    final color = ascii ? (palette ? css.link : accent) : quiet;
    return _target(
      click(
        palette ? 'Palette' : 'Reader theme',
        control(
          SizedBox(
            width: double.infinity,
            child: Row(
              spacing: arrowGap,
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
                    letterSpacing: ascii ? 0 : null,
                    weight: brutal
                        ? 800
                        : ascii || classic
                        ? 400
                        : 500,
                    family: minimal ? css.codeFont : null,
                  ),
                ),
                if (ascii)
                  asciiMark('⌄', color, size: compact ? 14 : 16)
                else
                  Icon.catalogue(
                    ArcaneIcon.chevronDown,
                    size: classic ? IconSize.xs : IconSize.sm,
                    tint: Color(color),
                  ),
              ],
            ),
          ),
          width: compact ? null : pickerWidth(palette),
          padding: compact ? math.min(6, pickerInset) : pickerInset,
        ),
        () => state.toggleMenu(palette),
        radius: css.navRadius,
      ),
      expanded: state.paletteMenu == palette,
    );
  }

  Widget drawerPickers() => LayoutBuilder(
    builder: (context, box) {
      final theme = picker(false, compact: true);
      if (!hasPalette) return theme;
      final colors = picker(true, compact: true);
      // Give both labels a full row when either would run into its arrow.
      if ((box.maxWidth - 8) / 2 <
          math.max(pickerWidth(false), pickerWidth(true))) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [theme, colors],
        );
      }
      return Row(
        spacing: 8,
        children: [
          Expanded(child: theme),
          Expanded(child: colors),
        ],
      );
    },
  );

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
    return CommandRegion(child: classic ? bevel(box) : box);
  }

  Widget searchEditor(bool focused, ValueChanged<bool> focus) => TextInput(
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
            ? _AsciiGlyph.prompt(this, focused)
            : classic
            ? classicSearchGlyph(16)
            : icon(ArcaneIcon.search, ink: quiet),
      ),
    ),
    onFocus: () => focus(true),
    onBlur: () => focus(false),
    onChanged: (value) {
      if (value.isNotEmpty && drawer && !state.current.browse) {
        state.toggleBrowse();
      }
      state.search(value);
    },
    onSubmitted: (query) {
      final match = book.search(query).firstOrNull;
      if (match != null) state.openRoute(_articleRoute(match));
    },
  );

  Widget searchField() {
    final input = Container(
      padding: EdgeInsets.only(
        right: ascii
            ? 9.63
            : classic
            ? 4
            : 12,
      ),
      height: controlHeight - (classic ? 4 : 0),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: Color(css.searchBackground),
        borderRadius: corner,
        border: ascii || classic
            ? null
            : Border(color: Color(frameInk), width: stroke),
        boxShadow: brutal && !comic
            ? [
                BoxShadow(
                  color: Color(line),
                  offsetX: controlShadow,
                  offsetY: controlShadow,
                ),
              ]
            : null,
      ),
      child: SizedBox(width: double.infinity, child: _ToolbarSearch(this)),
    );
    return classic ? bevel(input, inset: true) : input;
  }

  String get repository =>
      'https://github.com/TimeZone-LLC/arcane_${lexicon ? "lexicon" : "jaspr"}';

  Map<String, String> get siteLinks => {
    if (!lexicon) 'Ascii': 'jaspr/ascii',
    'Docs': lexicon ? _lexiconDocs : _start,
    if (!lexicon) 'Components': 'jaspr/docs/components/accordion',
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

  // Win95 paints a 24px Lucide glyph centered on a 16px slot. Keep the
  // larger paint out of the width calculation for its 22px beveled buttons.
  Widget actionIcon(IconData data, int ink) {
    if (!classic) return icon(data, ink: ink);
    return SizedBox(
      width: 16,
      height: 16,
      child: Stack(
        clipOverflow: false,
        children: [
          Positioned(
            left: -4,
            top: -4,
            width: 24,
            height: 24,
            child: Icon.catalogue(data, size: IconSize.lg, tint: Color(ink)),
          ),
        ],
      ),
    );
  }

  // Match the original font stack for symbols outside the bundled mono face.
  Widget asciiMark(
    String glyph,
    int ink, {
    double size = 16,
    double height = 1.6,
  }) {
    // ArcaneMono and Hack lack these three marks. Use the packaged icon
    // face on Flutter, where system fallback can leave an empty button.
    if (const bool.fromEnvironment('dart.library.ui')) {
      final fallback = switch (glyph) {
        '☼' => ArcaneIcon.sun,
        '☾' => ArcaneIcon.moon,
        'Ⅱ' => ArcaneIcon.pause,
        _ => null,
      };
      if (fallback != null) return icon(fallback, ink: ink);
    }
    final mark = Text(
      glyph,
      selectable: false,
      excludeSemantics: true,
      maxLines: 1,
      style: TextStyle(
        fontFamily: css.bodyFont,
        fontFamilyFallback: const [
          'Hack',
          'SFMono-Regular',
          'Consolas',
          'monospace',
        ],
        fontSize: size,
        fontWeight: FontWeight.w400,
        color: Color(ink),
        height: height,
      ),
    );
    return const bool.fromEnvironment('dart.library.ui')
        ? _region(readerMark, mark)
        : mark;
  }

  Widget classicFlag() => SizedBox(
    width: 16,
    height: 16,
    child: Stack(
      children: [
        for (final (x, y, w, ink) in [
          (2.0, 2.0, 5.0, 0xffff0000),
          (8.0, 2.0, 6.0, 0xff00a800),
          (2.0, 8.0, 5.0, night ? 0xff4a6cff : 0xff0000ff),
          (8.0, 8.0, 6.0, 0xffffff00),
        ])
          Positioned(
            left: x,
            top: y,
            width: w,
            height: 5,
            child: Container(
              width: double.infinity,
              height: double.infinity,
              color: Color(ink),
            ),
          ),
      ],
    ),
  );

  // Round the original framed brands up to a whole logical pixel. Reserving
  // extra space here can hide a wordmark that still fits beside the pickers.
  double get brandWidth =>
      (classic
          ? (night ? 131.0 : 141.0)
          : comic
          ? 166.0
          : brutal
          ? (lexicon ? 186.0 : 174.0)
          : ascii
          ? (lexicon ? 161.0 : 150.0)
          : lexicon
          ? 106.0
          : 94.0) *
      scale;

  Widget brandLabel(bool narrow) {
    final brand = lexicon ? 'Example Docs' : 'ArcaneJaspr';
    final home = lexicon ? 'lexicon' : 'jaspr';
    final ink = brutal ? css.activeInk : css.topbarInk;
    final brandFont = ascii || brutal && !comic
        ? css.headingFont
        : css.bodyFont;
    final logo = Row(
      spacing: classic || ascii && scaled <= 448
          ? 5
          : brutal
          ? 7.2
          : 8,
      mainAxisAlignment: narrow
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      children: [
        if (ascii)
          _AsciiGlyph.brand(this)
        else if (brutal)
          SizedBox(
            width: 26.4,
            child: Center(
              child: text(
                lexicon ? 'D' : 'A',
                decorative: true,
                color: ink,
                family: brandFont,
                weight: 900,
                size: !lexicon && compactToolbar ? 14 : 18.88,
                height: 1,
              ),
            ),
          )
        else if (classic)
          classicFlag(),
        if (!narrow || standard)
          Expanded(
            child: text(
              ascii ? brand.toUpperCase() : brand,
              decorative: true,
              family: brandFont,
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
              height: standard
                  ? (neon ? 1 : 1.25)
                  : ascii
                  ? 1.2
                  : 1,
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
    // Keep the spacer outside the link. The extra toolbar width must not
    // react to a pointer or become part of the keyboard focus rectangle.
    final width = narrow ? 44.0 : brandWidth;
    final framed = brutal || classic;
    return Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: width,
        height: controlHeight,
        child: click(
          brand,
          framed
              ? control(
                  SizedBox(width: double.infinity, child: logo),
                  width: width,
                  active: brutal,
                  padding: classic || narrow ? 3 : 8,
                )
              : Container(alignment: Alignment.centerLeft, child: logo),
          () => state.open(_pages[home]!),
          id: home,
        ),
      ),
    );
  }

  double get navGap => classic || ascii
      ? 2
      : brutal
      ? 8.8
      : neon
      ? 12
      : 20;

  // Use the measured link widths for both rendering and space allocation.
  // This keeps the bar stable while the bundled fonts load.
  Map<String, double> get linkWidths {
    final (art, docs, components, styling, git) = switch (css.id) {
      'ascii' => (55, 46, 97, 72, 63),
      'win95' => (50, 53, 107, 64, 70),
      'neucomic' => (61, 61, 113, 74, 75),
      'neubrutalism' => (65, 66, 117, 78, 79),
      // Flutter measures Lexicon's system sans-serif Docs label at 34.73px.
      _ when lexicon && const bool.fromEnvironment('dart.library.ui') => (
        31,
        36,
        82,
        44,
        48,
      ),
      _ => (31, 34, 82, 44, 48),
    };
    return {
      if (!lexicon) 'Ascii': art * scale,
      'Docs': docs * scale,
      if (!lexicon) 'Components': components * scale,
      if (!lexicon) 'Styling': styling * scale,
      if (lexicon) 'GitHub': git * scale,
    };
  }

  Widget siteNavigation(Map<String, double> widths) {
    Widget item(String name, String? id) {
      final active = id == state.current.id;
      final ink = active ? css.topbarActiveInk : quiet;
      final child = control(
        text(
          name,
          decorative: true,
          size: classic ? 16.5 : 14,
          weight: classic
              ? 400
              : brutal
              ? 800
              : ascii
              ? (active ? 700 : 400)
              : (active ? 600 : 500),
          color: ink,
          underline: active && ascii,
        ),
        width: widths[name],
        active: active,
        nav: true,
      );
      if (id == null) return github(child);
      final link = active && standard
          ? Stack(
              children: [
                child,
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 2,
                  child: Container(
                    width: double.infinity,
                    height: double.infinity,
                    color: Color(neon ? css.tokens.primary : ink),
                  ),
                ),
              ],
            )
          : child;
      return click(name, link, () => state.openRoute(id), id: id);
    }

    return Row(
      spacing: navGap,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final e in siteLinks.entries) item(e.key, e.value),
        if (lexicon) item('GitHub', null),
      ],
    );
  }

  double get toolbarGap => ascii && scaled <= 448
      ? 0.0
      : classic
      ? 3.0
      : brutal
      ? 8.8
      : neon && lexicon
      ? 14.0
      : 8.0;
  // Keep the wide touch targets in the compact Win95 title bar.
  double get toolbarButton => classic && compactToolbar ? 44 : controlHeight;
  double get toolbarPadding => classic
      ? 4.0
      : ascii
      ? (scaled < 600 ? 10.0 : 16.0)
      : brutal
      ? 20.0
      : neon && !lexicon || !desktop && !neon
      ? 12.0
      : 24.0;

  // The popup follows the triggering field when the palette, type scale or
  // available toolbar actions change. Keep the drawer popup on screen too.
  double menuRight(bool palette) {
    if (!toolbarPickers) {
      return math.max(
        12,
        width - math.min(width * .92, classic ? 240 : 352) + 12,
      );
    }
    final actions =
        2 * (toolbarButton + toolbarGap) +
        (ascii && !lexicon ? toolbarButton : 0);
    final nextPicker = !palette && hasPalette
        ? pickerWidth(true) + pickerGap
        : 0;
    return (classic ? 9 : toolbarPadding) + actions + nextPicker;
  }

  Widget toolbar() {
    final browse = state.current.browse;
    final gap = toolbarGap;
    final button = toolbarButton;
    final pad = toolbarPadding;
    final palette = hasPalette;
    final pickGap = pickerGap;
    final pickWidth = toolbarPickers
        ? pickerWidth(false) + (palette ? pickerWidth(true) + pickGap : 0)
        : 0.0;
    // Reserve the exact width of the links and controls before shortening
    // search. On narrow screens the flag or initial still links to home.
    final widths = linkWidths;
    final navWidth =
        widths.values.reduce((a, b) => a + b) + navGap * (widths.length - 1);
    final showGithub = (!ascii || toolbarPickers) && scaled >= 260;
    final buttonCount = 1 + (showGithub ? 1 : 0) + (drawer ? 1 : 0);
    final space =
        width -
        2 * (outer + (classic ? 9 : pad)) -
        pickWidth -
        buttonCount * button -
        (ascii && !lexicon ? toolbarButton : 0) -
        (buttonCount + (toolbarPickers ? 1 : 0) + (toolbarSearch ? 1 : 0)) *
            gap;
    final nav =
        scaled > (ascii ? 1152 : 1024) &&
        space - navWidth - gap >= (brutal ? 44 : brandWidth) + 124;
    final room = space - (nav ? navWidth + gap : 0);
    // The compact Jaspr header keeps the flag or initial as its Home link.
    // Themes without an emblem still need a visible wordmark.
    final compactMark = !lexicon && (classic || brutal) && compactToolbar;
    final narrow =
        compactMark ||
        (!standard &&
            room < brandWidth + (toolbarSearch ? 130 : 0) &&
            !(ascii && scaled <= 448 && room >= 128 * scale));
    final searchSpace = math.max(0.0, room - (narrow ? 44 : brandWidth));
    final desired = ascii
        ? (nav && scaled <= 1280 ? 323.0 : math.min(352.0, scaled * .33))
        : brutal
        ? css.searchWidth
        : scaled <= 1024
        ? 288.0
        : scaled <= 1280
        ? 320.0
        : 400.0;
    final searchWidth = math.min(desired, searchSpace);
    final searchGap = nav
        ? brutal
              ? 180.0
              : neon
              ? 11.2
              : standard
              ? 4.0
              : 0.0
        : 0.0;
    final row = Row(
      spacing: gap,
      children: [
        if (drawer)
          _target(
            click(
              browse ? 'Close navigation' : 'Browse docs',
              control(
                ascii
                    ? asciiMark(browse ? '[×]' : '[≡]', css.link)
                    : actionIcon(
                        browse ? ArcaneIcon.x : ArcaneIcon.panelLeft,
                        css.topbarInk,
                      ),
                width: button,
              ),
              state.toggleBrowse,
            ),
            expanded: browse,
          ),
        Expanded(child: brandLabel(narrow)),
        if (toolbarSearch)
          SizedBox(
            width: math.min(searchSpace, searchWidth + searchGap),
            child: Container(
              alignment: Alignment.centerLeft,
              child: SizedBox(width: searchWidth, child: searchField()),
            ),
          ),
        if (nav) siteNavigation(widths),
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
              if (state.systemReduced)
                control(asciiMark('·', css.tokens.warning), width: button)
              else
                click(
                  state.motionPaused ? 'Resume motion' : 'Pause motion',
                  control(
                    asciiMark(
                      state.motionPaused ? '▷' : 'Ⅱ',
                      css.tokens.warning,
                    ),
                    width: button,
                  ),
                  state.toggleMotion,
                ),
            click(
              night ? 'Light mode' : 'Dark mode',
              control(
                ascii
                    ? asciiMark(night ? '☼' : '☾', css.tokens.warning)
                    : actionIcon(
                        night ? ArcaneIcon.sun : ArcaneIcon.moon,
                        quiet,
                      ),
                width: button,
              ),
              () => state.persist(() => state.dark = !night),
            ),
          ],
        ),
        if (showGithub)
          github(
            control(
              ascii
                  ? asciiMark('<↗>', css.link)
                  : actionIcon(ArcaneIcon.github, quiet),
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
            padding: classic && desktop ? const EdgeInsets.only(top: 2) : null,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: classic ? 0 : pad),
              child: classic
                  ? bevel(
                      Container(
                        // The raised Win95 strip leaves 5px above and 3px
                        // below on desktop, with the controls centered in it.
                        height: top - (desktop ? 12 : 14),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        alignment: Alignment.centerLeft,
                        child: SizedBox(width: double.infinity, child: row),
                      ),
                      toolbar: true,
                    )
                  : row,
            ),
          ),
          if (!classic) rule(length: width - outer * 2),
        ],
      ),
    );
  }
}

class _ToolbarSearch extends StatefulWidget {
  const _ToolbarSearch(this.layout);
  final _Layout layout;

  @override
  State<_ToolbarSearch> createState() => _ToolbarSearchState();
}

class _ToolbarSearchState extends State<_ToolbarSearch> {
  bool focused = false;

  @override
  Widget build(BuildContext context) =>
      widget.layout.searchEditor(focused, (value) {
        if (mounted && focused != value) setState(() => focused = value);
      });
}

class _AsciiGlyph extends StatefulWidget {
  const _AsciiGlyph.brand(this.layout) : prompt = false, active = true;
  const _AsciiGlyph.prompt(this.layout, this.active) : prompt = true;
  final _Layout layout;
  final bool prompt, active;

  @override
  State<_AsciiGlyph> createState() => _AsciiGlyphState();
}

class _AsciiGlyphState extends State<_AsciiGlyph> {
  Timer? timer;
  int frame = 0;

  void sync() {
    if (context.isServer || context.theme.reducedMotion || !widget.active) {
      timer?.cancel();
      timer = null;
      frame = 0;
      return;
    }
    final interval = widget.prompt
        ? const Duration(microseconds: 237500)
        : const Duration(milliseconds: 500);
    timer ??= Timer.periodic(interval, (tick) {
      if (mounted) setState(() => frame = tick.tick);
    });
  }

  @override
  void didChangeDependencies() => sync();

  @override
  void didUpdateWidget(_AsciiGlyph previous) => sync();

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    if (widget.prompt) {
      final alpha = const [255, 159, 64, 159][frame % 4];
      return layout.text(
        '>_',
        decorative: true,
        color: Color(layout.css.link).withAlpha(alpha).value,
        size: 16,
        height: 1,
      );
    }
    final glyph = timer == null
        ? '✦'
        : const ['·', '·', '+', '+', '✦', '✧', '✦', '✦', '+', '+'][frame % 10];
    return SizedBox(
      width: 15,
      child: Center(
        child: layout.asciiMark(glyph, layout.css.link, size: 24, height: 1),
      ),
    );
  }
}
