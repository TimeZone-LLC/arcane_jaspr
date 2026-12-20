import 'dart:math' as math;

import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_lexicon_core/arcane_lexicon_core.dart';
import 'package:arcane_ui/arcane_ui.dart';

// The browser stretches both grid columns to the taller of their contents.
// Native hosts retain the same widgets in a row with intrinsic heights.
const landingPath =
    Slot<
      ({
        Widget heading,
        List<Widget> items,
        double columnGap,
        double rowGap,
        Color edge,
      })
    >('reader.landing-path');

// Scope the browser's link decoration to the original landing sections.
const landingSections = Slot<Widget>('reader.landing-sections');

/// The shared documentation sections from content/Landing/index.md.
class JasprLanding extends StatelessWidget {
  final ValueChanged<LexiconPage> open;
  final double? viewportWidth;
  const JasprLanding({required this.open, this.viewportWidth, super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => _Landing(
      originalChrome(context.theme),
      bounds.maxWidth,
      math.max(1, bounds.textScale),
      (viewportWidth ?? bounds.maxWidth) / math.max(1, bounds.textScale),
      open,
    ).build(),
  );
}

class _Landing {
  final OriginalChrome style;
  final double availableWidth, textScale, viewport;
  final ValueChanged<LexiconPage> open;
  const _Landing(
    this.style,
    this.availableWidth,
    this.textScale,
    this.viewport,
    this.open,
  );

  ThemePalette get colors => style.tokens;
  bool get ascii => style.id == 'ascii';
  bool get windows => style.id == 'win95';
  bool get comic => style.id == 'neucomic';
  bool get print => comic || style.id == 'neubrutalism';
  bool get modern => style.id == 'neon' || style.id == 'shadcn';
  // Match the original 68rem article panel. The Win95 document window
  // instead fills the entire client area beside its navigation rail.
  double get maxWidth => windows
      ? double.infinity
      : modern
      ? 1088
      : 1280;
  double get width => math.min(availableWidth, maxWidth) / textScale;
  bool get darkPrint => print && colors.isDark;
  bool get neon => style.id == 'neon';
  // The other two families append the guide to their own artwork pages.
  bool get shared => windows || print || modern;
  bool get compact => (shared ? viewport : width) <= 700;
  bool get split => shared ? viewport > 1100 && width >= 680 : width >= 790;
  double get frameWidth => comic
      ? 1
      : print
      ? 3
      : 0;
  double get heroPadding => windows || compact ? 16 : 48;
  double get horizontal => compact && !windows ? 0 : heroPadding;
  double get heroWidth => width - 2 * (horizontal + frameWidth);
  double get gridGap => windows
      ? 12
      : neon
      ? (viewport * .026).clamp(23.2, 35.2)
      : darkPrint
      ? (viewport * .024).clamp(23.2, 32.0)
      : (viewport * .02).clamp(20.0, print ? 28.0 : 28.8);
  double get bandPadding => windows
      ? 16
      : print
      ? (viewport * .022).clamp(24.0, 32.0)
      : (viewport * .024).clamp(neon ? 26.4 : 24.0, neon ? 38.4 : 36.0);
  double get bandGap => windows
      ? 16
      : neon
      ? (viewport * .028).clamp(25.6, 37.6)
      : darkPrint
      ? (viewport * .028).clamp(24.0, 34.4)
      : (viewport * .024).clamp(23.2, print ? 34.4 : 35.2);
  double get line => style.bodyLineHeight / style.bodySize;
  double get resourcePadding => shared
      ? (viewport * .018).clamp(19.2, 25.6)
      : compact
      ? 19.2
      : 25.6;
  int get ink => colors.foreground;
  int get muted => print || windows ? ink : colors.mutedForeground;
  double get inset => width < 360 ? 10 : 16;
  double get gap => windows
      ? 16
      : neon || darkPrint
      ? 21.6
      : shared
      ? 20
      : 24;

  Widget build() {
    final content = sections();
    return shared
        ? PlatformSlot(landingSections, content, fallback: content)
        : content;
  }

  Widget sections() => Center(
    child: Container(
      width: double.infinity,
      constraints: BoxConstraints(maxWidth: maxWidth),
      // The existing article gutters leave room for the printed shadows.
      child: Collection(
        gap: 0,
        children: [
          hero(),
          SizedBox(height: gap),
          resources(),
          SizedBox(
            height: windows
                ? 16
                : neon
                ? 26.4
                : 24,
          ),
          recommended(),
        ],
      ),
    ),
  );

  Text text(
    String value, {
    double size = 16,
    FontWeight weight = FontWeight.w400,
    double height = 1.5,
    int? color,
    int? background,
    TextRole role = TextRole.inline,
    bool link = false,
    bool feedback = false,
    bool uppercase = false,
  }) {
    final heading = role == TextRole.title || role == TextRole.section;
    return Text(
      value,
      role: role,
      selectable: !link,
      transform: uppercase ? TextTransform.uppercase : null,
      style: TextStyle(
        fontFamily: role == TextRole.title && style.id == 'neubrutalism'
            ? 'Syne'
            : role == TextRole.section
            ? style.h2Font
            : heading
            ? style.headingFont
            : role == TextRole.code
            ? style.codeFont
            : style.bodyFont,
        // ArcaneCells has capitals and digits only. The original sheet
        // draws punctuation using the same monospace face as body text.
        fontFamilyFallback: ascii && role == TextRole.title
            ? [style.bodyFont, 'Hack', 'monospace']
            : null,
        fontWeight: weight,
        fontSize: size,
        color: Color(color ?? ink),
        backgroundColor: background == null ? null : Color(background),
        decoration: link && (print || feedback)
            ? TextDecoration.underline
            : null,
        decorationColor: print && feedback ? Color(style.controlBorder) : null,
        letterSpacing: role == TextRole.section
            ? style.h2Spacing * (print ? size / style.h2Size : 1)
            : role == TextRole.title
            ? style.titleSpacing * size / style.titleSize
            : 0,
        height: height,
      ),
    );
  }

  Widget rule() => Container(height: 1, color: Color(colors.border));

  // The two original grids collapse at the same breakpoint. Use the actual
  // article width so a persistent navigation rail never squeezes a column.
  Widget pair(Widget first, Widget second, {bool reverse = false}) {
    final spacing = reverse && shared ? bandGap : 24.0;
    if (!split) return Collection(gap: spacing, children: [first, second]);
    // The spotlight column has an 18rem minimum in the original grid.
    final fixedTerminal =
        shared && !reverse && (heroWidth - spacing) * .45 < 288;
    return Row(
      spacing: spacing,
      crossAxisAlignment: (reverse && shared) || windows
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Expanded(flex: reverse ? 9 : 11, child: first),
        if (fixedTerminal)
          SizedBox(width: 288, child: second)
        else
          Expanded(flex: reverse ? 11 : 9, child: second),
      ],
    );
  }

  Widget frame(
    Widget child, {
    int? fill,
    bool small = false,
    bool flush = false,
  }) {
    if (windows) {
      final light = colors.isDark ? 0xff8e8e8e : 0xffffffff;
      final deep = colors.isDark ? 0xff1c1c1c : 0xff808080;
      // Win95 uses inset shadows. The step numbers sit flush against the
      // outer edge, while other panels reserve space inside their bevel.
      List<Widget> bevel(double inset, int hi, int lo) => [
        Positioned(
          top: inset,
          left: inset,
          right: inset + 1,
          height: 1,
          child: Container(color: Color(hi)),
        ),
        Positioned(
          top: inset,
          bottom: inset + 1,
          left: inset,
          width: 1,
          child: Container(color: Color(hi)),
        ),
        Positioned(
          bottom: inset,
          left: inset,
          right: inset,
          height: 1,
          child: Container(color: Color(lo)),
        ),
        Positioned(
          top: inset,
          bottom: inset,
          right: inset,
          width: 1,
          child: Container(color: Color(lo)),
        ),
      ];
      return Stack(
        children: [
          Container(
            padding: small || flush ? EdgeInsets.zero : const EdgeInsets.all(3),
            color: Color(fill ?? colors.card),
            child: child,
          ),
          ...bevel(0, light, small ? deep : 0xff000000),
          if (!small)
            ...bevel(1, colors.isDark ? 0xff646464 : 0xffdfdfdf, deep),
        ],
      );
    }
    if (!print) {
      return fill == null ? child : Container(color: Color(fill), child: child);
    }
    // Both illustrated styles draw the perimeter and hard shadow with
    // the control ink, independently of the article divider color.
    final offset = colors.isDark ? (small ? 2.56 : 4.8) : (small ? 4.0 : 8.8);
    return Container(
      decoration: BoxDecoration(
        color: Color(fill ?? colors.card),
        border: Border.all(
          color: Color(style.controlBorder),
          width: comic ? 1 : 3,
        ),
        borderRadius: comic ? (small ? Radius.md : Radius.xs) : Radius.none,
        boxShadow: [
          BoxShadow(
            color: Color(style.controlBorder),
            offsetX: offset,
            offsetY: offset,
          ),
        ],
      ),
      child: child,
    );
  }

  Widget kicker(String value) {
    final label = text(
      value,
      uppercase: !windows,
      size: 12.8,
      height: 1,
      weight: FontWeight.w800,
    );
    if (!print && !windows) return label;
    return Align(
      alignment: Alignment.centerLeft,
      child: frame(
        Collection(fillWidth: false, gap: 0, children: [label]),
        small: true,
      ),
    );
  }

  Widget link(String label, String path, {bool? primary}) {
    final page = book.pages.firstWhere((page) => page.id == 'jaspr/$path');
    final action = primary != null;
    if (windows && action) {
      // Both Win95 links use the same raised face and inset press state.
      return Button.secondary(
        size: ButtonSize.lg,
        label: label,
        href: '#/${page.id}',
        onNavigate: (_) => open(page),
      );
    }
    final color = ascii
        ? colors.primary
        : action
        ? (primary ? colors.primaryForeground : ink)
        : print
        ? ink
        : style.link;
    // The landing links keep their geometry on hover and press. Only the
    // light printed sheets recolor the secondary action on hover.
    Widget face(bool feedback) {
      final caption = text(
        action && ascii ? '[ $label ]' : label,
        size: action
            ? 15.2
            : windows
            ? 24
            : 16,
        height: action ? 1 : line,
        weight: print ? FontWeight.w700 : FontWeight.w800,
        color: color,
        background: !action && print && feedback ? colors.primary : null,
        link: true,
        feedback: feedback,
      );
      if (!action) return caption;
      final fill = primary || (print && !darkPrint && feedback)
          ? colors.primary
          : colors.card;
      final child = Container(
        constraints: BoxConstraints(minHeight: print ? (comic ? 42 : 38) : 44),
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 0),
        decoration: BoxDecoration(
          color: ascii ? null : Color(fill),
          border: ascii || print || windows
              ? null
              : Border.all(color: Color(colors.border)),
        ),
        child: caption,
      );
      return frame(child, fill: ascii ? null : fill, small: true);
    }

    return Card(
      variant: CardVariant.ghost,
      border: false,
      borderRadius: 0,
      padding: EdgeInsets.zero,
      ariaLabel: label,
      href: '#/${page.id}',
      onNavigate: (_) => open(page),
      feedbackChild: shared ? () => face(true) : null,
      child: face(false),
    );
  }

  Widget hero() {
    final available = split
        ? math.min((heroWidth - 24) * .55, heroWidth - 24 - 288)
        : heroWidth;
    // The original display face is wider than the column at some sizes.
    // Keep the word visible next to the terminal, including at 320px.
    // The Ascii title spans 12ch at 0.6em per cell.
    final preferred = ascii
        ? (compact ? 25.6 : 38.88)
        : print
        ? (viewport * .07).clamp(40.0, 72.0)
        : 36.0;
    // Allow the longest word to fit without leaving a letter or a full
    // stop on its own line in the narrower reader column.
    final titleEm = switch (style.id) {
      'neubrutalism' => 13.0,
      'neucomic' => 5.8,
      'ascii' => 7.2,
      'minimalism' => 7.0,
      // The display face needs 279px for “documentation.” at 36px.
      'shadcn' || 'neon' => 7.77,
      _ => 8.0,
    };
    final size = math.min(preferred, math.max(16.0, available / titleEm));
    final title = text(
      'Arcane Jaspr documentation.',
      role: TextRole.title,
      size: size,
      weight: comic || ascii
          ? FontWeight.w400
          : print
          ? FontWeight.w800
          : style.id == 'minimalism'
          ? FontWeight.w500
          : FontWeight.w600,
      height: print
          ? .94
          : ascii
          ? 1.3
          : 1.25,
      uppercase: ascii,
      color: style.heading,
    );
    final copy = Collection(
      gap: 19.2,
      children: [
        kicker('Arcane Lexicon'),
        Container(
          constraints: BoxConstraints(
            // Bangers needs the same two-line measure on tablets as on
            // phones. The small allowance keeps the final period attached.
            maxWidth: print && !comic
                ? available.clamp(1.0, double.infinity)
                : size * titleEm,
          ),
          margin: EdgeInsets.only(bottom: print ? 24 : 16),
          child: title,
        ),
        Container(
          constraints: shared ? const BoxConstraints(maxWidth: 608) : null,
          // The action row has a .35rem top margin in addition to the
          // paragraph's 1rem bottom margin.
          padding: EdgeInsets.only(bottom: shared ? 21.6 : 16),
          child: text(
            'Start with the authoring model, open the component catalog, or follow the styling system from tokens to finished pages.',
            size: windows
                ? 24
                : compact
                ? 16
                : 18,
            color: style.body,
            height: windows ? 1.5 : 1.65,
          ),
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            link('Explore Ascii', 'ascii', primary: true),
            link(
              'Browse Components',
              'docs/components-catalog',
              primary: false,
            ),
          ],
        ),
      ],
    );
    return frame(
      Container(
        constraints: BoxConstraints(
          minHeight: split ? (windows ? 442 : 448) : 0,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: windows ? 13 : horizontal,
          vertical: windows ? 13 : heroPadding,
        ),
        child: pair(
          windows && split
              ? Container(
                  constraints: const BoxConstraints(minHeight: 416),
                  alignment: Alignment.centerLeft,
                  child: copy,
                )
              : copy,
          shared
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: terminal(),
                )
              : terminal(),
        ),
      ),
      fill: style.id == 'shadcn' ? colors.card : null,
    );
  }

  Widget terminal() {
    final caption = windows
        ? Container(
            color: Color(colors.primary),
            padding: const EdgeInsets.fromLTRB(4, 3, 4, 4),
            child: Row(
              spacing: 3,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                for (final glyph in ['_', '□', '×'])
                  frame(
                    SizedBox(
                      width: 10,
                      height: 8,
                      child: Center(
                        child: text(
                          glyph,
                          size: 8,
                          height: 1,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          )
        : Padding(
            padding: const EdgeInsets.all(12),
            child: ascii
                ? Row(
                    spacing: 6,
                    children: [
                      for (final color in [
                        colors.destructive,
                        colors.warning,
                        colors.success,
                      ])
                        text('●', size: 12, height: 1, color: color),
                    ],
                  )
                : const SizedBox.shrink(),
          );
    Widget entry(String label, String value) {
      final foreground = print && !colors.isDark ? 0xffffffff : ink;
      return Container(
        padding: const EdgeInsets.all(15.2),
        decoration: print
            ? BoxDecoration(
                color: Color(colors.isDark ? 0xff080808 : 0xff1a1a1a),
                borderRadius: comic ? Radius.xs : Radius.none,
                border: Border.all(
                  color: Color(style.controlBorder),
                  width: comic ? 1 : 2,
                ),
              )
            : windows
            ? BoxDecoration(
                color: Color(colors.isDark ? 0xff242424 : 0xffffffff),
              )
            : null,
        child: Collection(
          gap: 7.2,
          children: [
            text(
              label,
              uppercase: true,
              size: 11.52,
              height: line,
              weight: FontWeight.w800,
              color: modern ? muted : foreground,
            ),
            text(
              value,
              role: TextRole.code,
              color: foreground,
              size: 14.4,
              height: 1.35,
            ),
          ],
        ),
      );
    }

    // The rule belongs to its row, so it must not add an extra grid gap.
    Widget row(String label, String value) {
      final content = entry(label, value);
      return modern ? Collection(gap: 0, children: [content, rule()]) : content;
    }

    return frame(
      Collection(
        gap: 0,
        children: [
          if (modern || style.id == 'minimalism') rule(),
          caption,
          if (!windows) rule(),
          Padding(
            padding: EdgeInsets.all(
              shared ? (viewport * .018).clamp(16.0, 20.0) : 20,
            ),
            child: Collection(
              gap: windows
                  ? 12
                  : print
                  ? 15.2
                  : 16,
              children: [
                row('Author', 'Write Markdown once.'),
                row(
                  'Render',
                  'Lexicon owns nav, search, TOC, demos, and routing.',
                ),
                row(
                  'Theme',
                  'Ascii, Minimalism, Shadcn, Neon, NeuComic, Neubrutalism, and Windows 95 share one component API.',
                ),
              ],
            ),
          ),
          if (modern || style.id == 'minimalism') rule(),
        ],
      ),
    );
  }

  Widget sectionHeading(String title, {int? color}) {
    final size = print ? (viewport * .04).clamp(32.0, 56.0) : style.h2Size;
    final label = text(
      title,
      role: TextRole.section,
      size: size,
      weight: FontWeight.values[style.h2Weight ~/ 100 - 1],
      height: style.h2LineHeight / style.h2Size,
      color: color,
    );
    return Padding(
      padding: EdgeInsets.only(top: print ? 36 : 32, bottom: 16),
      child: shared
          ? Collection(
              gap: 0,
              children: [
                label,
                const SizedBox(height: 8),
                Container(
                  height: style.h2BorderWidth,
                  color: Color(style.h2Border),
                ),
              ],
            )
          : label,
    );
  }

  Widget resources() {
    Widget resource(
      String title,
      String description,
      String label,
      String path,
    ) {
      final content = frame(
        Padding(
          padding: EdgeInsets.all(resourcePadding - (windows ? 3 : 0)),
          child: Collection(
            gap: 16,
            children: [
              if (ascii) text('✦', color: colors.secondaryForeground),
              sectionHeading(ascii ? '## $title' : title),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: text(
                  description,
                  size: style.bodySize,
                  color: style.body,
                  height: windows ? 1.5 : 1.55,
                ),
              ),
              Align(alignment: Alignment.centerLeft, child: link(label, path)),
            ],
          ),
        ),
      );
      if (windows || print || ascii) return content;
      final hover = switch (style.id) {
        'neon' => colors.primary,
        'shadcn' => PaletteGenerator.blendColors(
          colors.primary,
          colors.border,
          .42,
        ),
        _ => colors.border,
      };
      return _ResourceRow(content: content, edge: colors.border, hover: hover);
    }

    final rows = Collection(
      gap: shared ? gridGap : 0,
      children: [
        resource(
          'Build from widgets',
          'Use the Flutter-shaped Arcane Jaspr surface for layout, state, forms, and interactive documentation examples.',
          'Read the introduction',
          'docs',
        ),
        resource(
          'Style through systems',
          'Keep app code neutral while each stylesheet owns density, color, radius, borders, and component behavior.',
          'Open styling concepts',
          'docs/concepts/styling',
        ),
        resource(
          'Ship themed docs',
          'Use Lexicon content, rich markdown, and generated navigation to publish docs that do not feel like a file browser.',
          'Open theming concepts',
          'docs/concepts/theming',
        ),
      ],
    );
    if (ascii) return rows;
    return Collection(
      gap: 0,
      children: [
        rule(),
        if (darkPrint)
          Padding(
            padding: const EdgeInsets.only(right: 7.2, bottom: 8.8),
            child: rows,
          )
        else
          rows,
      ],
    );
  }

  Widget recommended() {
    final accent = style.id == 'neubrutalism' && !colors.isDark;
    final background = accent
        ? PaletteGenerator.blendColors(colors.primary, 0xffffffff, .72)
        : style.id == 'neubrutalism'
        ? colors.muted
        : null;
    final heading = Collection(
      gap: shared ? 0 : 12,
      children: [
        kicker('Recommended path'),
        if (shared)
          sectionHeading(
            'Start with the surface, then tune the renderer.',
            color: accent ? colors.primaryForeground : ink,
          )
        else
          text(
            'Start with the surface, then tune the renderer.',
            role: TextRole.section,
            size: compact ? 25 : 32,
            height: 1.05,
            weight: FontWeight.w900,
            color: accent ? colors.primaryForeground : ink,
          ),
      ],
    );
    Widget step(int index, String title, String description) {
      // The numbered badges are 2.1rem squares, including the printed
      // borders. Win95 uses an inset bevel, so the full area is available.
      final side = 33.6 - 2 * frameWidth;
      final digit = text(
        ascii ? '0$index' : '$index',
        size: windows ? 24 : 16,
        height: windows ? 1.5 : line,
        weight: FontWeight.w900,
        color: print || (neon && !colors.isDark)
            ? colors.primaryForeground
            : windows
            ? ink
            : colors.primary,
      );
      final number = frame(
        Container(
          width: side,
          height: side,
          alignment: windows ? null : Alignment.center,
          child: windows
              ? Stack(
                  clipOverflow: false,
                  children: [
                    SizedBox(width: side, height: side),
                    // The original 36px line is taller than its badge.
                    Positioned(
                      left: 0,
                      right: 0,
                      top: (side - 36) / 2,
                      child: Center(child: digit),
                    ),
                  ],
                )
              : digit,
        ),
        fill: print ? colors.primary : null,
        small: true,
      );
      final body = Collection(
        gap: 4,
        children: [
          text(
            title,
            size: windows ? 24 : 16,
            weight: FontWeight.w800,
            height: 1.2,
          ),
          text(
            description,
            size: windows ? 24 : 16,
            color: windows ? colors.mutedForeground : muted,
          ),
        ],
      );
      return frame(
        flush: windows,
        Padding(
          padding: EdgeInsets.symmetric(vertical: shared ? 13.6 : 14),
          child: !shared && width < 360
              ? Collection(
                  gap: 10,
                  children: [
                    Align(alignment: Alignment.centerLeft, child: number),
                    body,
                  ],
                )
              : Row(
                  spacing: shared ? 12.8 : 13,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (shared)
                      SizedBox(
                        width: 40,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [number],
                        ),
                      )
                    else
                      number,
                    Expanded(child: body),
                  ],
                ),
        ),
      );
    }

    Widget item(int index, String title, String description) {
      final content = step(index, title, description);
      return print || windows
          ? content
          : Collection(gap: 0, children: [content, rule()]);
    }

    final steps = Collection(
      gap: windows
          ? 12
          : neon
          ? 17.6
          : darkPrint
          ? 18.4
          : shared
          ? 16
          : 0,
      children: [
        item(
          1,
          'Install Arcane Jaspr',
          'Add the package, wrap the app root, and pick the stylesheet package that matches the experience you want.',
        ),
        item(
          2,
          'Use the primary import',
          'Stay on the widget-first surface until you intentionally need raw HTML or raw Jaspr control.',
        ),
        item(
          3,
          'Let themes carry the page',
          'Switch palettes and renderers without rewriting the docs content or component examples.',
        ),
      ],
    );
    final columns = pair(
      heading,
      Collection(gap: 0, children: [rule(), steps]),
      reverse: true,
    );
    final band = frame(
      Padding(
        padding: shared
            ? EdgeInsets.all(bandPadding - (windows ? 3 : 0))
            : EdgeInsets.symmetric(vertical: inset),
        child: split && shared
            ? PlatformSlot(landingPath, (
                heading: heading,
                items: steps.children,
                columnGap: bandGap,
                rowGap: steps.gap,
                edge: Color(colors.border),
              ), fallback: columns)
            : columns,
      ),
      fill: background,
    );
    return modern ? Collection(gap: 0, children: [rule(), band, rule()]) : band;
  }
}

class _ResourceRow extends StatefulWidget {
  final Widget content;
  final int edge, hover;
  const _ResourceRow({
    required this.content,
    required this.edge,
    required this.hover,
  });

  @override
  State<_ResourceRow> createState() => _ResourceRowState();
}

class _ResourceRowState extends State<_ResourceRow> {
  bool hovering = false;
  @override
  Widget build(BuildContext context) => OnHover(
    action: (value) => setState(() => hovering = value),
    child: Collection(
      gap: 0,
      children: [
        widget.content,
        Container(
          height: 1,
          color: Color(hovering ? widget.hover : widget.edge),
        ),
      ],
    ),
  );
}
