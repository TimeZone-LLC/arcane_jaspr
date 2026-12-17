/// Adapt Lexicon's documentation tags to the reader's GitHub Markdown subset.
/// Preserve source examples exactly, including nested fences in Markdown demos.
String portableMarkdown(String source) {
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
        final type = match[1]!;
        return '> **${type[0]}${type.substring(1).toLowerCase()}**';
      })
      .replaceAllMapped(_media, _mediaLink);
  final markdown = _blocks(prose);
  return markdown.replaceAllMapped(
    RegExp('$marker([0-9]+);'),
    (match) => literals[int.parse(match[1]!)],
  );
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
String _blocks(String source) {
  final stack = [_Block('', '', const {})];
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
      final block = stack.removeLast();
      final number = name == 'Step' ? ++stack.last.step : 0;
      stack.last.content.write(block.render(number));
    } else {
      final block = _Block(name, tag[0]!, _attributes(tag[3]!));
      if (tag[4] == '/') {
        stack.last.content.write(block.render(0));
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
  int step = 0;

  _Block(this.name, this.opening, this.attributes);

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
