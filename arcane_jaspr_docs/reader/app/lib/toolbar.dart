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

  Widget control(
    Widget child, {
    double? width,
    bool active = false,
    bool flat = false,
  }) {
    final frame = !ascii && !classic && (!flat || brutal);
    final fill = active && (classic || brutal)
        ? css.active
        : brutal
        ? css.sidebar
        : css.topbar;
    final inner = Container(
      height:
          math.max(css.searchHeight, 20 * bounds.textScale) -
          (classic && !flat ? 4 : 0),
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(
        horizontal: classic
            ? 2
            : ascii
            ? 3
            : brutal
            ? 7
            : 5,
      ),
      decoration: BoxDecoration(
        color: Color(fill),
        borderRadius: !flat && css.navRadius > 0 ? Radius.sm : Radius.none,
        border: frame ? Border(color: Color(line), width: stroke) : null,
        boxShadow: brutal && !comic
            ? [BoxShadow(color: Color(line), offsetX: 3, offsetY: 3)]
            : null,
      ),
      child: child,
    );
    return SizedBox(
      width: width,
      height: math.max(css.searchHeight, 20 * bounds.textScale),
      child: classic && !flat ? bevel(inner, inset: active) : inner,
    );
  }

  Widget picker(bool palette, {bool compact = false}) {
    final style = state.style;
    final label = palette ? style.label : style.name;
    final w = palette
        ? (ascii
              ? 96
              : classic
              ? 98
              : comic
              ? 100
              : brutal
              ? 136
              : 130)
        : (ascii
              ? math.max(66, label.length * 9.0 + 21)
              : classic
              ? 114
              : brutal
              ? 160
              : 156);
    return click(
      palette ? 'Palette' : 'Reader theme',
      control(
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: text(
                label,
                color: ascii ? (palette ? css.link : accent) : css.topbarInk,
                size: classic
                    ? 16
                    : ascii
                    ? 14
                    : 13,
                weight: brutal ? 800 : 400,
                family: css.id == 'minimalism' ? css.codeFont : null,
              ),
            ),
            if (ascii)
              text(
                classic ? '▾' : '⌄',
                color: ascii ? css.link : css.topbarInk,
                size: 13,
              )
            else
              icon(ArcaneIcon.chevronDown),
          ],
        ),
        width: compact ? null : w.toDouble() * bounds.textScale,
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
      height:
          math.max(css.searchHeight, 20 * bounds.textScale) - (classic ? 4 : 0),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: Color(css.searchBackground),
        borderRadius: css.navRadius > 0 ? Radius.sm : Radius.none,
        border: ascii || classic
            ? null
            : Border(color: Color(line), width: stroke),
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
            width: 30,
            height: classic ? 16 : 22,
            child: Center(
              child: ascii
                  ? text('>_', color: css.link, size: 16)
                  : icon(ArcaneIcon.search),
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

  Widget toolbar() {
    final browse = state.current.browse;
    final brand = lexicon ? 'Example Docs' : 'ArcaneJaspr';
    final home = lexicon ? 'lexicon' : 'jaspr';
    final nav = scaled >= 1100 && (scaled >= 1140 || !brutal);
    final mode = night ? 'Light mode' : 'Dark mode';
    final logo = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 6,
      children: [
        if (ascii)
          text('✦', color: css.link, size: 19)
        else if (brutal)
          text('A', color: css.activeInk, weight: 900, size: 19)
        else if (classic)
          icon(ArcaneIcon.appWindow, ink: css.link),
        Expanded(
          child: text(
            ascii ? brand.toUpperCase() : brand,
            family: ascii ? css.headingFont : css.bodyFont,
            size: ascii
                ? (desktop ? 18 : 14)
                : brutal
                ? 18
                : classic
                ? 17
                : 15,
            weight: ascii ? 400 : 700,
            color: brutal ? css.activeInk : css.topbarInk,
          ),
        ),
      ],
    );
    final row = Row(
      spacing: classic
          ? 3
          : ascii
          ? 5
          : brutal
          ? 9
          : 7,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (!desktop)
          click(
            browse ? 'Close navigation' : 'Browse docs',
            control(
              ascii
                  ? text(browse ? '[×]' : '[≡]', color: css.link, size: 16)
                  : icon(browse ? ArcaneIcon.x : ArcaneIcon.menu),
              width: 44,
              flat: true,
            ),
            state.toggleBrowse,
          ),
        Expanded(
          child: click(
            brand,
            Container(
              alignment: Alignment.centerLeft,
              child: (brutal || classic)
                  ? control(
                      logo,
                      width: math.min(170, scaled * .42),
                      active: brutal,
                    )
                  : logo,
            ),
            () => state.open(_pages[home]!),
            id: home,
          ),
        ),
        if (toolbarSearch)
          SizedBox(
            width: lexicon
                ? math.min(400, scaled * .3)
                : brutal
                ? math.min(215.0, math.max(120.0, scaled - 1010))
                : scaled >= 1360
                ? (ascii ? 352 : 400)
                : scaled < 1100
                ? 260
                : ascii
                ? 323
                : 320,
            child: searchField(),
          ),
        if (nav)
          for (final item in {
            if (!lexicon) 'Ascii': 'jaspr/ascii',
            'Docs': lexicon ? 'lexicon' : _start,
            if (!lexicon) 'Components': 'jaspr/docs/components-catalog',
            if (!lexicon) 'Styling': 'jaspr/styling',
          }.entries)
            click(
              item.key,
              control(
                text(
                  item.key,
                  size: classic ? 16 : 14,
                  weight: item.value == state.page.id || brutal ? 700 : 400,
                  color: item.value == state.page.id
                      ? (classic || brutal ? css.activeInk : accent)
                      : css.topbarInk,
                  underline: item.value == state.page.id && !classic && !brutal,
                ),
                flat: true,
                active: item.value == state.page.id,
                width:
                    (item.key.length * (brutal ? 8.5 : 8) +
                        (brutal ? 30 : 14)) *
                    bounds.textScale,
              ),
              () => state.open(_pages[item.value]!),
              id: item.value,
            ),
        if (toolbarPickers) ...[
          picker(false),
          if (!lexicon ||
              state.styles.where((s) => s.id == state.style.id).length > 1)
            picker(true),
        ],
        click(
          mode,
          control(
            icon(
              night ? ArcaneIcon.sun : ArcaneIcon.moon,
              ink: ascii ? css.link : null,
            ),
            width: classic ? 26 : 40,
          ),
          () => state.persist(() => state.dark = !night),
        ),
        if (toolbarPickers)
          Card(
            href:
                'https://github.com/TimeZone-LLC/arcane_${lexicon ? "lexicon" : "jaspr"}',
            isExternal: true,
            ariaLabel: 'GitHub',
            variant: CardVariant.ghost,
            border: false,
            padding: EdgeInsets.zero,
            child: control(
              ascii ? text('<↗>', color: css.link) : icon(ArcaneIcon.github),
              width: classic ? 26 : 40,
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
              padding: EdgeInsets.symmetric(
                horizontal: classic
                    ? 4
                    : desktop
                    ? (ascii ? 15 : 20)
                    : 10,
              ),
              child: classic ? bevel(row) : row,
            ),
          ),
          if (!classic) rule(length: width - outer * 2),
        ],
      ),
    );
  }
}
