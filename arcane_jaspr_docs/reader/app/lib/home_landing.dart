import 'dart:math' as math;

import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_lexicon_core/arcane_lexicon_core.dart';
import 'package:arcane_ui/arcane_ui.dart';

/// The shared documentation sections from content/Landing/index.md.
class JasprLanding extends StatelessWidget {
  final ValueChanged<LexiconPage> open;
  const JasprLanding({required this.open, super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => _Landing(
      originalChrome(context.theme),
      math.min(bounds.maxWidth, 1280) / math.max(1, bounds.textScale),
      open,
    ).build(),
  );
}

class _Landing {
  final OriginalChrome style;
  final double width;
  final ValueChanged<LexiconPage> open;
  const _Landing(this.style, this.width, this.open);

  ThemePalette get colors => style.tokens;
  bool get ascii => style.id == 'ascii';
  bool get windows => style.id == 'win95';
  bool get comic => style.id == 'neucomic';
  bool get print => comic || style.id == 'neubrutalism';
  bool get modern => style.id == 'neon' || style.id == 'shadcn';
  bool get compact => width <= 700;
  bool get split => width >= (print ? 742 : 790);
  double get line => style.bodyLineHeight / style.bodySize;
  double get resourcePadding => compact ? 19.2 : 25.6;
  int get ink => colors.foreground;
  int get muted => print || windows ? ink : colors.mutedForeground;
  double get inset => width < 360 ? 10 : 16;
  double get gap => modern
      ? (width * .024).clamp(24.0, 38.4)
      : windows
      ? 16
      : 24;

  Widget build() => Center(
    child: Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 1280),
      // The reader already supplies the original page gutters.
      padding: print
          ? const EdgeInsets.only(right: 9, bottom: 9)
          : EdgeInsets.zero,
      child: Collection(
        gap: gap,
        children: [hero(), resources(), recommended()],
      ),
    ),
  );

  Text text(
    String value, {
    double size = 16,
    FontWeight weight = FontWeight.w400,
    double height = 1.5,
    int? color,
    TextRole role = TextRole.inline,
    bool link = false,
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
        letterSpacing: role == TextRole.section
            ? style.h2Spacing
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
    if (!split) return Collection(gap: 24, children: [first, second]);
    return Row(
      spacing: 24,
      children: [
        Expanded(flex: reverse ? 9 : 11, child: first),
        Expanded(flex: reverse ? 11 : 9, child: second),
      ],
    );
  }

  Widget frame(Widget child, {int? fill, bool small = false}) {
    if (windows) {
      final light = colors.isDark ? 0xff8e8e8e : 0xffffffff;
      final deep = colors.isDark ? 0xff1c1c1c : 0xff808080;
      return Stack(
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: Color(fill ?? colors.card),
              border: Border.all(color: Color(deep)),
            ),
            child: child,
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 1,
            height: 1,
            child: Container(color: Color(light)),
          ),
          Positioned(
            top: 0,
            bottom: 1,
            left: 0,
            width: 1,
            child: Container(color: Color(light)),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 1,
            child: Container(color: const Color(0xff000000)),
          ),
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            width: 1,
            child: Container(color: const Color(0xff000000)),
          ),
        ],
      );
    }
    if (!print) {
      return fill == null ? child : Container(color: Color(fill), child: child);
    }
    final offset = colors.isDark ? (small ? 2.5 : 4.8) : (small ? 4.0 : 8.8);
    return Container(
      decoration: BoxDecoration(
        color: Color(fill ?? colors.card),
        border: Border.all(color: Color(colors.border), width: comic ? 1 : 3),
        borderRadius: comic ? Radius.xs : Radius.none,
        boxShadow: [
          BoxShadow(
            color: Color(
              comic ? (colors.isDark ? 0xff111315 : 0xff171717) : 0xff000000,
            ),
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
    if (!print) return label;
    return Align(
      alignment: Alignment.centerLeft,
      child: frame(label, small: true),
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
    final fill = primary == true ? colors.primary : colors.card;
    final color = ascii
        ? colors.primary
        : action
        ? (primary ? colors.primaryForeground : ink)
        : print
        ? ink
        : style.link;
    Widget child = text(
      action && ascii ? '[ $label ]' : label,
      size: action ? 15.2 : 16,
      height: action ? 1 : line,
      weight: print && action ? FontWeight.w700 : FontWeight.w800,
      color: color,
      link: true,
    );
    if (action) {
      child = Container(
        constraints: BoxConstraints(minHeight: print ? (comic ? 42 : 38) : 44),
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 0),
        decoration: BoxDecoration(
          color: ascii ? null : Color(fill),
          border: ascii || print || windows
              ? null
              : Border.all(color: Color(colors.border)),
        ),
        child: child,
      );
      child = frame(child, fill: ascii ? null : fill, small: true);
    }
    return Card(
      variant: CardVariant.ghost,
      border: false,
      borderRadius: 0,
      padding: EdgeInsets.zero,
      ariaLabel: label,
      href: '#/${page.id}',
      onNavigate: (_) => open(page),
      child: child,
    );
  }

  Widget hero() {
    final padding = windows || compact ? 16.0 : 48.0;
    final horizontal = compact && !windows ? 0.0 : padding;
    final available = split
        ? (width - 2 * horizontal - 24 - (print ? 15 : 0)) * .55
        : width - 2 * horizontal - (print ? 15 : 0);
    // The original display face is wider than the column at some sizes.
    // Keep the word visible next to the terminal, including at 320px.
    // The Ascii title spans 12ch at 0.6em per cell.
    final preferred = ascii
        ? (compact ? 25.6 : 38.88)
        : print
        ? (compact ? 40.0 : 72.0)
        : 36.0;
    // Allow the longest word to fit without leaving a letter or a full
    // stop on its own line in the narrower reader column.
    final titleEm = switch (style.id) {
      'neubrutalism' => 13.0,
      'neucomic' => 5.8,
      'ascii' => 7.2,
      'minimalism' => 7.0,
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
            maxWidth: print
                ? available.clamp(1.0, double.infinity)
                : size * titleEm,
          ),
          margin: EdgeInsets.only(bottom: print ? 24 : 16),
          child: title,
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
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
        constraints: BoxConstraints(minHeight: split ? 448 : 0),
        padding: EdgeInsets.symmetric(
          horizontal: windows ? 13 : horizontal,
          vertical: windows ? 13 : padding,
        ),
        child: pair(copy, terminal()),
      ),
      fill: style.id == 'shadcn' ? colors.card : null,
    );
  }

  Widget terminal() {
    final caption = windows
        ? Container(
            color: Color(colors.primary),
            padding: const EdgeInsets.all(4),
            child: Row(
              spacing: 3,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                for (final glyph in ['_', '□', '×'])
                  frame(
                    SizedBox(
                      width: 12,
                      child: text(
                        glyph,
                        size: 10,
                        height: 1,
                        weight: FontWeight.w700,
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
      final foreground = print ? 0xffffffff : ink;
      return Container(
        padding: const EdgeInsets.all(15.2),
        decoration: print
            ? BoxDecoration(
                color: Color(colors.isDark ? 0xff080808 : 0xff1a1a1a),
                border: Border.all(color: Color(colors.border)),
              )
            : windows
            ? BoxDecoration(
                color: Color(colors.isDark ? 0xff242424 : 0xffffffff),
                border: Border.all(color: Color(colors.border)),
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
              color: print ? foreground : ink,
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

    return frame(
      Collection(
        gap: 0,
        children: [
          if (modern || style.id == 'minimalism') rule(),
          caption,
          if (!windows) rule(),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Collection(
              gap: windows
                  ? 12
                  : print
                  ? 15.2
                  : 16,
              children: [
                entry('Author', 'Write Markdown once.'),
                if (modern) rule(),
                entry(
                  'Render',
                  'Lexicon owns nav, search, TOC, demos, and routing.',
                ),
                if (modern) rule(),
                entry(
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

  Widget resources() {
    Widget resource(
      String title,
      String description,
      String label,
      String path,
    ) {
      final content = frame(
        Padding(
          padding: EdgeInsets.all(resourcePadding),
          child: Collection(
            gap: 16,
            children: [
              if (ascii) text('✦', color: colors.secondaryForeground),
              Padding(
                padding: EdgeInsets.only(top: print ? 36 : 32, bottom: 16),
                child: text(
                  ascii ? '## $title' : title,
                  role: TextRole.section,
                  size: print && compact ? 32 : style.h2Size,
                  weight: FontWeight.values[style.h2Weight ~/ 100 - 1],
                  height: style.h2LineHeight / style.h2Size,
                ),
              ),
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

    return Collection(
      gap: modern || print
          ? gap
          : windows
          ? 12
          : 0,
      children: [
        if (!windows && !print && !ascii) rule(),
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
  }

  Widget recommended() {
    final accent = style.id == 'neubrutalism' && !colors.isDark;
    final background = accent
        ? PaletteGenerator.blendColors(colors.primary, 0xffffffff, .72)
        : style.id == 'neubrutalism'
        ? colors.muted
        : null;
    final heading = Collection(
      gap: 12,
      children: [
        kicker('Recommended path'),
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
      final number = frame(
        Padding(
          padding: const EdgeInsets.all(8),
          child: text(
            ascii ? '0$index' : '$index',
            height: 1,
            weight: FontWeight.w900,
            color: print ? colors.primaryForeground : colors.primary,
          ),
        ),
        fill: print ? colors.primary : null,
        small: true,
      );
      final body = Collection(
        gap: 4,
        children: [
          text(title, weight: FontWeight.w800, height: 1.2),
          text(description, color: muted),
        ],
      );
      return frame(
        Padding(
          padding: EdgeInsets.symmetric(
            vertical: 14,
            horizontal: print || windows ? inset : 0,
          ),
          child: width < 360
              ? Collection(
                  gap: 10,
                  children: [
                    Align(alignment: Alignment.centerLeft, child: number),
                    body,
                  ],
                )
              : Row(
                  spacing: 13,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    number,
                    Expanded(child: body),
                  ],
                ),
        ),
      );
    }

    final steps = Collection(
      gap: print
          ? 18
          : windows
          ? 12
          : 0,
      children: [
        if (!print && !windows) rule(),
        step(
          1,
          'Install Arcane Jaspr',
          'Add the package, wrap the app root, and pick the stylesheet package that matches the experience you want.',
        ),
        if (!print && !windows) rule(),
        step(
          2,
          'Use the primary import',
          'Stay on the widget-first surface until you intentionally need raw HTML or raw Jaspr control.',
        ),
        if (!print && !windows) rule(),
        step(
          3,
          'Let themes carry the page',
          'Switch palettes and renderers without rewriting the docs content or component examples.',
        ),
        if (!print && !windows) rule(),
      ],
    );
    return frame(
      Padding(
        padding: EdgeInsets.symmetric(
          vertical: modern ? gap : inset,
          horizontal: modern || print || windows ? inset : 0,
        ),
        child: pair(heading, steps, reverse: true),
      ),
      fill: background,
    );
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
