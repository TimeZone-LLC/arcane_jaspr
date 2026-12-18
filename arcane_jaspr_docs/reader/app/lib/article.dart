import 'dart:async';
import 'dart:math' as math;

import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/demos.dart';
import 'package:arcane_docs/home_landing.dart';
import 'package:arcane_docs/lexicon_markdown.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_docs/theme_demos.dart';
import 'package:arcane_lexicon_core/arcane_lexicon_core.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:markdown/markdown.dart' as md;

part 'article_code.dart';
part 'article_preview.dart';

/// Render the document tree with shared widgets. Keep its original h1 when
/// present, including pages whose navigation title differs from their heading.
List<md.Node> articleNodes(LexiconPage page) {
  final body = page.body.trim();
  return md.Document(
    extensionSet: md.ExtensionSet.gitHubFlavored,
    encodeHtml: false,
  ).parse(page.id.startsWith('lexicon') ? portableMarkdown(body) : body);
}

class Article extends StatefulWidget {
  final LexiconPage page;
  final ValueChanged<LexiconPage> open;
  final double viewportWidth;
  const Article({
    required this.page,
    required this.open,
    this.viewportWidth = 1440,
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
  bool get classic => style.id == 'win95';
  bool get boldTheme => style.id == 'neubrutalism' || style.id == 'neucomic';
  TextStyle get body => TextStyle(
    fontFamily: style.bodyFont,
    color: Color(style.body),
    fontSize: style.bodySize,
    height: style.bodyLineHeight / style.bodySize,
    fontWeight: _weight(style.bodyWeight),
  );

  Widget metadata(LexiconPage page) {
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
        item(ArcaneIcon.clock, '◷', calculateReadingTime(page.body).text),
        if (page.author case final author?) item(ArcaneIcon.user, '@', author),
        if (page.date case final date?) item(ArcaneIcon.calendar, '▦', date),
      ],
    );
    if (!boldTheme) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          items,
          const SizedBox(height: 16),
          if (!ascii) Container(height: 1, color: Color(style.controlBorder)),
        ],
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

  Widget link(String title, String href) {
    final target = book.resolve(widget.page, href);
    final external = linkDestination(href)?.hasScheme == true;
    if (target == null && !external) return Text(title, style: body);
    return Card(
      href: target != null ? '#/${target.id}' : href,
      onNavigate: target == null ? null : (_) => widget.open(target),
      isExternal: external,
      ariaLabel: title,
      padding: EdgeInsets.zero,
      border: false,
      variant: CardVariant.ghost,
      child: Text(
        title,
        selectable: false,
        style: body.copyWith(
          color: Color(style.link),
          fontWeight: boldTheme ? FontWeight.w700 : body.fontWeight,
          decoration: boldTheme
              ? TextDecoration.underline
              : TextDecoration.none,
        ),
      ),
    );
  }

  Iterable<Widget> spans(
    Iterable<md.Node> nodes, {
    bool bold = false,
    bool italic = false,
    bool code = false,
    bool strike = false,
  }) sync* {
    for (final n in nodes) {
      if (n is md.Text) {
        final value = n.text.replaceAll('\n', ' ');
        if (code) {
          final lexicon = widget.page.id.startsWith('lexicon/');
          final plain =
              lexicon && (style.id == 'minimalism' || style.id == 'shadcn');
          final comic = style.id == 'neucomic';
          final size = ascii && lexicon ? 16.0 : style.bodySize * .875;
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
              fontSize: size,
              fontWeight: boldTheme
                  ? FontWeight.w700
                  : plain || ascii && lexicon
                  ? FontWeight.w400
                  : FontWeight.w500,
              height: lexicon && (plain || ascii || boldTheme)
                  ? style.bodyLineHeight / style.bodySize
                  : 1.7,
            ),
          );
        } else {
          yield Text(
            value,
            style: body.copyWith(
              fontStyle: italic ? FontStyle.italic : null,
              decoration: strike ? TextDecoration.lineThrough : null,
              fontWeight: bold ? FontWeight.w600 : null,
              color: bold ? Color(style.heading) : null,
            ),
          );
        }
      } else if (n is md.Element) {
        if (n.tag == 'a') {
          yield link(n.textContent, n.attributes['href'] ?? '');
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
          );
        }
      }
    }
  }

  Widget prose(List<md.Node> children, {bool bold = false}) {
    if (!bold && children.length == 1 && children.first is md.Text) {
      return Text(
        children.first.textContent.replaceAll('\n', ' '),
        role: TextRole.paragraph,
        style: body,
      );
    }
    return RichText(
      style: body,
      children: spans(children, bold: bold).toList(),
    );
  }

  Widget heading(String title, int level, {bool generated = false}) {
    final width = widget.viewportWidth;
    final size = switch (level) {
      1 when ascii => (width * .027).clamp(25.6, 41.6),
      1 when generated => 30.0,
      1 when boldTheme => (width * .07).clamp(40.0, 72.0),
      1 => style.titleSize,
      2 when boldTheme => (width * .04).clamp(32.0, 56.0),
      2 => style.h2Size,
      _ => style.h3Size,
    };
    final (font, weight, height, spacing, role) = switch (level) {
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
        style.h2LineHeight / style.h2Size,
        style.h2Spacing * size / style.h2Size,
        TextRole.section,
      ),
      _ => (
        style.h3Font,
        style.h3Weight,
        style.h3LineHeight / style.h3Size,
        style.h3Spacing,
        level == 3 ? TextRole.subsection : TextRole.minorHeading,
      ),
    };
    final label = Text(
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
        fontSize: size,
        letterSpacing: spacing,
        height: height,
        color: Color(style.heading),
      ),
    );
    if (level == 1) return label;
    if (level == 2 && !ascii) {
      // Source headings are inline blocks. Size the rule from the actual
      // wrapped title so a font change never leaves a full-column underline.
      return Align(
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
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ascii)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '${'#' * level}\u00a0',
                style: TextStyle(
                  fontFamily: font,
                  fontSize: size * .7,
                  fontWeight: _weight(weight),
                  letterSpacing: spacing,
                  color: Color(style.keyword),
                ),
              ),
              Expanded(child: label),
            ],
          )
        else
          label,
        if (level == 2 && ascii && widget.page.id.startsWith('lexicon/'))
          // Lexicon's heading row reserves 32px for the anchor control.
          const SizedBox(height: 2)
        else if (level == 2) ...[
          const SizedBox(height: 8),
          Container(height: style.h2BorderWidth, color: Color(style.h2Border)),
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
    final widths = [
      for (var i = 0; i < count; i++)
        rows
            .where((r) => r.length > i)
            .map((r) => r[i].textContent.length)
            .fold<int>(12, math.max)
            .clamp(12, 48),
    ];
    return LayoutBuilder(
      builder: (_, bounds) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: math.max(
            bounds.maxWidth.isFinite ? bounds.maxWidth : 0.0,
            count * 140.0,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, row) in rows.indexed) ...[
                Container(
                  color: i == 0 && !ascii ? Color(style.codeBackground) : null,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (j, cell) in row.take(count).indexed)
                        Expanded(
                          flex: widths[j],
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 9.6,
                              horizontal: 12,
                            ),
                            child: prose(
                              cell.children ?? [],
                              bold: cell.tag == 'th',
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  height: i == 0 && boldTheme ? 3 : 1,
                  color: Color(style.border),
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
  Widget blocks(List<md.Node> nodes) {
    final children = <Widget>[];
    double after = 0;
    String? previousTag;
    for (final node in nodes) {
      final tag = node is md.Element ? node.tag : '';
      final (before, bottom) = switch (tag) {
        'h1' => (0.0, boldTheme ? 24.0 : 16.0),
        // The two Windows 95 font stacks have different section offsets.
        'h2' when classic => (style.tokens.isDark ? 54.0 : 51.0, 18.0),
        'h2' => (boldTheme ? 68.0 : 32.0, 12.0),
        'h3' || 'h4' || 'h5' || 'h6' => (24.0, 8.0),
        'pre' || 'table' || 'hr' || 'blockquote' => (24.0, 24.0),
        _ => (0.0, 16.0),
      };
      if (children.isNotEmpty) {
        final extra = boldTheme && previousTag == 'h2' ? 16.0 : 0.0;
        children.add(SizedBox(height: math.max(after, before) + extra));
      }
      // The Ascii code frame has 16px of internal padding above and below
      // the rules. Only its outer 24px margins collapse with nearby headings.
      final content = ascii && tag == 'pre'
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: block(node),
            )
          : block(node);
      children.add(
        tag == 'h2'
            ? ScrollTarget(id: node.textContent, child: content)
            : content,
      );
      after = bottom;
      previousTag = tag;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget block(md.Node node) {
    if (node is! md.Element) return Text(node.textContent, style: body);
    final children = node.children ?? <md.Node>[];
    switch (node.tag) {
      case 'p':
        final paragraph = prose(children);
        if (!ascii) return paragraph;
        // Ascii limits paragraphs to 76 monospace columns. The surrounding
        // headings and code frames still span the full article.
        return Align(
          alignment: Alignment.centerLeft,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 732.094),
            child: paragraph,
          ),
        );
      case 'hr':
        return Container(height: 1, color: Color(style.border));
      case 'pre':
        final tag = children
            .whereType<md.Element>()
            .firstOrNull
            ?.attributes['class'];
        return _Code(
          node.textContent.trimRight(),
          tag?.replaceFirst('language-', '') ?? '',
          lexicon: widget.page.id.startsWith('lexicon'),
          compact: widget.viewportWidth < 1024,
        );
      case 'table':
        return table(children);
      case 'h1':
      case 'h2':
      case 'h3':
      case 'h4':
      case 'h5':
      case 'h6':
        return heading(node.textContent, int.parse(node.tag[1]));
      case 'blockquote':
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
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            for (final (index, item)
                in children.whereType<md.Element>().indexed)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: style.bodySize * (node.tag == 'ol' ? 1.85 : 1.25),
                    child: Text(
                      node.tag == 'ul'
                          ? (ascii ? '+' : '•')
                          : '${start + index}.',
                      style: body.copyWith(
                        color: Color(ascii ? style.link : style.body),
                      ),
                    ),
                  ),
                  Expanded(child: block(item)),
                ],
              ),
          ],
        );
      case 'li':
        const nested = {'p', 'ul', 'ol', 'pre', 'blockquote'};
        final first = children.indexWhere(
          (n) => n is md.Element && nested.contains(n.tag),
        );
        if (first >= 0) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              if (first > 0) prose(children.take(first).toList()),
              blocks(children.sublist(first)),
            ],
          );
        }
        return prose(children);
      default:
        return children.isEmpty
            ? Text(node.textContent, style: body)
            : prose(children);
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = widget.page;
    // Home follows the active stylesheet. The standalone routes still work
    // for bookmarks and searches that point at a particular showcase.
    if (page.id == 'jaspr') {
      final showcase = themeDemo('jaspr/${style.id}');
      return Collection(
        gap: 32,
        children: [
          ?showcase,
          if (showcase == null) ThemeLaboratory(key: Key(style.id)),
          JasprLanding(open: widget.open),
          if (showcase != null)
            blocks(
              articleNodes(
                book.pages.firstWhere((p) => p.id == 'jaspr/${style.id}'),
              ),
            ),
        ],
      );
    }
    final code = componentCode(page.component);
    final embedded = themeDemo(page.id);
    final title =
        page.id != 'lexicon' &&
        (embedded == null || page.id.startsWith('lexicon/')) &&
        !(nodes.firstOrNull is md.Element &&
            (nodes.first as md.Element).tag == 'h1');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (embedded != null && !title) ...[
          embedded,
          const SizedBox(height: 32),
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
            const SizedBox(height: 24),
          ],
        ],
        if (embedded != null && title) ...[
          embedded,
          const SizedBox(height: 32),
        ],
        if (page.id == 'lexicon') ...[
          if (ascii)
            themeDemo('jaspr/ascii')!
          else if (style.id == 'minimalism')
            themeDemo('lexicon/features/ascii-motion')!
          else
            ThemeLaboratory(key: Key(style.id)),
          const SizedBox(height: 32),
        ],
        // Lexicon places its generated page title outside the prose column.
        // A component preview and the animated home also span the full panel.
        if (style.proseWidth > 0 &&
            (demo != null || page.id.startsWith('lexicon/')))
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: double.infinity,
              constraints: BoxConstraints(maxWidth: style.proseWidth),
              child: blocks(nodes),
            ),
          )
        else
          blocks(nodes),
      ],
    );
  }
}
