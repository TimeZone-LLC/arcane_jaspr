import 'dart:async';

import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/demos.dart';
import 'package:arcane_docs/lexicon_markdown.dart';
import 'package:arcane_docs/theme_demos.dart';
import 'package:arcane_lexicon_core/arcane_lexicon_core.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:markdown/markdown.dart' as md;

/// Raw HTML is never inserted into either host. The Markdown parser supplies
/// text and structure, and shared Arcane widgets handle navigation and input.
List<md.Node> articleNodes(LexiconPage page) {
  var body = page.body.trim().replaceFirst(RegExp(r'^# [^\n]+\n'), '');
  if (page.component != null) {
    body = body.replaceAll(
      RegExp(
        r'^The live preview and code sample above use .*$',
        multiLine: true,
      ),
      '',
    );
  }
  return md.Document(
    extensionSet: md.ExtensionSet.gitHubFlavored,
    encodeHtml: false,
  ).parse(page.id.startsWith('lexicon') ? portableMarkdown(body) : body);
}

class Article extends StatefulWidget {
  final LexiconPage page;
  final ValueChanged<LexiconPage> open;
  const Article({required this.page, required this.open, super.key});
  @override
  State<Article> createState() => _ArticleState();
}

class _ArticleState extends State<Article> {
  late final nodes = articleNodes(widget.page);
  late final demo = componentDemo(widget.page.component);
  ArcaneTheme? previewTheme;

  Widget link(String title, String href) {
    final target = book.resolve(widget.page, href);
    final external = linkDestination(href)?.hasScheme == true;
    if (target == null && !external) return Text(title);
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
        color: TextColor.accent,
        weight: FontWeight.w600,
        decoration: TextDecoration.underline,
        selectable: false,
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
        final color = context.theme.colors.accent;
        yield Text(
          n.text.replaceAll('\n', ' '),
          lineHeight: LineHeight.relaxed,
          family: code ? FontFamily.mono : null,
          size: code ? FontSize.sm : FontSize.base,
          style: code
              ? TextStyle(backgroundColor: Color(color).withAlpha(20))
              : null,
          color: code ? TextColor.accent : null,
          fontStyle: italic ? FontStyle.italic : null,
          decoration: strike ? TextDecoration.lineThrough : null,
          weight: bold ? FontWeight.w700 : null,
        );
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

  Widget prose(List<md.Node> children, {bool bold = false}) => RichText(
    style: const TextStyle(height: 1.62),
    children: spans(children, bold: bold).toList(),
  );

  Widget table(List<md.Node> children) {
    final rows = children
        .whereType<md.Element>()
        .expand((n) => n.children ?? <md.Node>[])
        .whereType<md.Element>()
        .toList();
    if (rows.isEmpty) return const SizedBox.shrink();
    final count = rows.first.children?.length ?? 1;
    final p = context.theme.colors;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: (count * 215.0).clamp(330.0, 1200.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, row) in rows.indexed)
              Container(
                color: Color(i.isEven ? p.surface : p.background),
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 14,
                ),
                child: Row(
                  spacing: 14,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final cell
                        in (row.children ?? <md.Node>[])
                            .whereType<md.Element>())
                      Expanded(
                        child: prose(
                          cell.children ?? [],
                          bold: cell.tag == 'th',
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget blocks(List<md.Node> nodes) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 15,
    children: [for (final n in nodes) block(n)],
  );

  Widget block(md.Node node) {
    if (node is! md.Element) return Text(node.textContent);
    final children = node.children ?? <md.Node>[];
    switch (node.tag) {
      case 'hr':
        return const ArcaneSeparator();
      case 'pre':
        final tag = children
            .whereType<md.Element>()
            .firstOrNull
            ?.attributes['class'];
        return _Code(
          node.textContent.trimRight(),
          tag?.replaceFirst('language-', '') ?? 'Code',
        );
      case 'table':
        return table(children);
      case 'h1':
      case 'h2':
      case 'h3':
      case 'h4':
      case 'h5':
      case 'h6':
        final large = node.tag == 'h1' || node.tag == 'h2';
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            node.textContent,
            role: large ? TextRole.section : TextRole.subsection,
            size: large ? FontSize.xl2 : FontSize.lg,
            weight: FontWeight.w700,
            lineHeight: LineHeight.snug,
            letterSpacing: LetterSpacing.tight,
          ),
        );
      case 'blockquote':
        return Card(fillWidth: true, border: false, child: blocks(children));
      case 'ul':
      case 'ol':
        final start = int.tryParse(node.attributes['start'] ?? '') ?? 1;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            for (final (index, item)
                in children.whereType<md.Element>().indexed)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Text(
                    node.tag == 'ul' ? '•' : '${start + index}.',
                    color: TextColor.accent,
                    lineHeight: LineHeight.relaxed,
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
            spacing: 10,
            children: [
              if (first > 0) prose(children.take(first).toList()),
              blocks(children.sublist(first)),
            ],
          );
        }
        return prose(children);
      default:
        return children.isEmpty ? Text(node.textContent) : prose(children);
    }
  }

  Widget preview(Widget sample, String code) {
    final appearance = ArcaneThemeProvider.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Wrap(
          spacing: 18,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'Live preview',
              role: TextRole.section,
              weight: FontWeight.w700,
              size: FontSize.lg,
            ),
            SizedBox(
              width: 186,
              child: ArcaneSelect(
                ariaLabel: 'Preview theme',
                value: previewTheme?.name ?? 'reader',
                fullWidth: true,
                options: [
                  const ArcaneSelectOption(
                    label: 'Use reader theme',
                    value: 'reader',
                  ),
                  for (final t in ArcaneTheme.presets)
                    ArcaneSelectOption(label: t.name, value: t.name),
                ],
                onChanged: (name) => setState(
                  () => previewTheme = ArcaneTheme.presets
                      .where((t) => t.name == name)
                      .firstOrNull,
                ),
              ),
            ),
          ],
        ),
        ArcaneThemeProvider(
          theme: previewTheme ?? appearance?.theme ?? ArcaneTheme.shadcn,
          brightness: appearance?.brightness ?? Brightness.light,
          highContrast: appearance?.highContrast ?? false,
          reduceMotion: appearance?.reduceMotion ?? false,
          child: Builder(
            builder: (c) => Card(
              fillWidth: true,
              padding: const EdgeInsets.all(18),
              backgroundColor: Color(c.theme.colors.background),
              borderRadius: c.theme.radius,
              borderColor: Color(c.theme.colors.ink).withAlpha(50),
              child: sample,
            ),
          ),
        ),
        _Code(code, 'Arcane UI · Dart'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final code = componentCode(widget.page.component);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        ?themeDemo(widget.page.id),
        if (demo != null && code != null) ...[
          if (nodes.isNotEmpty) block(nodes.first),
          preview(demo!, code),
          ...nodes.skip(1).map(block),
        ] else
          ...nodes.map(block),
      ],
    );
  }
}

class _Code extends StatefulWidget {
  final String source, language;
  const _Code(this.source, this.language);
  @override
  State<_Code> createState() => _CodeState();
}

class _CodeState extends State<_Code> {
  Timer? timeout;
  String? status;
  Future<void> copy() async {
    final response = await context.services.call(Operation.copy, widget.source);
    if (!mounted) return;
    setState(() => status = response.ok ? 'Copied' : 'Copy failed');
    timeout?.cancel();
    timeout = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => status = null);
    });
  }

  @override
  void dispose() {
    timeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final p = theme.colors;
    final branded = theme.name == 'Arcane Docs' && p != Palette.contrast;
    final classic = theme.surfaceStyle == SurfaceStyle.classic;
    final ink = Color(branded ? 0xffe3e1f5 : p.ink);
    final label = classic ? Color(p.onAccent) : ink;
    return Card(
      variant: CardVariant.flat,
      backgroundColor: Color(branded ? 0xff1d1c2d : p.surface),
      fillWidth: true,
      border: !branded,
      padding: EdgeInsets.zero,
      clipContent: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: classic ? Color(p.accent) : null,
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              spacing: 10,
              children: [
                Icon.catalogue(
                  ArcaneIcon.codeXml,
                  tint: Color(
                    branded
                        ? 0xffbdaaff
                        : classic
                        ? p.onAccent
                        : p.textInk(p.accent),
                  ),
                  size: IconSize.sm,
                ),
                Expanded(
                  child: Text(
                    widget.language,
                    style: TextStyle(color: label),
                    size: FontSize.sm,
                    weight: FontWeight.w600,
                  ),
                ),
                Card(
                  variant: CardVariant.ghost,
                  ariaLabel: 'Copy code',
                  onTap: copy,
                  border: false,
                  padding: const EdgeInsets.symmetric(
                    vertical: 13,
                    horizontal: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 7,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon.catalogue(
                        status == 'Copied' ? ArcaneIcon.check : ArcaneIcon.copy,
                        tint: label,
                        size: IconSize.sm,
                      ),
                      Text(
                        status ?? 'Copy',
                        style: TextStyle(color: label),
                        size: FontSize.sm,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            height: 1,
            color: Color(branded ? 0xff39364a : theme.borderColor),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text(
                widget.source,
                role: TextRole.code,
                family: FontFamily.mono,
                size: FontSize.sm,
                lineHeight: LineHeight.relaxed,
                whiteSpace: WhiteSpace.pre,
                style: TextStyle(color: ink),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
