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

Widget render(
  md.Element node, {
  double viewportWidth = 1440,
  OriginalChrome? style,
}) => lexiconBlock(
  node,
  style ?? lexiconStyles.first.light,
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
    ArcaneTabs tabs() {
      final slot = render(tab) as PlatformSlot;
      expect(slot.slot, lexiconTabsSlot);
      return slot.fallback as ArcaneTabs;
    }

    final binding = mount(tabs());
    ArcaneTabBar bar() => binding.build() as ArcaneTabBar;
    expect(bar().tabs.map((t) => t.label), ['First', 'Second']);
    expect((bar().panel as Text).data, 'First tab content');
    bar().onChanged(1);
    expect((bar().panel as Text).data, 'Second tab content');
    tab.attributes['defaultValue'] = 'two';
    expect(tabs().initialIndex, 1);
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
      expect((tree.children.first as Container).height, 1);
      final entry = (tree.children.last as Column).children.last as Padding;
      final folder = (entry.child as Column).children.first as ArcaneDisclosure;
      expect(folder.open, isTrue);
      final summary = (folder.summary as Padding).child as Container;
      expect((summary.child as Text).data, 'content');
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

  test('Tree files use list margins, terminal markers and full icon lines', () {
    final tree = blocks('features/rich-markdown')
        .singleWhere((n) => n.attributes['kind'] == 'Tree');
    for (final (id, margin) in [
      ('ascii', 0.0),
      ('minimalism', 8.0),
      ('neon', 4.0),
      ('neubrutalism', 0.0),
    ]) {
      final style = lexiconStyles.firstWhere((s) => s.id == id).light;
      final folder = render(
        tree.children!.first as md.Element,
        style: style,
      ) as ArcaneDisclosure;
      expect(folder.showTreeLines, isFalse);
      final branch = (folder.child as Padding).child as Column;
      expect(branch.spacing, 4.8);
      final item = branch.children.first as Column;
      if (id == 'ascii') {
        expect((item.children.first as Text).data, '+');
      } else {
        expect(item.children, hasLength(1));
      }
      final inset = item.children.last as Padding;
      expect(inset.padding!.bottom, margin);
      final file = (inset.child as Padding).child as Column;
      final row = file.children.first as Row;
      expect((row.children.first as SizedBox).height, style.bodyLineHeight);
      final name = (row.children.last as Expanded).child as Text;
      expect(name.data, 'index.md');
      expect(name.style!.fontSize, 13.44);
    }
  });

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

  test('Endpoint methods stack above their path through 640px', () {
    final endpoints = blocks('reference/components')
        .where((node) => node.attributes['kind'] == 'Endpoint');
    expect(endpoints, hasLength(2));
    for (final endpoint in endpoints) {
      final phone = render(endpoint, viewportWidth: 640) as Container;
      final desktop = render(endpoint, viewportWidth: 641) as Container;
      expect(phone.decoration!.border!.width, 1);
      final parts = (phone.child as Column).children;
      final method = (parts.first as Padding).child as Text;
      final path = (parts.last as Padding).child as Text;
      expect(method.data, endpoint.attributes['method']);
      expect(path.data, endpoint.attributes['path']);
      expect((parts[1] as Container).height, 1);
      final row = (desktop.child as Stack).children.first as Row;
      expect((row.children.first as SizedBox).width, 72);
      expect(row.children.last, isA<Expanded>());
    }
  });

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
        expect(required.role, TextRole.paragraph);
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
      'richCallout': 'false',
    });
    expect(notes[5].textContent, startsWith('Arcane Lexicon tooling'));
    expect(notes.last.attributes['title'], 'Tag Important');
    expect(notes.last.attributes['richCallout'], 'true');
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

  test(
    'Markdown alerts and rich callouts follow their own spacing and frames',
    () {
      final notes = blocks('features/callouts');
      final minimal = lexiconStyles
          .firstWhere((s) => s.id == 'minimalism')
          .light;
      final bold = lexiconStyles.firstWhere((s) => s.id == 'neubrutalism').dark;
      for (final (node, rich) in [(notes.first, false), (notes[6], true)]) {
        final edges = render(node, style: minimal) as Column;
        final panel = edges.children[1] as Padding;
        expect(panel.padding!.top, rich ? 14.4 : 11.2);
        final content = panel.child as Column;
        expect(content.spacing, rich ? 10.4 : 20);
        final description = content.children.last as Text;
        expect(description.style!.fontSize, 14);
        expect(description.style!.height, rich ? 1.625 : 1.55);
        final card = render(node, style: bold) as Container;
        final decoration = card.decoration!;
        expect(decoration.border!.width, rich ? 3 : 4);
        expect(
          decoration.border!.color.value,
          rich ? bold.controlBorder : bold.tokens.info,
        );
        expect(decoration.boxShadow!.single.offsetX, rich ? 5 : 3);
        expect(card.padding!.left, rich ? 17.6 : 0);
      }
    },
  );

  test('rich callout descriptions preserve literal backticks', () {
    final note = blocks('reference/components')
        .singleWhere((n) => n.attributes['title'] == 'Pro Tip');
    final style = lexiconStyles.firstWhere((s) => s.id == 'ascii').light;
    final frame = render(note, style: style) as Column;
    final panel = frame.children[1] as Padding;
    final text = (panel.child as Column).children.last as Text;
    expect(text.data, 'Use `title` to override the default heading text.');
    expect(text.style!.fontSize, 14);
    expect(text.style!.height, 1.625);
  });

  test('quotes keep paragraphs, themed borders and inline emphasis', () {
    final quote = articleNodes(
      book.pages.singleWhere((p) => p.id == 'lexicon/features/typography'),
    ).whereType<md.Element>().singleWhere((n) => n.tag == 'blockquote');
    late List<md.Node> rendered;
    Widget make(String id) => lexiconBlockquote(
      quote,
      lexiconStyles.firstWhere((s) => s.id == id).light,
      (nodes) {
        rendered = nodes;
        return Text(nodes.map((n) => n.textContent).join());
      },
    );
    final minimal = make('minimalism') as Container;
    expect(minimal.padding!.bottom, 36);
    expect(minimal.decoration!.border!.width, 1);
    final bold = make('neubrutalism') as Container;
    expect(bold.decoration!.border!.width, 3);
    expect(bold.decoration!.color!.value, 0xff74b9ff);
    for (final id in ['neon', 'shadcn']) {
      final italic = make(id) as Stack;
      expect((italic.children.last as Positioned).width, 4);
      expect(rendered, hasLength(2));
      for (final p in rendered.cast<md.Element>()) {
        expect((p.children!.single as md.Element).tag, 'em');
      }
      expect(rendered.map((n) => n.textContent).join(), quote.textContent);
    }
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
      final badges = group('BadgeRow');
      final row = render(badges) as RichText;
      expect(row.children.cast<Text>().map((label) => label.data), [
        'Info',
        ' ',
        'Success',
        ' ',
        'Warning',
        ' ',
        'Danger',
      ]);
      expect(
        (render(badges.children!.first as md.Element) as Text).data,
        'Info',
      );
      expect(
        badges.children!.cast<md.Element>().map(
          (badge) => badge.attributes['color'],
        ),
        ['info', 'success', 'warning', 'danger'],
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
    final path = nodes
        .where((node) => node.tag == 'p')
        .expand((node) => node.children!.whereType<md.Element>())
        .singleWhere((node) => node.tag == 'filepath');
    expect(path.textContent, 'content/reference/components.md');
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

  test('panel and frame titles preserve the dark theme baseline', () {
    final examples = blocks('reference/components');
    EdgeInsets insets(String kind, OriginalChrome style) {
      final node = examples.singleWhere((n) => n.attributes['kind'] == kind);
      final group = render(node, style: style) as Column;
      return (group.children[1] as Padding).padding!;
    }

    for (final preset in lexiconStyles) {
      final shift = ['shadcn', 'neon'].contains(preset.id) ? 1.0 : 0.0;
      expect(
        insets('Panel', preset.dark).top,
        closeTo(insets('Panel', preset.light).top + shift, .001),
      );
      expect(
        insets('Frame', preset.dark).bottom,
        closeTo(insets('Frame', preset.light).bottom - shift, .001),
      );
    }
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
