import 'package:markdown/markdown.dart' as md;

/// Mirror Lexicon's ReadingTimeExtension on the generated, frontmatter-free
/// page body. Its fenced examples and inline code can span multiple lines.
String lexiconReadingTime(String body) {
  final prose = body
      .replaceAll(RegExp(r'```[\s\S]*?```'), '')
      .replaceAll(RegExp(r'`[^`]+`'), '')
      .replaceAll(RegExp(r'!\[.*?\]\(.*?\)'), '')
      .replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]+\)'), (m) => m[1]!)
      .replaceAll(RegExp(r'^#+\s*', multiLine: true), '')
      .replaceAllMapped(RegExp(r'[*_]{1,2}([^*_]+)[*_]{1,2}'), (m) => m[1]!)
      .replaceAll(RegExp(r'<[^>]+>'), '');
  final words = RegExp(r'\S+').allMatches(prose).length;
  final minutes = words == 0 ? 1 : (words + 199) ~/ 200;
  return '$minutes min read';
}

/// Keep interactive groups as structured nodes. Plain Markdown consumers
/// can still use [portableMarkdown] to read every panel in document order.
List<md.Node> lexiconArticleNodes(String source, md.Document document) {
  final nodes = <md.Node>[];
  void append(String markdown) {
    if (markdown.trim().isEmpty) return;
    for (final node in document.parse(markdown)) {
      nodes.add(_callout(node));
    }
  }

  final tail = _adapt(source, (text, block, restore) {
    append(restore(text));
    final element = block.element(document, restore);
    if (block.name == 'Icon' || block.name == 'Badge') {
      final row = '${block.name}Row';
      final last = nodes.lastOrNull;
      if (last is md.Element && last.attributes['kind'] == row) {
        last.children!.add(element);
      } else {
        nodes.add(md.Element('lexicon', [element])..attributes['kind'] = row);
      }
    } else {
      nodes.add(element);
    }
  });
  append(tail);
  return nodes;
}

/// Handle keys and paths in place, retaining the surrounding prose.
class LexiconInlineSyntax extends md.InlineSyntax {
  LexiconInlineSyntax() : super(r'<(Kbd|Key|FilePath)>([^<\n]+)</\1>');

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(
      md.Element.text(match[1] == 'FilePath' ? 'filepath' : 'kbd', match[2]!),
    );
    return true;
  }
}

// Read the marker only from the first text node of a real blockquote.
// This leaves ordinary quotes, inline code and fenced examples alone.
final _alertHeading = RegExp(
  r'^\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\][ \t]*([^\n]*)\n?',
);

md.Node _callout(md.Node node) {
  if (node is! md.Element || node.tag != 'blockquote') return node;
  final first = node.children?.firstOrNull;
  if (first is! md.Element || first.tag != 'p') return node;
  final text = first.children?.firstOrNull;
  if (text is! md.Text) return node;
  final marker = _alertHeading.firstMatch(text.textContent);
  if (marker == null) return node;
  final type = marker[1]!;
  final rest = text.textContent.substring(marker.end);
  final body = [if (rest.isNotEmpty) md.Text(rest), ...first.children!.skip(1)];
  return md.Element('lexicon', [
      if (body.isNotEmpty) md.Element('p', body),
      ...node.children!.skip(1),
    ])
    ..attributes.addAll({
      'kind': type[0] + type.substring(1).toLowerCase(),
      'title': marker[2]!.trim(),
      'richCallout': 'false',
    });
}

typedef _EmitBlock = void Function(
  String prose,
  _Block block,
  String Function(String) restore,
);

/// Adapt Lexicon's documentation tags to the reader's GitHub Markdown subset.
/// Preserve source examples exactly, including nested fences in Markdown demos.
String portableMarkdown(String source) => _adapt(source, null);

String _adapt(String source, _EmitBlock? emit) {
  if (!source.contains('<') &&
      !source.contains('@[') &&
      !source.contains('[!')) {
    return source;
  }
  var marker = '\uE000';
  while (source.contains(marker)) {
    marker += '\uE000';
  }
  final literals = <String>[];
  String protect(String value) {
    literals.add(value);
    return '$marker${literals.length - 1};';
  }

  final lines = source.split('\n');
  final text = StringBuffer();
  for (var i = 0; i < lines.length; i++) {
    if (i > 0) text.write('\n');
    final fence = _fence.firstMatch(lines[i])?[1];
    if (fence == null) {
      text.write(lines[i]);
      continue;
    }
    final start = i;
    while (i + 1 < lines.length) {
      final end = _fence.firstMatch(lines[++i]);
      if (end != null && end[1]!.startsWith(fence) && end[2]!.trim().isEmpty) {
        break;
      }
    }
    text.write(protect(lines.sublist(start, i + 1).join('\n')));
  }
  final prose = text
      .toString()
      .replaceAllMapped(_inlineCode, (match) => protect(match[0]!))
      .replaceAllMapped(_alert, (match) {
        if (emit != null) return match[0]!;
        final type = match[1]!;
        return '> **${type[0]}${type.substring(1).toLowerCase()}**';
      })
      .replaceAllMapped(_media, _mediaLink);
  String restore(String markdown) => markdown.replaceAllMapped(
    RegExp('$marker([0-9]+);'),
    (match) => literals[int.parse(match[1]!)],
  );
  return restore(_blocks(prose, emit, restore));
}

final _fence = RegExp(r'^[ \t>]*(`{3,}|~{3,})(.*)$');
final _inlineCode = RegExp(r'(?<![\\`])(`+)(?!`)[\s\S]*?(?<!`)\1(?!`)');
final _alert = RegExp(
  r'^ {0,3}>[ \t]*\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]',
  multiLine: true,
);
final _media = RegExp(
  r'@\[(youtube|twitter|x|image|gif|apng|video|audio|iframe)([^\]\n]*)\]\(([^)\n]+)\)',
);
final _attribute = RegExp(
  r'''([\w.-]+)\s*=\s*(?:"([^"]*)"|'([^']*)'|\{([^}]*)\}|([^\s>]+))''',
);

Map<String, String> _attributes(String raw) => {
  for (final match in _attribute.allMatches(raw))
    match[1]!: match[2] ?? match[3] ?? match[4] ?? match[5]!,
};

String _link(String label, String href) {
  final text = label.replaceAll('[', r'\[').replaceAll(']', r'\]');
  return '[$text](${href.replaceAll(" ", "%20")})';
}

String _mediaLink(Match match) {
  final kind = match[1]!;
  final attrs = _attributes(match[2]!);
  final source = match[3]!.trim();
  final url = switch (kind) {
    'youtube' when RegExp(r'^[\w-]+$').hasMatch(source) =>
      'https://www.youtube.com/watch?v=$source',
    'x' || 'twitter' when RegExp(r'^\d+$').hasMatch(source) =>
      'https://x.com/i/status/$source',
    _ => source,
  };
  final label =
      attrs['caption'] ??
      attrs['alt'] ??
      attrs['title'] ??
      switch (kind) {
        'youtube' => 'Watch on YouTube',
        'twitter' || 'x' => 'View post on X',
        'iframe' => 'Open embedded page',
        _ => 'Open $kind',
      };
  return _link(label, url);
}

// Only recognize the content components. Preserve HTML and Dart type names.
final _tag = RegExp(
  r'(?:^[ \t]*)?<(/?)'
  r'(CardGroup|Card|Tiles|Tile|ResourceGrid|Resource|Banner|Columns|Column|'
  r'Panel|Steps|Step|AccordionGroup|Accordion|Expandable|Badge|Update|Frame|'
  r'FieldGroup|ParamField|ResponseField|Tree(?:\.Folder|\.File)?|Color(?:\.Item)?|'
  r'View|Tooltip|Icon|CodeGroup|Tabs|TabItem|Kbd|Key|FilePath|Endpoint|'
  r'Note|Tip|Warning|Info|Check|Caution|Important)'
  r'''((?:\s+(?:"[^"]*"|'[^']*'|[^"'<>])*?)?)(/?)>''',
  multiLine: true,
);

/// Nested groups are reduced from the inside out. Keep unpaired markup intact.
String _blocks(
  String source,
  _EmitBlock? emit,
  String Function(String) restore,
) {
  final stack = [_Block('', '', const {})];
  void close(_Block block) {
    final parent = stack.last;
    if (emit != null && const {'Kbd', 'Key', 'FilePath'}.contains(block.name)) {
      parent.content.write('${block.opening}${block.content}</${block.name}>');
      return;
    }
    if (emit != null && stack.length == 1 && block.structured) {
      emit(parent.content.toString(), block, restore);
      parent.content.clear();
      return;
    }
    if (emit != null && stack.length > 1) parent.children.add(block);
    parent.content.write(
      block.render(block.name == 'Step' ? ++parent.step : 0),
    );
  }

  var offset = 0;
  for (final tag in _tag.allMatches(source)) {
    stack.last.content.write(source.substring(offset, tag.start));
    offset = tag.end;
    final name = tag[2]!;
    if (tag[1] == '/') {
      if (stack.last.name != name) {
        stack.last.content.write(tag[0]);
        continue;
      }
      close(stack.removeLast());
    } else {
      final block = _Block(name, tag[0]!, _attributes(tag[3]!));
      if (tag[4] == '/') {
        close(block);
      } else {
        stack.add(block);
      }
    }
  }
  stack.last.content.write(source.substring(offset));
  return stack.map((block) => block.opening + block.content.toString()).join();
}

class _Block {
  final String name;
  final String opening;
  final Map<String, String> attributes;
  final content = StringBuffer();
  final children = <_Block>[];
  int step = 0;

  _Block(this.name, this.opening, this.attributes);

  static const groups = {
    'Steps',
    'Tree',
    'Tree.Folder',
    'AccordionGroup',
    'Tabs',
    'CardGroup',
    'Tiles',
    'ResourceGrid',
    'FieldGroup',
    'Color',
    'Columns',
    'Column',
  };

  bool get structured => groups.contains(name)
      ? children.isNotEmpty
      : callouts.contains(name) ||
            const {
              'Accordion',
              'Expandable',
              'Card',
              'Tile',
              'Resource',
              'Panel',
              'Banner',
              'Update',
              'Frame',
              'View',
              'Endpoint',
              'Tooltip',
              'Icon',
              'Badge',
              'CodeGroup',
              'ParamField',
              'ResponseField',
              'Color.Item',
            }.contains(name);

  static const callouts = {
    'Note',
    'Info',
    'Tip',
    'Check',
    'Warning',
    'Caution',
    'Important',
  };

  md.Element element(md.Document document, String Function(String) restore) {
    return md.Element('lexicon', [
        if (groups.contains(name) && children.isNotEmpty)
          for (final child in children) child.element(document, restore)
        else
          ...document.parse(restore(content.toString().trim())),
      ])
      ..attributes.addAll({
        ...attributes,
        'kind': name,
        if (callouts.contains(name)) 'richCallout': 'true',
      });
  }

  String render(int number) {
    final a = attributes;
    final body = content.toString().trim();
    final title = a['title'] ?? a['label'] ?? '';
    final href = a['href'];
    final heading = href != null
        ? _link(title.isEmpty ? href : title, href)
        : title.isEmpty
        ? ''
        : '**$title**';
    String join(String label, [String separator = ' ']) =>
        [label, body].where((s) => s.isNotEmpty).join(separator);

    switch (name) {
      case 'Card' || 'Tile' || 'Resource':
        final label = a['title'] != null && a['label'] != null
            ? " (${a['label']})"
            : '';
        return '- ${join("$heading$label", " — ")}';
      case 'Step':
        return '$number. ${join(heading, " — ")}';
      case 'TabItem' ||
          'Accordion' ||
          'Expandable' ||
          'Panel' ||
          'View' ||
          'Banner' ||
          'CodeGroup':
        return '\n${join(heading, "\n\n")}\n';
      case 'Note' ||
          'Tip' ||
          'Warning' ||
          'Info' ||
          'Check' ||
          'Caution' ||
          'Important':
        final label = title.isEmpty || title == name ? name : '$name — $title';
        return join(
          '**$label**',
          '\n',
        ).split('\n').map((s) => '> $s').join('\n');
      case 'Update':
        final date = a['date'];
        return join(date == null ? heading : '$heading ($date)', '\n\n');
      case 'Frame':
        return [
          heading,
          body,
          if (a['caption'] case final String caption) '*$caption*',
        ].where((s) => s.isNotEmpty).join('\n\n');
      case 'ParamField' || 'ResponseField':
        final location = [
          'query',
          'body',
          'path',
          'header',
          'cookie',
        ].where(a.containsKey).firstOrNull;
        final key = a[location] ?? a['name'] ?? title;
        final details = [
          ?location,
          if (name == 'ResponseField') 'response',
          if (a['type'] case final String type) type,
          if (a['required'] == 'true') 'required',
        ];
        final suffix = details.isEmpty ? '' : ' (${details.join(", ")})';
        return join('- `$key`$suffix', ' — ');
      case 'Tree.Folder':
        final folder = a['name'] ?? title;
        return join('- `$folder/`', '\n').replaceAll('\n', '\n  ');
      case 'Tree.File':
        return '- `${a['name'] ?? title}`';
      case 'Color.Item':
        return '- $title `${a['value'] ?? body}`';
      case 'Endpoint':
        return '- `${a['method'] ?? "GET"} ${a['path'] ?? body}`';
      case 'Icon':
        return '- Icon `${a['name'] ?? body}`';
      case 'Badge':
        return '**$body**';
      case 'Kbd' || 'Key' || 'FilePath':
        return '`$body`';
      case 'Tooltip':
        return a['tip'] == null ? body : "$body (${a['tip']})";
      default:
        return body;
    }
  }
}
