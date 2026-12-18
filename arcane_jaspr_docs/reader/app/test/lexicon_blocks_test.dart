import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/lexicon_blocks.dart';
import 'package:arcane_docs/lexicon_markdown.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:test/test.dart';

List<md.Element> blocks(String path) =>
    articleNodes(book.pages.singleWhere((p) => p.id == 'lexicon/$path'))
        .whereType<md.Element>()
        .where((n) => n.tag == 'lexicon')
        .toList();

Widget render(md.Element node, {double viewportWidth = 1440}) => lexiconBlock(
  node,
  lexiconStyles.first.light,
  const TextStyle(),
  (nodes) => Text(nodes.map((n) => n.textContent).join()),
  viewportWidth: viewportWidth,
);

StateBinding mount(StatefulWidget w) {
  final context = BuildContext(
    (_) => null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );
  final binding = StateBinding(w, context, (apply) => apply());
  addTearDown(binding.dispose);
  return binding;
}

void main() {
  test('published tabs switch panels and honor a non-first default', () {
    final tab = blocks('features/rich-markdown')
        .singleWhere((n) => n.attributes['kind'] == 'Tabs');
    final binding = mount(render(tab) as ArcaneTabs);
    ArcaneTabBar bar() => binding.build() as ArcaneTabBar;
    expect(bar().tabs.map((t) => t.label), ['First', 'Second']);
    expect((bar().panel as Text).data, 'First tab content');
    bar().onChanged(1);
    expect((bar().panel as Text).data, 'Second tab content');
    tab.attributes['defaultValue'] = 'two';
    expect((render(tab) as ArcaneTabs).initialIndex, 1);
  });

  test(
    'steps, independently expandable sections and tree preserve metadata',
    () {
      final rich = blocks('features/rich-markdown');
      md.Element group(String kind) =>
          rich.singleWhere((n) => n.attributes['kind'] == kind);
      final steps = group('Steps');
      expect((render(steps) as Column).children, hasLength(3));
      expect(steps.children![1].textContent, contains('_section.json5'));
      final accordion = render(group('AccordionGroup')) as ArcaneAccordion;
      expect(accordion.allowMultiple, isTrue);
      expect(accordion.items.map((i) => i.defaultOpen), [false, true]);
      expect(
        (render(
          group('Expandable'),
        ) as ArcaneAccordion).items.single.defaultOpen,
        isFalse,
      );
      final tree = render(group('Tree')) as Column;
      final folder = tree.children.single as ArcaneDisclosure;
      expect(folder.open, isTrue);
      expect((folder.summary as Text).data, 'content');
      expect(
        ((folder.child as Padding).child as Column).children,
        hasLength(3),
      );
      final state = mount(folder);
      Collection branch() => state.build() as Collection;
      expect(branch().children, hasLength(2));
      (branch().children.first as DisclosureTrigger).onPressed();
      expect(branch().children, hasLength(1));
    },
  );

  test(
    'Step markers stack at 700px and connect only between desktop steps',
    () {
      final steps = blocks('features/rich-markdown')
          .singleWhere((n) => n.attributes['kind'] == 'Steps');
      final phone = render(steps, viewportWidth: 700) as Column;
      expect(phone.spacing, 14.4);
      for (final (i, entry) in phone.children.cast<Column>().indexed) {
        final marker = entry.children.first as Container;
        expect(marker.width, 31.2);
        expect(marker.decoration, isNull);
        expect((marker.child as Text).data, '${i + 1}');
        expect(entry.children.last, isA<Padding>());
      }
      final desktop = render(steps, viewportWidth: 701) as Column;
      final rows = desktop.children.cast<Stack>();
      expect(
        rows.expand((s) => s.children.whereType<Positioned>()),
        hasLength(2),
      );
      expect(rows.last.children, hasLength(1));
      final first = (rows.first.children.first as Padding).child as Row;
      expect((first.children.first as Container).width, 33.6);
      expect(first.spacing, 16.8);
      final connector = rows.first.children.last as Positioned;
      expect(
        (connector.left, connector.top, connector.bottom),
        (16.8, 37.6, 0),
      );
    },
  );

  test('Rich groups have enclosing rules and distinguish required fields', () {
    final examples = blocks('reference/components');
    for (final kind in [
      'CardGroup',
      'Tiles',
      'ResourceGrid',
      'FieldGroup',
      'Color',
    ]) {
      final node = examples.singleWhere((n) => n.attributes['kind'] == kind);
      final rows = (render(node) as Column).children;
      expect(rows, hasLength(node.children!.length * 2 + 1));
      for (var i = 0; i < rows.length; i += 2) {
        expect((rows[i] as Container).height, 1, reason: kind);
      }
      if (kind == 'FieldGroup') {
        final field = (rows[1] as Padding).child as Column;
        final labels = field.children.first as Wrap;
        final required = (labels.children.last as Padding).child as Text;
        expect(required.data, 'REQUIRED');
        expect(required.style!.color!.value, 0xffef4444);
      }
    }
  });

  test('GitHub callouts and component tags retain custom titles and inline Markdown', () {
    final notes = blocks('features/callouts');
    expect(notes, hasLength(13));
    expect(notes[5].attributes, {
      'kind': 'Warning',
      'title': 'Java 21 Required',
    });
    expect(notes[5].textContent, startsWith('Arcane Lexicon tooling'));
    expect(notes.last.attributes['title'], 'Tag Important');
    expect(notes.last.textContent, 'Important style variant.');
    expect(notes.map(render), everyElement(isA<Column>()));
    final parsed = lexiconArticleNodes(
      '> Plain quote\n\n> [!NOTE]\n> A **bold** note.\n\n```md\n<Warning>Literal</Warning>\n```',
      md.Document(),
    ).cast<md.Element>();
    expect(parsed.map((n) => n.tag), ['blockquote', 'lexicon', 'pre']);
    final p = parsed[1].children!.single as md.Element;
    expect(p.children!.whereType<md.Element>().single.tag, 'strong');
    expect(parsed.last.textContent, contains('Literal'));
  });

  test('links wrap the entire row and leave static tiles alone', () {
    final rich = blocks('features/rich-markdown');
    final links = <String, String>{};
    Widget makeRow(md.Element node) => lexiconBlock(
      node,
      lexiconStyles.first.light,
      const TextStyle(),
      (nodes) => Text(nodes.first.textContent),
      viewportWidth: 1440,
      link: (title, href, child) {
        links[title] = href;
        return Card(child: child);
      },
    );
    for (final node in rich) {
      makeRow(node);
    }
    expect(links, {
      'Installation': '/guide/basics/installation',
      'SiteConfig': '/reference/site-config',
      'GitHub': 'https://github.com/ArcaneArts/arcane_lexicon',
      'Internal Link': '/reference/components',
      'External Link': 'https://docs.page/schultek/jaspr',
      'Read the Guide': '/guide/basics/configuration',
    });
  });

  test(
    'Columns uses the viewport breakpoint and honors the requested count',
    () {
      final node = blocks('reference/components')
          .singleWhere((n) => n.attributes['kind'] == 'Columns');
      ResponsiveGrid grid(double width) =>
          render(node, viewportWidth: width) as ResponsiveGrid;
      expect(node.attributes['cols'], '2');
      expect(grid(900).columns!.at(600), 1);
      expect(grid(901).columns!.at(600), 2);
      expect(grid(1440).children, hasLength(2));
      expect(grid(1440).spacing, 14.4);

      node.attributes.remove('cols');
      expect(grid(1440).columns!.at(1024), 2);
      for (final (raw, expected) in [
        ('invalid', 2),
        ('0', 1),
        ('1', 1),
        ('3', 3),
        ('4', 4),
        ('9', 4),
      ]) {
        node.attributes['cols'] = raw;
        expect(grid(1440).columns!.at(520), expected, reason: raw);
        expect(grid(900).columns!.at(800), 1, reason: raw);
      }
    },
  );

  test(
    'published samples preserve swatches, field metadata and both code fences',
    () {
      final rich = blocks('features/rich-markdown');
      md.Element group(String name) =>
          rich.singleWhere((n) => n.attributes['kind'] == name);
      final colors = render(group('Color')) as Column;
      final swatches = colors.children.whereType<Row>().map(
        (row) => (row.children.first as Container).color!.value,
      );
      expect(swatches, [0xff3b82f6, 0xff22c55e, 0xfff59e0b, 0xffef4444]);
      final fields = group('FieldGroup').children!.cast<md.Element>();
      expect(fields.first.attributes['query'], 'page');
      expect(fields.last.attributes['kind'], 'ResponseField');
      expect(fields.last.attributes['required'], 'true');
      final badges = render(group('BadgeRow')) as Wrap;
      expect(
        badges.children.cast<ArcaneStatusBadge>().map((badge) => badge.status),
        [
          StatusType.info,
          StatusType.success,
          StatusType.warning,
          StatusType.error,
        ],
      );
      final icons = render(group('IconRow')) as Wrap;
      expect(icons.children.cast<Icon>().map((icon) => icon.label), [
        'server',
        'palette',
        'lightbulb',
      ]);
      expect(
        (render(group('Tooltip')) as ArcaneTooltip).text,
        contains('native title'),
      );
      final code = group('CodeGroup').children!.cast<md.Element>();
      expect(code.map((n) => n.tag), ['pre', 'pre']);
      expect(code.map((n) => n.textContent.trim()), [
        'jaspr serve',
        'jaspr build --dart-define=BASE_URL=/docs',
      ]);
    },
  );

  test('keyboard shortcuts remain inline alongside literal code examples', () {
    final nodes = articleNodes(
      book.pages.singleWhere((p) => p.id == 'lexicon/reference/components'),
    ).whereType<md.Element>();
    final sentence = nodes.singleWhere(
      (n) => n.tag == 'p' && n.textContent.startsWith('Press '),
    );
    expect(sentence.textContent, 'Press ⌘ + K to focus search.');
    expect(sentence.children!.whereType<md.Element>().map((n) => n.tag), [
      'kbd',
      'kbd',
    ]);
    expect(
      nodes.where((n) => n.tag == 'pre' && n.textContent.contains('<Kbd>')),
      hasLength(1),
    );
  });

  test('literal reference examples produce one live group each', () {
    final examples = blocks('reference/components');
    for (final kind in [
      'CardGroup',
      'Tiles',
      'ResourceGrid',
      'Columns',
      'FieldGroup',
      'Panel',
      'Frame',
      'Banner',
      'Color',
      'CodeGroup',
      'Steps',
      'AccordionGroup',
      'Expandable',
      'Tree',
      'Tabs',
    ]) {
      expect(
        examples.where((n) => n.attributes['kind'] == kind),
        hasLength(1),
        reason: kind,
      );
    }
  });
}
