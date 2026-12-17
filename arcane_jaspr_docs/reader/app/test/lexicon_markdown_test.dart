import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/lexicon_markdown.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:test/test.dart';

String page(String id) =>
    portableMarkdown(book.pages.singleWhere((p) => p.id == 'lexicon/$id').body);

Iterable<md.Element> elements(List<md.Node> children) sync* {
  for (final node in children.whereType<md.Element>()) {
    yield node;
    if (node.tag != 'code') yield* elements(node.children ?? []);
  }
}

List<md.Element> parse(String text) => elements(
  md.Document(
    extensionSet: md.ExtensionSet.gitHubFlavored,
    encodeHtml: false,
  ).parse(text),
).toList();

void main() {
  test('live blocks become readable links, steps, tabs, fields and trees', () {
    final source = page('features/rich-markdown');
    expect(source, isNot(matches(RegExp(r'</?[A-Z]'))));
    final nodes = parse(source);
    final links = nodes
        .where((e) => e.tag == 'a')
        .map((e) => e.attributes['href']);
    expect(
      links,
      containsAll([
        '/guide/basics/installation',
        '/guide/basics/configuration',
        '/reference/components',
        'https://docs.page/schultek/jaspr',
      ]),
    );
    expect(nodes.singleWhere((e) => e.tag == 'ol').children, hasLength(3));
    expect(
      nodes.where((e) => e.tag == 'pre').map((e) => e.textContent.trim()),
      ['jaspr serve', 'jaspr build --dart-define=BASE_URL=/docs'],
    );
    for (final text in [
      'First tab content',
      'Second tab content',
      'This uses the native title tooltip.',
      '2026-03-03',
      'Optional caption text.',
      'Grouped collapsible content.',
      'query, number, required',
      'response, array, required',
      '#3b82f6',
      'content/',
      'guide/basics/installation.md',
      'Tile with no `href`',
    ]) {
      expect(source, contains(text));
    }
  });

  test('resources, keys and endpoints coexist with their literal examples', () {
    final source = page('reference/components');
    expect(source, contains('Press `⌘` + `K` to focus search.'));
    expect(source, contains('`content/reference/components.md`'));
    expect(source, contains('`GET /api/docs/search-index.json`'));
    expect(
      source,
      contains('[Authoring Guide](/guide/basics/configuration) (Guide)'),
    );
    expect(source, contains('<Resource title="Authoring Guide"'));
    expect(source, contains('<CodeGroup title="CLI">'));
    expect(source, contains('**CLI**'));
  });

  test('both callout forms retain type, custom title and message', () {
    final source = page('features/callouts');
    final quotes = parse(source)
        .where((node) => node.tag == 'blockquote')
        .toList();
    expect(quotes, hasLength(13));
    expect(quotes[5].textContent, contains('Java 21 Required'));
    expect(quotes[5].textContent, contains('Arcane Lexicon tooling'));
    expect(quotes.last.textContent, contains('Tag Important'));
    expect(quotes.last.textContent, contains('Important style variant'));
    expect(source, contains('`<Warning>`'));
  });

  test('media URLs are portable and embed source examples remain literal', () {
    final source = page('features/media');
    final links = parse(source)
        .where((e) => e.tag == 'a')
        .map((e) => e.attributes['href']);
    expect(
      links,
      containsAll([
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
        'https://x.com/i/status/1215212801876090880',
      ]),
    );
    expect(source, contains('@[youtube autoplay muted](VIDEO_ID)'));
    expect(
      portableMarkdown('@[image alt="Logo"](logo.png)'),
      '[Logo](logo.png)',
    );
  });

  test('fences and code spans are untouched while adjacent tags convert', () {
    const literal = '''````markdown
<CodeGroup>
```dart
<Badge>Info</Badge>
```
</CodeGroup>
````

~~~
> [!WARNING]
@[youtube](abc)
~~~

`` <Kbd>`</Kbd> `` and `<Note>` plus `@[twitter](42)`''';
    expect(
      portableMarkdown('$literal <Badge>Live</Badge>'),
      '$literal **Live**',
    );
    const unclosed = '```md\n<Tip>Leave alone</Tip>';
    expect(portableMarkdown(unclosed), unclosed);
  });
}
