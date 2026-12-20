import 'dart:async';
import 'dart:math' as math;

import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/demos.dart';
import 'package:arcane_docs/home_landing.dart';
import 'package:arcane_docs/lexicon_blocks.dart';
import 'package:arcane_docs/lexicon_markdown.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_docs/theme_demos.dart';
import 'package:arcane_lexicon_core/arcane_lexicon_core.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:markdown/markdown.dart' as md;

part 'article_code.dart';
part 'article_preview.dart';

// Match color-mix(in srgb, var(--cyan) 56%, var(--background)).
// Adjacent box-drawing glyphs overlap. Blending before painting avoids
// a second application of alpha at every join.
Color asciiRuleColor(OriginalChrome style) {
  final ink = Color(style.link);
  final paper = Color(style.background);
  int channel(int a, int b) => (a * .56 + b * .44).round();
  return Color.fromARGB(
    255,
    channel(ink.red, paper.red),
    channel(ink.green, paper.green),
    channel(ink.blue, paper.blue),
  );
}

/// Use the same box-drawing cells across the article and its navigation.
/// A positioned run keeps the long line out of intrinsic width calculations.
Widget asciiRule(
  OriginalChrome style, {
  double height = 16,
  String prefix = '',
  String suffix = '',
  bool dotted = true,
}) {
  final ink = TextStyle(
    fontFamily: style.bodyFont,
    fontSize: 16,
    height: 1,
    color: asciiRuleColor(style),
  );
  Widget cells(String text) => Text(
    text,
    maxLines: 1,
    selectable: false,
    excludeSemantics: true,
    whiteSpace: WhiteSpace.nowrap,
    overflow: TextOverflow.clip,
    style: ink,
  );
  final stroke = cells(prefix + (dotted ? '┄' * 360 : '─' * 440));
  return Stack(
    children: [
      SizedBox(width: double.infinity, height: height),
      Positioned(
        left: 0,
        right: 0,
        top: (height - 16) / 2,
        height: 16,
        // Reserve a full glyph for the end cap. Only the stroke may clip.
        child: suffix.isEmpty
            ? stroke
            : Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: stroke,
                    ),
                  ),
                  cells(suffix),
                ],
              ),
      ),
    ],
  );
}

/// Render the document tree with shared widgets. Keep its original h1 when
/// present, including pages whose navigation title differs from their heading.
List<md.Node> articleNodes(LexiconPage page) {
  final body = page.body.trim();
  final document = md.Document(
    extensionSet: md.ExtensionSet.gitHubFlavored,
    encodeHtml: false,
    inlineSyntaxes: [if (page.id.startsWith('lexicon')) LexiconInlineSyntax()],
  );
  return page.id.startsWith('lexicon')
      ? lexiconArticleNodes(body, document)
      : document.parse(body);
}

/// Assign the same scroll keys in document order in the outline, article
/// and browser tracker. Several reference pages repeat labels like "Usage".
class HeadingIds {
  final _counts = <String, int>{};

  String next(String title) {
    final name = title.trim();
    final n = _counts.update(name, (count) => count + 1, ifAbsent: () => 1);
    return n == 1 ? name : '$name\u0000$n';
  }
}

const lexiconProse = Slot<({OriginalChrome style, Widget child})>(
  'reader.lexiconProse',
);

const asciiSection = Slot<({Widget heading, Color ink})>(
  'reader.ascii-section',
);

class Article extends StatefulWidget {
  final LexiconPage page;
  final bool showcase;
  final AsciiPlayback? asciiPlayback;
  final ValueChanged<LexiconPage> open;
  final double viewportWidth, viewportHeight;
  const Article({
    required this.page,
    required this.open,
    this.showcase = true,
    this.asciiPlayback,
    this.viewportWidth = 1440,
    this.viewportHeight = 900,
    super.key,
  });
  @override
  State<Article> createState() => _ArticleState();
}

FontWeight _weight(int weight) =>
    FontWeight.values[(weight ~/ 100 - 1).clamp(0, 8)];

class _ArticleState extends State<Article> {
  late List<md.Node> nodes = articleNodes(widget.page);
  Widget? _createDemo() => componentDemo(
    widget.page.component,
    onNavigate: (uri) {
      final target = book.pages
          .where((p) => '/${p.id}' == uri.fragment)
          .firstOrNull;
      if (target != null) widget.open(target);
    },
  );

  late Widget? demo = _createDemo();

  @override
  void didUpdateWidget(Article oldWidget) {
    if (oldWidget.page != widget.page) {
      nodes = articleNodes(widget.page);
      demo = _createDemo();
    }
  }

  OriginalChrome get style => originalChrome(context.theme);
  bool get ascii => style.id == 'ascii';
  bool get asciiLanding =>
      ascii && (widget.page.id == 'jaspr' || widget.page.id == 'jaspr/ascii');
  double get studyMargin => (widget.viewportWidth * .07).clamp(48.0, 96.0);

  bool get classic => style.id == 'win95';
  bool get lexicon => widget.page.id.startsWith('lexicon');
  bool get spaciousProse =>
      lexicon && (style.id == 'minimalism' || style.id == 'shadcn');
  bool get compactProse => lexicon && (ascii || boldTheme);
  bool get boldTheme => style.id == 'neubrutalism' || style.id == 'neucomic';
  // The Win95 sheet uses larger inline code and changes the typeface
  // in dark mode. Courier New and Hack have different baseline metrics.
  double get _inlineCodeHeight =>
      classic ? (style.codeFont == 'Courier New' ? 1.4 : 1.6) : 1;

  TextStyle get body => TextStyle(
    fontFamily: style.bodyFont,
    color: Color(style.body),
    fontSize: style.bodySize,
    height: style.bodyLineHeight / style.bodySize,
    fontWeight: _weight(style.bodyWeight),
  );

  Widget metadata(LexiconPage page, {bool after = false}) {
    final ink = Color(style.tokens.mutedForeground);
    final label = body.copyWith(
      color: ink,
      fontSize: 14,
      height: boldTheme ? 1.7 : 1.6,
    );
    Widget item(IconData icon, String glyph, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        if (ascii)
          SizedBox(
            width: 16,
            child: Center(
              child: Text(
                glyph,
                selectable: false,
                style: label.copyWith(fontSize: 16, height: 1),
              ),
            ),
          )
        else
          Icon.catalogue(icon, size: IconSize.sm, tint: ink),
        Text(text, style: label),
      ],
    );
    final items = Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        item(ArcaneIcon.clock, '◷', lexiconReadingTime(page.body)),
        if (page.author case final author?) item(ArcaneIcon.user, '@', author),
        if (page.date case final date?) item(ArcaneIcon.calendar, '▦', date),
      ],
    );
    if (!boldTheme) {
      final parts = <Widget>[
        items,
        const SizedBox(height: 16),
        if (!ascii) Container(height: 1, color: Color(style.controlBorder)),
      ];
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: after ? parts.reversed.toList() : parts,
      );
    }
    final edge = Color(style.border);
    final shadow = style.tokens.isDark ? 3.0 : 5.0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13.6),
      decoration: BoxDecoration(
        color: Color(style.codeBackground),
        border: Border(color: edge, width: 3),
        boxShadow: [BoxShadow(color: edge, offsetX: shadow, offsetY: shadow)],
      ),
      child: items,
    );
  }

  Widget link(
    String title,
    String href, [
    Widget? child,
    TextStyle? paragraphStyle,
  ]) {
    final labelStyle = paragraphStyle ?? body;
    final target = book.resolve(widget.page, href);
    final external = linkDestination(href)?.hasScheme == true;
    if (target == null && !external) {
      return child ?? Text(title, style: labelStyle);
    }
    Widget label() {
      final text = Text(
        title,
        selectable: false,
        style: labelStyle.copyWith(
          color: Color(style.link),
          fontWeight: boldTheme ? FontWeight.w700 : labelStyle.fontWeight,
          decoration: boldTheme || (lexicon && style.id != 'neon')
              ? TextDecoration.underline
              : TextDecoration.none,
        ),
      );
      if (!lexicon ||
          !(href.startsWith('https://') || href.startsWith('http://'))) {
        return text;
      }
      // Lexicon reserves .95em for its .7em external link indicator.
      final em = labelStyle.fontSize ?? style.bodySize;
      return RichText(
        children: [
          text,
          Text(
            ArcaneIcon.arrowUpRight().character,
            excludeSemantics: true,
            selectable: false,
            style: TextStyle(
              fontFamily: const bool.fromEnvironment('dart.library.ui')
                  ? 'packages/arcane_ui_flutter/ArcaneLucide'
                  : 'ArcaneLucide',
              fontSize: em * .7,
              letterSpacing: em * .25,
              height: 1,
              color: Color(style.link),
            ),
          ),
        ],
      );
    }

    return Card(
      href: target != null ? '#/${target.id}' : href,
      onNavigate: target == null ? null : (_) => widget.open(target),
      isExternal: external,
      ariaLabel: title,
      fillWidth: child != null,
      padding: EdgeInsets.zero,
      border: false,
      variant: CardVariant.ghost,
      child: child ?? label(),
    );
  }

  Iterable<Widget> spans(
    Iterable<md.Node> nodes, {
    bool bold = false,
    bool italic = false,
    bool code = false,
    bool strike = false,
    TextStyle? paragraphStyle,
    TextStyle? headingStyle,
    bool sourcePath = false,
    double? sourceSpacing,
  }) sync* {
    for (final n in nodes) {
      if (n is md.Text) {
        final value = n.text.replaceAll('\n', ' ');
        if (code) {
          final plain = spaciousProse;
          final comic = style.id == 'neucomic';
          final size = headingStyle != null
              ? headingStyle.fontSize! * (ascii ? 1 : .875)
              : ascii && lexicon
              ? 16.0
              : style.bodySize * .875;
          final codeSize = sourceSpacing == null ? size : 13.0;
          yield TextSpan(
            value,
            role: TextRole.code,
            padding: ascii
                ? null
                : EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: boldTheme ? 1 : 2,
                  ),
            border: boldTheme
                ? Border(color: Color(style.codeBorder), width: comic ? 1 : 2)
                : null,
            borderRadius: switch (style.id) {
              'neucomic' => 3,
              'ascii' || 'win95' || 'neubrutalism' => 0,
              'minimalism' when lexicon => 0,
              'shadcn' when lexicon => 6,
              _ => 4,
            },
            style: TextStyle(
              color: Color(style.inlineInk),
              backgroundColor: Color(style.inlineBackground),
              fontFamily: style.codeFont,
              fontFamilyFallback: _codeFallback(style),
              fontSize: codeSize,
              letterSpacing: sourceSpacing ?? headingStyle?.letterSpacing,
              fontWeight: headingStyle != null
                  ? (ascii || boldTheme
                        ? FontWeight.w700
                        : style.id == 'shadcn'
                        ? FontWeight.w600
                        : FontWeight.w500)
                  : boldTheme
                  ? FontWeight.w700
                  : plain || ascii && lexicon
                  ? FontWeight.w400
                  : FontWeight.w500,
              height: headingStyle != null
                  ? (style.id == 'neon' ? 1.7 : headingStyle.height)
                  // A Flutter WidgetSpan includes its padding and border in
                  // the line box. Let the surrounding prose set the leading.
                  : !ascii &&
                        !sourcePath &&
                        const bool.fromEnvironment('dart.library.ui')
                  ? _inlineCodeHeight
                  : lexicon && (plain || ascii || boldTheme)
                  ? style.bodyLineHeight / style.bodySize
                  : 1.7 * size / codeSize,
            ),
          );
        } else {
          yield Text(
            value,
            style: (paragraphStyle ?? body).copyWith(
              fontStyle: italic ? FontStyle.italic : null,
              decoration: strike ? TextDecoration.lineThrough : null,
              fontWeight: switch (style.id) {
                _ when !bold => null,
                'ascii' when lexicon => FontWeight.w700,
                'neubrutalism' when lexicon => FontWeight.w800,
                _ => FontWeight.w600,
              },
              color: bold ? Color(style.heading) : null,
            ),
          );
        }
      } else if (n is md.Element) {
        if (n.tag == 'a') {
          yield link(
            n.textContent,
            n.attributes['href'] ?? '',
            null,
            paragraphStyle,
          );
        } else if (lexicon && (n.tag == 'kbd' || n.tag == 'filepath')) {
          yield lexiconInline(n.textContent, style, path: n.tag == 'filepath');
        } else if (n.tag == 'kbd') {
          yield ArcaneKbd(n.textContent, size: ComponentSize.sm);
        } else if (n.tag == 'img') {
          yield link(n.attributes['alt'] ?? 'Image', n.attributes['src'] ?? '');
        } else if (n.tag == 'br') {
          yield const Text('\n');
        } else if (n.tag == 'input') {
          yield Text(n.attributes.containsKey('checked') ? '☑  ' : '☐  ');
        } else {
          yield* spans(
            n.children ?? [],
            bold: bold || n.tag == 'strong',
            italic: italic || n.tag == 'em',
            code: code || n.tag == 'code',
            strike: strike || n.tag == 'del',
            paragraphStyle: paragraphStyle,
            headingStyle: headingStyle,
            sourcePath: sourcePath,
            sourceSpacing: sourceSpacing,
          );
        }
      }
    }
  }

  Widget prose(
    List<md.Node> children, {
    bool bold = false,
    TextStyle? paragraphStyle,
  }) {
    final textStyle = paragraphStyle ?? body;
    if (!bold && children.length == 1 && children.first is md.Text) {
      return Text(
        children.first.textContent.replaceAll('\n', ' '),
        role: TextRole.paragraph,
        style: textStyle,
      );
    }
    // A standalone source path keeps its full line box when the chip
    // wraps to a separate line below its label.
    final path = switch (children) {
      [md.Text(text: 'Source: '), md.Element(tag: 'code', :final textContent)]
          when textContent.startsWith('lib/') =>
        textContent,
      _ => null,
    };
    RichText paragraph([double? sourceSpacing]) => RichText(
      style: textStyle,
      children: spans(
        children,
        bold: bold,
        paragraphStyle: paragraphStyle,
        sourcePath: path != null,
        sourceSpacing: sourceSpacing,
      ).toList(),
    );
    if (path != null && _compactArticle && style.codeFont == 'Hack') {
      // Hack advances .60205em per cell. Include the inline padding and border.
      const advance = .60205;
      final inset = boldTheme ? (style.id == 'neucomic' ? 14 : 16) : 12;
      return LayoutBuilder(
        builder: (_, bounds) {
          final room = bounds.maxWidth - inset;
          if (bounds.textScale != 1 || path.length * advance * 14 <= room) {
            return paragraph();
          }
          // Keep the source on the line below its label without clipping
          // its suffix. A visible scrollbar can leave just 324px for
          // the path. Tighten tracking by up to .6px at 13px before
          // falling back to wrapping at the original size.
          final spacing = (room - 1) / path.length - 13 * advance;
          return paragraph(spacing >= -.6 ? math.min(0.0, spacing) : null);
        },
      );
    }
    return paragraph();
  }

  bool get _compactArticle =>
      !lexicon && !classic && widget.viewportWidth <= 600;

  // Component identifiers use mixed-case Latin glyphs. Advances measured
  // in thousandths of an em at each heading weight, before pair kerning.
  // Keep the same estimate on web and native without measuring a second
  // rendered paragraph. Unknown fonts and characters wrap normally.
  // dart format off
  static const _glyphs = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_';
  static const _advances = {
    'ITCAvantGardeStd': [ // 600
      560, 560, 560, 560, 560, 560, 560, 560, 560, 560,
      740, 580, 780, 700, 520, 480, 840, 680, 280, 480, 620, 440, 900,
      740, 840, 560, 840, 580, 520, 420, 640, 700, 900, 680, 620, 500,
      660, 660, 640, 660, 640, 280, 660, 600, 240, 260, 580, 240, 940,
      600, 640, 660, 660, 320, 440, 300, 600, 560, 800, 560, 580, 460, 500,
    ],
    'Space Grotesk': [ // 700
      648, 452, 594, 608, 636, 600, 618, 554, 600, 618,
      634, 664, 644, 666, 554, 534, 662, 656, 264, 610, 626, 542, 882,
      670, 676, 604, 676, 632, 606, 588, 672, 618, 898, 644, 624, 576,
      578, 638, 586, 638, 577, 436, 638, 616, 266, 268, 564, 266, 854,
      616, 612, 638, 638, 396, 524, 456, 616, 548, 784, 592, 616, 518, 620,
    ],
    'Akzidenz-GroteskPro': [ // 500
      562, 562, 562, 562, 562, 562, 562, 562, 562, 562,
      646, 688, 688, 708, 625, 562, 750, 729, 292, 396, 667, 521, 812,
      708, 771, 625, 771, 646, 667, 562, 729, 604, 833, 646, 625, 604,
      542, 583, 517, 583, 562, 313, 583, 583, 250, 250, 542, 250, 875,
      562, 583, 583, 562, 354, 521, 313, 583, 479, 750, 500, 479, 500, 500,
    ],
  };
  // dart format on

  double? _identifierWidth(String title, String font) {
    final advances = _advances[font];
    if (advances == null || title.isEmpty) return null;
    var width = 0;
    for (final letter in title.split('')) {
      final index = _glyphs.indexOf(letter);
      if (index < 0) return null;
      width += advances[index];
    }
    return width / 1000;
  }

  Widget heading(
    String title,
    int level, {
    bool generated = false,
    List<md.Node>? inline,
  }) {
    final width = widget.viewportWidth;
    final size = switch (level) {
      1 when ascii => (width * .027).clamp(25.6, 41.6),
      1 when generated => 30.0,
      1 when boldTheme => (width * .07).clamp(40.0, 72.0),
      1 when lexicon => 36.0,
      1 => style.titleSize,
      2 when asciiLanding => (width * .03).clamp(20.0, 28.8),
      2 when boldTheme => (width * .04).clamp(32.0, 56.0),
      2 => style.h2Size,
      3 when boldTheme => (width * .03).clamp(24.0, 32.0),
      4 when lexicon && boldTheme => (width * .02).clamp(20.0, 24.0),
      4 when lexicon => spaciousProse ? 18.0 : 16.0,
      _ => style.h3Size,
    };
    final (font, weight, height, spacing, role) = switch (level) {
      // An authored Lexicon title uses the prose H1 style. Generated
      // page titles keep their separate 30px metadata heading.
      1 when lexicon && !generated && !ascii => (
        style.headingFont,
        style.h2Weight,
        boldTheme ? .94 : 1.25,
        style.id == 'minimalism' ? -.045 * size : 0.0,
        TextRole.title,
      ),
      1 => (
        style.headingFont,
        style.titleWeight,
        generated && !ascii ? 1.15 : style.titleLineHeight / style.titleSize,
        style.titleSpacing * size / style.titleSize,
        TextRole.title,
      ),
      2 => (
        style.h2Font,
        style.h2Weight,
        asciiLanding ? 1.35 : style.h2LineHeight / style.h2Size,
        asciiLanding ? -.045 * size : style.h2Spacing * size / style.h2Size,
        TextRole.section,
      ),
      _ => (
        style.h3Font,
        style.h3Weight,
        style.h3LineHeight / style.h3Size,
        level == 4 && lexicon && style.id == 'minimalism'
            ? -.045 * size
            : style.h3Spacing * size / style.h3Size,
        level == 3 ? TextRole.subsection : TextRole.minorHeading,
      ),
    };
    Text labelAt(double pixels, {double? tracking}) => Text(
      title,
      role: role,
      heading: true,
      transform: level == 1 && style.titleUppercase
          ? TextTransform.uppercase
          : null,
      style: TextStyle(
        fontFamily: font,
        fontFamilyFallback: ascii && level == 1
            ? [style.bodyFont, 'Hack', 'monospace']
            : null,
        fontWeight: _weight(weight),
        fontSize: pixels,
        letterSpacing: tracking ?? spacing,
        height: pixels == size ? height : height * size / pixels,
        color: Color(style.heading),
      ),
    );
    if (level == 1 && !generated && !lexicon && widget.page.component != null) {
      final em = _identifierWidth(title, font);
      if (em != null) {
        return LayoutBuilder(
          builder: (_, bounds) {
            // Keep the original leading and allow wrapping if enlarged text
            // or a narrow column would require an unreadably small title.
            final fit = (bounds.maxWidth - 1 - spacing * title.length) / em;
            final minimum = math.max(29.0, size * .75);
            if (bounds.textScale != 1 || fit >= size) return labelAt(size);
            if (fit >= minimum) return labelAt(fit);
            // A desktop scrollbar in a phone-sized window can leave a
            // long identifier just a few pixels short of fitting. Retain
            // the minimum font size and original line height.
            final tighten = (minimum - fit) * em / title.length;
            return tighten <= .4
                ? labelAt(minimum, tracking: spacing - tighten)
                : labelAt(size);
          },
        );
      }
    }
    final plain = labelAt(size);
    final label = inline == null
        ? plain
        : RichText(
            role: role,
            style: plain.style,
            children: spans(
              inline,
              paragraphStyle: plain.style,
              headingStyle: plain.style,
            ).toList(),
          );
    if (level == 1) return label;
    // H2 and H3 share a line with a permalink in the source. Reserve its
    // advance and the 8px gap, including when a long title wraps.
    final anchor = switch (style.id) {
      'ascii' => 9.64,
      'win95' => style.bodySize * .64,
      'minimalism' when lexicon => 10.0,
      // The section link uses the body font. Its # is 8px in the serif
      // fallback and just under 10px in the system sans-serif face.
      'neon' || 'shadcn' when lexicon && style.bodyFont == 'sans-serif' => 10.0,
      'neubrutalism' when lexicon => 10.4,
      _ => lexicon ? 8.0 : 10.69,
    };
    Widget titleRow(Widget child) => Padding(
      padding: EdgeInsets.only(right: 8 + anchor),
      child: child,
    );
    if (level == 2 && !ascii) {
      // Source headings are inline blocks. Size the rule from the actual
      // wrapped title so a font change never leaves a full-column underline.
      return titleRow(
        Align(
          alignment: Alignment.centerLeft,
          child: Stack(
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: 8 + style.h2BorderWidth),
                child: label,
              ),
              if (style.h2BorderWidth > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: style.h2BorderWidth,
                  child: Container(
                    height: style.h2BorderWidth,
                    color: Color(style.h2Border),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    // The ASCII stylesheet uses a smaller prefix only for section headings.
    final marker = switch (level) {
      2 => ('##', style.keyword, size * .7),
      3 => ('↳', style.link, size),
      4 => ('::', style.tokens.warning, size),
      _ => null,
    };
    final study = asciiLanding && level == 2;
    Widget markedHeading() {
      if (!ascii || marker == null) return label;
      final inlineMarker =
          !study &&
          (!const bool.fromEnvironment('dart.library.ui') ||
              (level == 2 && !lexicon));
      // Study titles already have a 1.2ch flex gap after the marker.
      final prefix = Text(
        study
            ? marker.$1
            : inlineMarker
            ? '${marker.$1} '
            : '${marker.$1}\u00a0',
        selectable: false,
        excludeSemantics: true,
        style: TextStyle(
          fontFamily: font,
          fontSize: marker.$3,
          height: study ? 1.35 / .7 : height,
          fontWeight: _weight(weight),
          letterSpacing: spacing,
          color: Color(marker.$2),
        ),
      );
      // Only the first line carries the prefix. Generated content on web
      // keeps it outside the title used for section links.
      if (inlineMarker) {
        return PlatformSlot(
          asciiSection,
          (heading: label, ink: Color(marker.$2)),
          fallback: RichText(
            role: role,
            style: plain.style,
            children: [
              prefix,
              if (label is RichText)
                ...label.children
              else
                Text(title, style: plain.style),
            ],
          ),
        );
      }
      return Row(
        crossAxisAlignment: study
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.baseline,
        spacing: study ? size * .72246 : 0,
        children: [
          prefix,
          Expanded(child: label),
        ],
      );
    }

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        markedHeading(),
        if (level == 2 && !lexicon) ...[
          const SizedBox(height: 8),
          Container(height: style.h2BorderWidth, color: Color(style.h2Border)),
        ],
      ],
    );
    if (level > 3) return content;
    final minimum = switch (style.id) {
      _ when level == 2 => 32.0,
      // Neon Lexicon's permalink descends 2px below the H3 line box.
      'neon' when lexicon => style.bodyLineHeight + 2,
      'neon' => style.bodyLineHeight.ceilToDouble(),
      _ => style.bodyLineHeight,
    };
    // The source aligns the heading and its permalink by their baselines.
    // The offset fits inside the row's existing minimum height.
    final baseline = switch (style.id) {
      'shadcn' when level == 3 && !lexicon => 3.0,
      'win95' when level == 3 => style.tokens.isDark ? 10.0 : 7.0,
      'neon' when level == 3 && !lexicon => 1.0,
      'ascii' when level == 3 && lexicon => 1.0,
      _ => 0.0,
    };
    return titleRow(
      Container(
        constraints: BoxConstraints(minHeight: minimum),
        padding: baseline == 0 ? null : EdgeInsets.only(top: baseline),
        child: content,
      ),
    );
  }

  // The ASCII stylesheet turns each row into a labelled record at 38rem.
  // Keep the label and rich value in one paragraph so long paths can wrap.
  Widget _asciiRecords(List<md.Element> headers, List<List<Padding>> cells) {
    final value = body.copyWith(fontSize: 14.4, height: 1.45);
    final label = value.copyWith(fontSize: 12.48, color: Color(style.link));
    final first = label.copyWith(color: Color(style.tokens.warning));
    Widget inline(Widget child) {
      if (child is! Text) return child;
      return TextSpan(
        child.data,
        role: child.role,
        style: (child.style ?? value).copyWith(
          fontSize: child.role == TextRole.code ? 12.6 : 14.4,
          height: 1.45,
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, row) in cells.skip(1).indexed) ...[
          const SizedBox(height: 12.8),
          if (i > 0) ...[
            SizedBox(
              height: style.bodyLineHeight,
              child: const Center(child: AsciiDivider(pattern: '┄')),
            ),
            const SizedBox(height: 16),
          ],
          for (final (j, cell) in row.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: RichText(
                style: value,
                children: [
                  TextSpan(
                    '${j == 0 ? '✦ ' : ''}${headers[j].textContent} › ',
                    style: j == 0 ? first : label,
                  ),
                  if (cell.child case RichText(:final children))
                    ...children.map(inline)
                  else
                    inline(cell.child!),
                ],
              ),
            ),
          const SizedBox(height: 12.8),
        ],
      ],
    );
  }

  Widget table(List<md.Node> children) {
    final rows = [
      for (final group in children.whereType<md.Element>())
        for (final row
            in (group.children ?? <md.Node>[]).whereType<md.Element>())
          (row.children ?? <md.Node>[]).whereType<md.Element>().toList(),
    ];
    if (rows.isEmpty || rows.first.isEmpty) return const SizedBox.shrink();
    final count = rows.first.length;
    final mono = lexicon && ascii;
    // Preserve enough space for short, unbroken cells in monospace tables.
    // Longer inline identifiers can wrap, leaving room for prose columns.
    int measure(md.Element cell) {
      final length = cell.textContent.length;
      if (mono &&
          cell.children?.singleOrNull is md.Element &&
          (cell.children!.single as md.Element).tag == 'code') {
        return math.min(length, 16);
      }
      return length;
    }

    final lengths = [
      for (var i = 0; i < count; i++)
        rows
            .where((r) => r.length > i)
            .map((r) => measure(r[i]))
            .fold<int>(0, math.max),
    ];
    final natural = [
      for (final (i, length) in lengths.indexed)
        (length * 9.64 + (i == 0 ? 24 : 36)).ceil(),
    ];
    final naturalWidth = natural.fold<int>(0, (sum, width) => sum + width);
    final widths = [
      for (final length in lengths) length.clamp(lexicon ? 13 : 12, 48),
    ];
    final fixed = !lexicon && widget.viewportWidth <= 720;
    final records = ascii && !lexicon && widget.viewportWidth <= 608;
    final heavy = style.id == 'neubrutalism';
    final frame = boldTheme || classic;
    final webLexicon =
        lexicon && !const bool.fromEnvironment('dart.library.ui');
    final tokens = style.tokens;
    // Lexicon applies the same hairlines to tables and controls.
    final edge = Color(
      webLexicon && (spaciousProse || heavy)
          ? style.controlBorder
          : style.border,
    );
    final outer = heavy
        ? 3.0
        : classic
        ? 2.0
        : 1.0;
    final rowRule = heavy
        ? 2.0
        : mono
        ? 0.0
        : 1.0;
    final headingRule = boldTheme
        ? outer
        : classic
        ? 0.0
        : rowRule;
    final fill = switch (style.id) {
      'ascii' => null,
      'minimalism' when webLexicon => Color(tokens.card),
      'shadcn' when webLexicon => Color(
        PaletteGenerator.blendColors(
          tokens.accent,
          tokens.background,
          tokens.isDark ? .72 : .52,
        ),
      ),
      _ => Color(boldTheme ? tokens.primary : tokens.muted),
    };
    final headingInk = switch (style.id) {
      'ascii' when webLexicon && tokens.isDark => style.link,
      _ when boldTheme => tokens.primaryForeground,
      _ => style.heading,
    };
    Widget cellText(md.Element cell) {
      final nodes = cell.children ?? <md.Node>[];
      if (cell.tag == 'th' && nodes.singleOrNull is md.Text) {
        return Text(
          cell.textContent,
          style: body.copyWith(
            // NeuComic uses its body face for column names, even though
            // its article headings use the display face.
            fontFamily: heavy ? style.headingFont : style.bodyFont,
            fontWeight: boldTheme
                ? FontWeight.w800
                : classic || mono
                ? FontWeight.w700
                : FontWeight.w600,
            color: Color(headingInk),
          ),
        );
      }
      // Jaspr 0.23.5 wraps table cell HTML after 100 characters. A code
      // element adds 13 characters for its tags. Only multiline cells gain
      // collapsed whitespace beside punctuation in the rendered article.
      final codeCount = nodes
          .whereType<md.Element>()
          .where((n) => n.tag == 'code')
          .length;
      final multiline =
          !lexicon && cell.textContent.length + 13 * codeCount > 100;
      // The record label uses white-space: pre-wrap. The first newline
      // after it therefore contributes one more space before the value.
      final inline = <md.Node>[
        if (records && multiline && cell.tag == 'td') md.Text(' '),
      ];
      for (final node in nodes) {
        final previous = inline.lastOrNull;
        if (multiline &&
            previous != null &&
            (node is md.Element || previous is md.Element) &&
            previous.textContent.trimRight() == previous.textContent &&
            node.textContent.trimLeft() == node.textContent) {
          inline.add(md.Text(' '));
        }
        inline.add(node);
      }
      return RichText(
        style: body,
        children: spans(inline, bold: cell.tag == 'th').toList(),
      );
    }

    final cells = [
      for (final (i, row) in rows.indexed)
        [
          for (final (j, cell) in row.take(count).indexed)
            Padding(
              padding: classic
                  ? const EdgeInsets.symmetric(horizontal: 8, vertical: 2)
                  : ascii
                  ? EdgeInsets.fromLTRB(
                      j > 0 ? 24 : 12,
                      9.6,
                      12,
                      i == 0 ? 21.6 : 9.6,
                    )
                  : const EdgeInsets.all(12),
              child: cellText(cell),
            ),
        ],
    ];
    // The web host sizes columns from the actual font and rendered inline
    // content. The flex layout below keeps the same cells on native hosts.
    return ProseTable(
      rows: cells,
      textStyle: webLexicon && heavy
          ? body.copyWith(backgroundColor: Color(tokens.card))
          : body,
      headingBackground: fill,
      line: edge,
      frameWidth: frame ? outer : 0,
      cellBorder: mono || classic || boldTheme && lexicon ? 0 : 1,
      rowDivider: rowRule,
      headingDivider: headingRule,
      collapseBorders: !frame,
      fixedColumns: fixed,
      wrapCode: lexicon,
      breakWords: fixed || ascii && widget.viewportWidth > 720,
      shrinkWrap: mono && widget.viewportWidth <= 720,
      builder: records
          ? (_, _) => _asciiRecords(rows.first, cells)
          : (_, bounds) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Container(
                decoration: !mono
                    ? BoxDecoration(
                        border: Border.all(color: edge, width: outer),
                      )
                    : null,
                width: math.max(
                  bounds.maxWidth.isFinite ? bounds.maxWidth : 0.0,
                  // Keep wide reference tables scrollable instead of squeezing
                  // every column to just a few characters.
                  count * (fixed ? 88.0 : 110.0),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, row) in cells.indexed) ...[
                      Container(
                        color: i == 0 ? fill : null,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            for (final (j, cell) in row.indexed)
                              Expanded(
                                flex: fixed
                                    ? 1
                                    : mono && naturalWidth <= bounds.maxWidth
                                    ? natural[j]
                                    : widths[j],
                                child: cell,
                              ),
                          ],
                        ),
                      ),
                      if (!mono && i < rows.length - 1)
                        Container(
                          height: i == 0 ? headingRule : rowRule,
                          color: edge,
                        ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  // Adjacent block margins collapse. A section heading followed by a code
  // block, for instance, leaves the larger of the two margins between them.
  Widget blocks(
    List<md.Node> nodes, {
    TextStyle? paragraphStyle,
    bool listItem = false,
    bool measureProse = false,
  }) {
    final children = <Widget>[];
    final ids = HeadingIds();
    double after = 0;
    String? previousTag;
    for (final node in nodes) {
      final tag = node is md.Element ? node.tag : '';
      final (before, bottom) = switch (tag) {
        'h1' when lexicon && ascii => (0.0, 0.0),
        'h1' => (0.0, boldTheme ? 24.0 : 16.0),
        // The two Windows 95 font stacks have different section offsets.
        'h2' when asciiLanding => (32.0, 34.4),
        'h2' when classic => (style.tokens.isDark ? 54.0 : 51.0, 18.0),
        'h2' => (boldTheme ? 68.0 : 32.0, 12.0),
        'h3' => classic ? (38.4, 14.4) : (25.6, 9.6),
        'h4' ||
        'h5' ||
        'h6' when lexicon => compactProse ? (0.0, 0.0) : (32.0, 16.0),
        'h4' || 'h5' || 'h6' => (24.0, 8.0),
        'p' || 'ul' || 'ol' when spaciousProse => (0.0, 20.0),
        'p' || 'ul' || 'ol' when compactProse => (0.0, 0.0),
        'blockquote' when ascii => lexicon ? (0.0, 0.0) : (16.0, 16.0),
        'blockquote' when lexicon && style.id == 'neon' => (16.0, 16.0),
        'hr' when ascii && lexicon => (0.0, 0.0),
        'hr' => (32.0, 32.0),
        'lexicon'
            when node is md.Element &&
                const {
                  'CardGroup',
                  'Columns',
                  'Panel',
                  'Steps',
                  'AccordionGroup',
                  'Update',
                  'Frame',
                  'Color',
                  'View',
                  'CodeGroup',
                  'FieldGroup',
                  'Tree',
                }.contains(node.attributes['kind']) =>
          (24.0, 24.0),
        'lexicon'
            when node is md.Element && node.attributes['kind'] == 'Tiles' =>
          (20.0, 24.0),
        'lexicon'
            when node is md.Element &&
                const {
                  'Banner',
                  'ResourceGrid',
                }.contains(node.attributes['kind']) =>
          (20.0, 20.0),
        'lexicon'
            when node is md.Element &&
                const {
                  'Tooltip',
                  'BadgeRow',
                  'IconRow',
                }.contains(node.attributes['kind']) =>
          (
            0.0,
            compactProse
                ? 0.0
                : spaciousProse
                ? 20.0
                : 16.0,
          ),
        'lexicon'
            when node is md.Element &&
                node.attributes.containsKey('richCallout') =>
          node.attributes['richCallout'] == 'true'
              ? (20.0, 20.0)
              : (16.0, 16.0),
        'pre' || 'table' || 'blockquote' => (24.0, 24.0),
        _ => (0.0, 16.0),
      };
      if (children.isNotEmpty) {
        final extra = boldTheme && previousTag == 'h2' ? 16.0 : 0.0;
        children.add(SizedBox(height: math.max(after, before) + extra));
      }
      final inset = switch (tag) {
        // The heading's own margins sit inside the permalink row, so
        // they do not collapse with the preceding or following block.
        'h3' when boldTheme => const EdgeInsets.only(top: 28, bottom: 12),
        'table' when classic => const EdgeInsets.symmetric(vertical: 12),
        'table' when boldTheme => const EdgeInsets.symmetric(vertical: 24),
        _ => null,
      };
      final rendered = block(
        node,
        paragraphStyle: paragraphStyle,
        listItem: listItem,
      );
      final content = inset == null
          ? rendered
          : Padding(padding: inset, child: rendered);
      final section = tag == 'h2' || tag == 'h3'
          ? ScrollTarget(id: ids.next(node.textContent), child: content)
          : content;
      // A component name may exceed the paragraph measure. Give a single
      // identifier the available article width before breaking it mid-word.
      final identifier = tag == 'h1' && !node.textContent.contains(' ');
      children.add(measureProse && !identifier ? _measured(section) : section);
      after = bottom;
      previousTag = tag;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget _measured(Widget child) {
    final column = Container(
      width: double.infinity,
      constraints: BoxConstraints(maxWidth: style.proseWidth),
      child: child,
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: lexicon
          ? PlatformSlot(lexiconProse, (
              style: style,
              child: child,
            ), fallback: column)
          : column,
    );
  }

  // The ASCII stylesheet limits paragraphs and lists to 76 monospace
  // columns. Headings and code frames use the full article width.
  Widget textBlock(Widget child) => ascii
      ? Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 732.094),
            child: child,
          ),
        )
      : child;

  // Compact Lexicon lists place decimals in the article gutter. Reserving
  // an inline marker column changes the line breaks on narrow screens.
  Widget _numberedItem(int number, Widget content) {
    final phone = widget.viewportWidth < 600;
    final gutter = phone ? 13.0 : 24.0;
    final size = phone ? 10.0 : style.bodySize;
    return Stack(
      clipOverflow: false,
      children: [
        Positioned(
          left: -gutter,
          top: 0,
          width: gutter - (phone ? 1 : 3),
          child: Text(
            '$number.',
            textAlign: TextAlign.right,
            whiteSpace: WhiteSpace.nowrap,
            overflow: TextOverflow.clip,
            style: body.copyWith(
              // Two 10px ArcaneMono glyphs take 12.04px in Chromium.
              letterSpacing: ascii && phone ? -.3 : null,
              fontSize: size,
              height: style.bodyLineHeight / size,
              color: Color(style.body).withOpacity(boldTheme ? .72 : .7),
            ),
          ),
        ),
        SizedBox(width: double.infinity, child: content),
      ],
    );
  }

  Widget block(
    md.Node node, {
    bool hasNextItem = false,
    bool asciiBullet = false,
    bool listItem = false,
    TextStyle? paragraphStyle,
  }) {
    if (node is! md.Element) return Text(node.textContent, style: body);
    final children = node.children ?? <md.Node>[];
    switch (node.tag) {
      case 'lexicon':
        // Neon panels inherit the foreground of the surrounding control.
        // Ordinary article paragraphs use the muted color in dark mode.
        final panelStyle = switch (node.attributes['kind']) {
          'Frame' || 'View' || 'Tabs' when style.id == 'neon' => body.copyWith(
            color: Color(style.tokens.foreground),
          ),
          _ => null,
        };
        final component = lexiconBlock(
          node,
          style,
          panelStyle ?? body,
          panelStyle == null
              ? blocks
              : (nodes) => blocks(nodes, paragraphStyle: panelStyle),
          viewportWidth: widget.viewportWidth,
          link: link,
          alertBody: (nodes, textStyle) =>
              blocks(nodes, paragraphStyle: textStyle),
        );
        return switch (node.attributes['kind']) {
          'Tree' => textBlock(component),
          'IconRow' => Container(
            constraints: BoxConstraints(minHeight: style.bodyLineHeight),
            alignment: Alignment.centerLeft,
            child: component,
          ),
          _ => component,
        };
      case 'p':
        return textBlock(prose(children, paragraphStyle: paragraphStyle));
      case 'hr':
        if (ascii) return asciiRule(style);
        return Container(
          height: style.id == 'neubrutalism' ? 3 : 1,
          color: Color(style.border),
        );
      case 'pre':
        final tag = children
            .whereType<md.Element>()
            .firstOrNull
            ?.attributes['class'];
        return _Code(
          node.textContent.trimRight(),
          tag?.replaceFirst('language-', '') ?? '',
          lexicon: lexicon,
          compact: widget.viewportWidth < 1024,
          listItem: listItem,
        );
      case 'table':
        return table(children);
      case 'h1':
      case 'h2':
      case 'h3':
      case 'h4':
      case 'h5':
      case 'h6':
        final hasCode =
            lexicon &&
            children.whereType<md.Element>().any((n) => n.tag == 'code');
        return heading(
          node.textContent,
          int.parse(node.tag[1]),
          inline: hasCode ? children : null,
        );
      case 'blockquote':
        if (lexicon && !ascii) {
          return lexiconBlockquote(
            node,
            style,
            (nodes) => blocks(
              nodes,
              paragraphStyle: switch (style.id) {
                'shadcn' || 'minimalism' when style.tokens.isDark =>
                  body.copyWith(color: Color(style.tokens.mutedForeground)),
                _ when boldTheme => body.copyWith(fontWeight: FontWeight.w600),
                _ => null,
              },
            ),
          );
        }
        if (ascii) {
          Widget marker(String glyphs) => Text(
            glyphs,
            selectable: false,
            excludeSemantics: true,
            style: body.copyWith(color: Color(style.tokens.warning)),
          );
          return Padding(
            // The study's transparent 4px left border still occupies space.
            padding: EdgeInsets.fromLTRB(asciiLanding ? 20 : 16, 12, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                marker('╭─ !'),
                blocks(
                  children,
                  paragraphStyle: lexicon && style.tokens.isDark
                      ? body.copyWith(color: Color(style.tokens.warning))
                      : null,
                ),
                if (!compactProse) const SizedBox(height: 16),
                marker('╰───'),
              ],
            ),
          );
        }
        return Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
              child: blocks(children),
            ),
            Positioned(
              top: 0,
              bottom: 0,
              left: 0,
              width: 4,
              child: Container(color: Color(style.border)),
            ),
          ],
        );
      case 'ul':
      case 'ol':
        final start = int.tryParse(node.attributes['start'] ?? '') ?? 1;
        final items = children.whereType<md.Element>().toList();
        return textBlock(
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: compactProse
                ? 0
                : spaciousProse
                ? 8
                : 4,
            children: [
              for (final (index, item) in items.indexed)
                if (compactProse &&
                    node.tag == 'ol' &&
                    start + items.length <= 10)
                  _numberedItem(
                    start + index,
                    block(item, hasNextItem: index + 1 < items.length),
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!(lexicon && boldTheme && node.tag == 'ul'))
                        SizedBox(
                          width: ascii && node.tag == 'ul' ? 2 * 9.64 : 24,
                          child: Text(
                            node.tag == 'ul'
                                ? (ascii ? '+' : '•')
                                : '${start + index}.',
                            style: body.copyWith(
                              color: node.tag == 'ol'
                                  ? Color(style.body)
                                        .withOpacity(boldTheme ? .72 : .7)
                                  : Color(ascii ? style.link : style.body),
                            ),
                          ),
                        ),
                      Expanded(
                        child: block(
                          item,
                          asciiBullet: ascii && node.tag == 'ul',
                          hasNextItem: index + 1 < items.length,
                        ),
                      ),
                    ],
                  ),
            ],
          ),
        );
      case 'li':
        // Jaspr indents list contents after 100 HTML characters. In ASCII
        // the inline "+ " marker makes that newline a visible space. Put
        // it on the first line only, keeping continuation lines aligned.
        Widget itemProse(List<md.Node> inline) {
          if (asciiBullet) {
            // Markdown adds breaks around list tags. Jaspr counts the
            // nested markup without those breaks when deciding to indent.
            final html = md
                .renderToHtml(children)
                .replaceAll(RegExp(r'\n(?=</?(?:ul|ol|li)\b)'), '');
            if (html.length > 100 || html.contains('\n')) {
              return prose([md.Text('\u00a0'), ...inline]);
            }
          }
          return prose(inline);
        }

        const nested = {'p', 'ul', 'ol', 'pre', 'blockquote'};
        final first = children.indexWhere(
          (n) => n is md.Element && nested.contains(n.tag),
        );
        if (first >= 0) {
          final nestedList =
              lexicon &&
              switch ((children[first] as md.Element).tag) {
                'ul' || 'ol' => true,
                _ => false,
              };
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (first > 0) ...[
                itemProse(children.take(first).toList()),
                if (!nestedList) const SizedBox(height: 8),
              ],
              blocks(children.sublist(first), listItem: true),
              // The 24px bottom margin on a nested code block collapses
              // with the list's 4px item gap, not with the next paragraph.
              if (!lexicon &&
                  hasNextItem &&
                  children.last is md.Element &&
                  (children.last as md.Element).tag == 'pre')
                const SizedBox(height: 20),
              // A trailing nested list shares the enclosing list's margin.
              // Only a following sibling needs extra space beyond the item gap.
              if (nestedList && hasNextItem && !compactProse)
                const SizedBox(height: 12),
            ],
          );
        }
        return itemProse(children);
      default:
        return children.isEmpty
            ? Text(node.textContent, style: body)
            : prose(children);
    }
  }

  // The prose below the ASCII studies shares their centered 60rem column.
  Widget studyNotes(List<md.Node> notes) => Center(
    child: Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 960),
      padding: EdgeInsets.only(
        top: widget.page.id == 'jaspr' ? studyMargin - 32 : 0,
        bottom: studyMargin,
      ),
      child: blocks(notes),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final page = widget.page;
    // Home follows the active stylesheet. The standalone routes still work
    // for bookmarks and searches that point at a particular showcase.
    if (page.id == 'jaspr') {
      final showcase = themeDemo(
        'jaspr/${style.id}',
        asciiPlayback: widget.asciiPlayback,
        viewportWidth: widget.viewportWidth,
        viewportHeight: widget.viewportHeight,
      );
      return Collection(
        gap: 32,
        children: [
          // Keep each themed lab and its original article together before
          // the shared documentation links.
          ?showcase,
          if (showcase != null)
            (asciiLanding ? studyNotes : blocks)(
              articleNodes(
                book.pages.firstWhere((p) => p.id == 'jaspr/${style.id}'),
              ),
            ),
          JasprLanding(open: widget.open, viewportWidth: widget.viewportWidth),
          if (showcase == null) ThemeLaboratory(key: Key(style.id)),
        ],
      );
    }
    final code = componentCode(page.component);
    final embedded = themeDemo(
      page.id,
      asciiPlayback: widget.asciiPlayback,
      viewportWidth: widget.viewportWidth,
      viewportHeight: widget.viewportHeight,
    );
    final authoredTitle =
        nodes.firstOrNull is md.Element &&
        (nodes.first as md.Element).tag == 'h1';
    final title =
        page.id != 'lexicon' &&
        (embedded == null || page.id.startsWith('lexicon/')) &&
        !authoredTitle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (embedded != null && !title) ...[
          embedded,
          SizedBox(height: asciiLanding ? studyMargin : 32),
        ],
        if (demo != null && code != null) ...[
          preview(demo!, code),
          const SizedBox(height: 24),
        ],
        if (title) ...[
          heading(page.title, 1, generated: true),
          const SizedBox(height: 24),
          if (page.description.isNotEmpty) ...[
            Text(
              page.description,
              style: body.copyWith(
                fontSize: 18,
                height: 1.6,
                color: page.id.startsWith('lexicon/')
                    ? Color(style.tokens.mutedForeground)
                    : body.color,
              ),
            ),
            const SizedBox(height: 32),
          ],
          if (page.id.startsWith('lexicon/')) ...[
            metadata(page),
            SizedBox(
              height:
                  nodes.firstOrNull is md.Element &&
                      (nodes.first as md.Element).tag == 'h2'
                  ? (boldTheme ? 68 : 32)
                  : 24,
            ),
          ],
        ],
        if (embedded != null && title) ...[
          embedded,
          // The specimen and its fallback note both touch the first paragraph.
          if (page.id != 'lexicon/features/ascii-motion')
            const SizedBox(height: 32),
        ],
        // Home opens with the same introductory paragraph as Docs. Keep
        // the showcase between the intro and the first linked section.
        if (page.id == 'lexicon' && widget.showcase) ...[
          if (nodes.isNotEmpty) ...[
            block(nodes.first),
            const SizedBox(height: 32),
          ],
          if (ascii)
            // Lexicon keeps both sidebars, so use the available column width.
            themeDemo('jaspr/ascii', viewportHeight: widget.viewportHeight)!
          else if (style.id == 'minimalism')
            themeDemo('lexicon/features/ascii-motion')!
          else
            ThemeLaboratory(key: Key(style.id)),
          const SizedBox(height: 32),
          blocks(nodes.skip(1).toList()),
        ] else if (asciiLanding)
          studyNotes(nodes)
        else if (style.proseWidth > 0 && demo != null && boldTheme)
          blocks(nodes, measureProse: true)
        else if (style.proseWidth > 0 &&
            (demo != null || page.id.startsWith('lexicon/')))
          _measured(blocks(nodes))
        else
          blocks(nodes),
        if (authoredTitle && page.id.startsWith('lexicon/')) ...[
          const SizedBox(height: 32),
          metadata(page, after: true),
        ],
      ],
    );
  }
}
