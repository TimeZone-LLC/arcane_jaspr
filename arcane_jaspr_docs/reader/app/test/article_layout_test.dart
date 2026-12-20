import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

({Column article, Column content, BuildContext context}) render(
  String slug,
  String style, {
  double width = 1440,
}) {
  final index = slug == 'lexicon/docs';
  final page = book.pages.firstWhere(
    (page) => page.id == (index ? 'lexicon' : slug),
  );
  final styles = slug.startsWith('lexicon') ? lexiconStyles : originalStyles;
  final preset = styles.firstWhere((s) => s.id == style);
  final article = Article(
    page: page,
    viewportWidth: width,
    showcase: !index,
    open: (_) {},
  );
  final context = BuildContext(
    (type) => type == Theme
        ? Theme(data: preset.themeFor(false), child: article)
        : null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );
  final state = StateBinding(article, context, (apply) => apply());
  addTearDown(state.dispose);
  final root = state.build() as Column;
  final body = root.children.last;
  Widget? content = body;
  if (body is Align) {
    final measure = body.child;
    if (measure is PlatformSlot<({OriginalChrome style, Widget child})>) {
      expect(measure.slot, same(lexiconProse));
      final fallback = measure.fallback as Container;
      expect(fallback.child, same(measure.data.child));
      expect(fallback.constraints!.maxWidth, measure.data.style.proseWidth);
      content = measure.data.child;
    } else {
      content = (measure as Container).child;
    }
  }
  return (article: root, content: content as Column, context: context);
}

void main() {
  test('horizontal rules keep both margins and the stylesheet thickness', () {
    for (final (theme, thickness) in [('shadcn', 1), ('neubrutalism', 3)]) {
      final blocks = render('jaspr/docs/why-jaspr', theme).content.children;
      final next = blocks.indexWhere(
        (b) => b is ScrollTarget && b.id == 'SEO and Discoverability',
      );
      expect((blocks[next - 3] as SizedBox).height, 32);
      expect((blocks[next - 2] as Container).height, thickness);
      expect(
        (blocks[next - 1] as SizedBox).height,
        theme == 'shadcn' ? 32 : 68,
      );
    }
  });

  test('ASCII numbered lists leave space after the period', () {
    final blocks = render('jaspr/docs/why-jaspr', 'ascii').content.children;
    final next = blocks.indexWhere(
      (b) => b is ScrollTarget && b.id == 'Keeping Both',
    );
    final list =
        ((blocks[next - 2] as Align).child as Container).child as Column;
    final number = (list.children.first as Row).children.first as SizedBox;
    expect((number.child as Text).data, '1.');
    expect(number.width, 24);
  });

  test('subheadings follow their permalink baseline within the line', () {
    for (final (theme, top) in [('shadcn', 3), ('neon', 1), ('win95', 7)]) {
      final blocks = render('jaspr/docs/installation', theme).content.children;
      final target = blocks.whereType<ScrollTarget>().singleWhere(
        (b) => b.id == 'Prerequisites',
      );
      final line = (target.child as Padding).child as Container;
      expect(line.padding!.top, top);
    }
  });

  test('repeated Usage headings have independent scroll targets', () {
    final blocks = render('jaspr/docs/styles/typography', 'ascii').content;
    final targets = blocks.children.whereType<ScrollTarget>().map((e) => e.id);
    expect(targets.where((id) => id.startsWith('Usage')), hasLength(9));
    expect(targets.toSet(), hasLength(targets.length));
  });

  test('Lexicon strong emphasis follows the theme at both widths', () {
    for (final width in [375.0, 1440.0]) {
      for (final (theme, weight) in [
        ('ascii', FontWeight.w700),
        ('neubrutalism', FontWeight.w800),
        ('shadcn', FontWeight.w600),
        ('minimalism', FontWeight.w600),
        ('neon', FontWeight.w600),
      ]) {
        final view = render(
          'lexicon/guide/basics/installation',
          theme,
          width: width,
        );
        final first = view.content.children.first;
        final paragraph = first is Align
            ? (first.child as Container).child
            : first;
        final emphasis = (paragraph as RichText).children
            .whereType<Text>()
            .singleWhere((t) => t.data == 'breadcrumbs');
        expect(emphasis.style!.fontWeight, weight, reason: '$theme at $width');
      }
    }
  });

  test('Lexicon index uses the article width without the home demo', () {
    for (final theme in ['shadcn', 'minimalism', 'neon']) {
      final index = render('lexicon/docs', theme, width: 1160);
      expect(index.article.children.single, same(index.content));
      final page = render('lexicon/features/navigation', theme, width: 1160);
      expect(page.article.children.last, isA<Align>());
    }
  });

  test('Lexicon index Tip keeps alert metrics on both inline links', () {
    for (final theme in ['neon', 'shadcn', 'minimalism', 'ascii']) {
      final view = render('lexicon/docs', theme, width: 375);
      final alert = view.content.children.last as Column;
      final inner = (alert.children[1] as Padding).child as Column;
      final paragraph = (inner.children.last as Column).children.single;
      final tip =
          (paragraph is Align
                  ? (paragraph.child as Container).child
                  : paragraph)
              as RichText;
      final links = tip.children.whereType<Card>();
      expect(links.map((link) => link.href), [
        '#/lexicon/guide/basics/installation',
        '#/lexicon/features/rich-markdown',
      ]);
      for (final part in tip.children) {
        final text = (part is Card ? part.child : part) as Text;
        expect(text.style!.fontSize, 14, reason: theme);
        expect(text.style!.height, 1.55, reason: theme);
        if (part is Card) {
          expect(
            text.style!.decoration,
            theme == 'neon' ? TextDecoration.none : TextDecoration.underline,
          );
        }
      }
    }
  });

  test(
    'Lexicon Home keeps the index intro before the showcase and sections',
    () {
      for (final theme in lexiconStyles.map((s) => s.id).toSet()) {
        final view = render('lexicon', theme, width: 320);
        final children = view.article.children;
        final intro = children.first;
        final paragraph = intro is Align
            ? (intro.child as Container).child
            : intro;
        final initial = (paragraph as RichText).children.first as Text;
        expect(initial.data, 'Arcane Lexicon', reason: theme);
        expect(children[2], isA<StatefulWidget>(), reason: theme);
        final sections = view.content.children;
        expect(sections.first, isA<ScrollTarget>());
        expect(sections.whereType<ScrollTarget>().map((s) => s.id), [
          'Quick Start',
          'Current Built-In Capabilities',
          'Explore Documentation',
        ]);
        final table = sections
            .map((child) => child is Padding ? child.child : child)
            .whereType<ProseTable>()
            .single;
        expect(table.wrapCode, isTrue, reason: theme);
        expect(table.shrinkWrap, theme == 'ascii', reason: theme);
      }
    },
  );

  test('Lexicon paragraph and list spacing follow the active stylesheet', () {
    for (final (theme, gap, paragraph) in [
      ('minimalism', 8, 20),
      ('shadcn', 8, 20),
      ('neon', 4, 16),
      ('ascii', 0, 0),
      ('neubrutalism', 0, 0),
    ]) {
      final view = render('lexicon/features/navigation', theme);
      final blocks = [
        for (final child in view.content.children)
          if (child case Align(child: Container(:final child)))
            child
          else
            child,
      ];
      final lists = blocks.whereType<Column>().where(
        (c) => c.children.first is Row,
      );
      expect(lists.map((list) => list.spacing), [gap, gap], reason: theme);
      final index = blocks.indexOf(lists.last);
      expect((blocks[index - 1] as SizedBox).height, paragraph, reason: theme);
    }
  });

  test('bold subheadings retain inner margins and responsive text size', () {
    for (final width in [375.0, 1440.0]) {
      final view = render(
        'jaspr/docs/installation',
        'neubrutalism',
        width: width,
      );
      final blocks = view.content.children;
      final index = blocks.indexWhere(
        (b) => b is ScrollTarget && b.id == 'Prerequisites',
      );
      final wrapper = (blocks[index] as ScrollTarget).child as Padding;
      expect(wrapper.padding!.top, 28);
      expect(wrapper.padding!.bottom, 12);
      expect((blocks[index - 1] as SizedBox).height, 16 + 25.6);
      final line = (wrapper.child as Padding).child as Container;
      final heading = (line.child as Column).children.single as Text;
      expect(heading.data, 'Prerequisites');
      expect(heading.style!.fontSize, width == 375 ? 24 : 32);
    }
  });

  test('Lexicon tables reserve the first heading margin and cell padding', () {
    final view = render('lexicon/features/tables', 'shadcn');
    final article = view.article.children;
    expect((article[article.length - 2] as SizedBox).height, 32);
    final layout = view.content.children.whereType<LayoutBuilder>().first;
    final scroll = layout.builder(
      view.context,
      const BoxConstraints(maxWidth: 520),
    ) as SingleChildScrollView;
    final table = scroll.child as Container;
    expect(table.width, 520);
    expect(table.decoration!.border!.width, 1);
    final rows = table.child as Column;
    final header = (rows.children.first as Container).child as Row;
    final cell = (header.children.first as Expanded).child as Padding;
    expect(cell.padding!.top, 12);
    expect(cell.padding!.bottom, 12);
  });

  test('demo insets and stage heights follow the original viewport rules', () {
    for (final (theme, width, expectedHeight, inset) in [
      ('shadcn', 375.0, 182, 24),
      ('neucomic', 375.0, 220, 44),
      ('neubrutalism', 1000.0, 280, 44),
      ('neubrutalism', 1440.0, 360, 44),
    ]) {
      final view = render('jaspr/docs/components/button', theme, width: width);
      final preview = view.article.children.first as StatefulWidget;
      final state = StateBinding(preview, view.context, (apply) => apply());
      addTearDown(state.dispose);
      Column content() {
        final panel = state.build() as Container;
        final padding = (panel.child as Column).children.last as Padding;
        expect(
          panel.padding!.left + padding.padding!.left,
          inset == 24 ? 24 : 20,
        );
        return padding.child as Column;
      }

      final stage = content().children.whereType<ArcaneThemeProvider>().single;
      final frame = (stage.child as Builder).build(view.context) as Container;
      expect(frame.constraints!.minHeight, expectedHeight);
      expect(frame.padding!.left, inset);

      Widget bar(double width) => content().children
          .whereType<LayoutBuilder>()
          .single
          .builder(view.context, BoxConstraints(maxWidth: width));
      final options = (bar(230) as Wrap).children.whereType<Card>().first;
      expect(options.ariaLabel, 'Preview options');
      options.onTap!();
      final opened = (bar(230) as Column).children.last as Wrap;
      for (final buttons in [opened, bar(600) as Wrap]) {
        final selectors = buttons.children.whereType<SizedBox>().map(
          (box) => box.child as ArcaneSelect,
        );
        expect(selectors.map((select) => select.ariaLabel), [
          'Preview theme',
          'Code example',
        ]);
      }
    }
  });

  group('component identifiers and source paths', () {
    List<Widget> blocks(
      String slug,
      String theme,
      double column, {
      double scale = 1,
      double viewport = 375,
    }) {
      final page = render(
        'jaspr/docs/components/$slug',
        theme,
        width: viewport,
      );
      final bounds = BoxConstraints(maxWidth: column, textScale: scale);
      return page.content.children.map((block) {
        final child = block is Align ? (block.child as Container).child : block;
        return child is LayoutBuilder
            ? child.builder(page.context, bounds)
            : child!;
      }).toList();
    }

    TextSpan source(List<Widget> content) =>
        content
                .whereType<RichText>()
                .singleWhere(
                  (p) => (p.children.first as Text).data == 'Source: ',
                )
                .children
                .last
            as TextSpan;

    test('near misses retain a single title line and its original leading', () {
      for (final (slug, theme, column, advance, leading) in [
        ('alert-dialog', 'neubrutalism', 343.0, 348.97 / 40, 37.6),
        ('breadcrumb', 'neubrutalism', 343.0, 392.33 / 40, 37.6),
        ('breadcrumb', 'neon', 335.0, 360.94 / 36, 45.0),
        ('breadcrumb', 'shadcn', 335.0, 360.94 / 36, 45.0),
        ('radio-group', 'shadcn', 335.0, 337.91 / 36, 45.0),
        ('input-group', 'neubrutalism', 343.0, 354.61 / 40, 37.6),
        ('navigation-menu', 'neubrutalism', 343.0, 403.17 / 40, 37.6),
        ('switch', 'neubrutalism', 343.0, 395.6 / 40, 37.6),
      ]) {
        final title = blocks(slug, theme, column).first as Text;
        final size = title.style!.fontSize!;
        expect(title.role, TextRole.title);
        expect(title.heading, isTrue);
        expect(size * advance, lessThanOrEqualTo(column));
        expect(size, greaterThanOrEqualTo(30.6));
        expect(title.style!.height! * size, closeTo(leading, .001));
      }
    });

    test('long titles fit the column on desktop and phone at normal scale', () {
      for (final (theme, viewport, column, size, em, leading, spacing) in [
        ('neubrutalism', 1440.0, 760.0, 72.0, 10.994, 67.68, 0.0),
        ('neubrutalism', 375.0, 343.0, 40.0, 10.994, 37.6, 0.0),
        ('neon', 375.0, 335.0, 36.0, 11.306, 45.0, 0.0),
        ('minimalism', 375.0, 335.0, 36.0, 10.389, 45.0, -1.62),
      ]) {
        final content = blocks(
          'dropdown-menu',
          theme,
          column,
          viewport: viewport,
        );
        final title = content.first as Text;
        final style = title.style!;
        final pixels = style.fontSize!;
        expect(style.letterSpacing, spacing);
        final width = pixels * em + title.data.length * spacing;
        expect(width, inInclusiveRange(column - 6, column));
        expect(pixels, inInclusiveRange(size * .75, size));
        expect(pixels, greaterThanOrEqualTo(29));
        expect(style.height! * pixels, closeTo(leading, .001));
      }
    });

    test('a narrow scrollbar leaves room for the dropdown title', () {
      for (final (theme, column, minimum, em, line) in [
        ('neon', 324.0, 29.0, 11.36, 45.0),
        ('shadcn', 324.0, 29.0, 11.36, 45.0),
        ('neubrutalism', 332.0, 30.0, 11.04, 37.6),
      ]) {
        final title = blocks('dropdown-menu', theme, column).first as Text;
        final style = title.style!;
        expect(style.fontSize, minimum);
        expect(style.letterSpacing, inInclusiveRange(-.4, 0));
        expect(
          minimum * em + title.data.length * style.letterSpacing!,
          closeTo(column - 1, .001),
        );
        expect(style.height! * minimum, closeTo(line, .001));
      }
    });

    test('only the standalone path gets the smaller code size', () {
      for (final theme in [
        'neon',
        'minimalism',
        'shadcn',
        'neucomic',
        'neubrutalism',
      ]) {
        final column = theme.startsWith('neu') ? 343.0 : 335.0;
        for (final slug in ['breadcrumb', 'accordion']) {
          final content = blocks(slug, theme, column);
          final path = source(content);
          expect(path.style!.fontSize, 13, reason: '$slug $theme');
          expect(path.style!.height! * 13, closeTo(23.8, .001));
          expect(path.selectable, isTrue);
          final api = content
              .whereType<RichText>()
              .expand((p) => p.children)
              .whereType<TextSpan>()
              .singleWhere((span) => span.data.startsWith('package:'));
          expect(api.style!.fontSize, 14);
        }
      }
    });

    test('source paths fit beside a visible phone scrollbar', () {
      for (final (theme, column, inset) in [
        ('minimalism', 324.0, 12),
        ('shadcn', 324.0, 12),
        ('neon', 324.0, 12),
        ('neucomic', 332.0, 14),
        ('neubrutalism', 332.0, 16),
      ]) {
        final path = source(blocks('carousel', theme, column));
        final style = path.style!;
        expect(style.fontSize, 13);
        expect(style.letterSpacing, inInclusiveRange(-.6, 0));
        expect(
          path.data.length * (13 * .60205 + style.letterSpacing!) + inset,
          lessThanOrEqualTo(column),
        );
      }
    });

    test('guide paths fit without changing the line height or text scale', () {
      for (final theme in [
        'shadcn',
        'neon',
        'minimalism',
        'neubrutalism',
        'neucomic',
      ]) {
        final page = render(
          'jaspr/docs/concepts/permeability',
          theme,
          width: 375,
        );
        final column = theme.startsWith('neu') ? 343.0 : 335.0;
        final inset = switch (theme) {
          'neubrutalism' => 16,
          'neucomic' => 14,
          _ => 12,
        };
        for (final scale in [1.0, 2.0]) {
          final bounds = BoxConstraints(maxWidth: column, textScale: scale);
          final paths = page.content.children
              .whereType<LayoutBuilder>()
              .map((b) => b.builder(page.context, bounds))
              .whereType<RichText>()
              .expand((p) => p.children)
              .whereType<TextSpan>()
              .where((span) => span.data.startsWith('lib/core/'));
          expect(paths, hasLength(2), reason: theme);
          for (final path in paths) {
            final style = path.style!;
            expect(style.height! * style.fontSize!, closeTo(23.8, .001));
            if (scale == 1) {
              expect(style.fontSize, 13);
              expect(style.letterSpacing, inInclusiveRange(-.35, 0));
              expect(
                path.data.length * (13 * .60205 + style.letterSpacing!) + inset,
                lessThanOrEqualTo(column),
              );
            } else {
              expect(style.fontSize, 14);
              expect(style.letterSpacing, isNull);
            }
          }
        }
      }
    });

    test(
      'fitting leaves room for wrapping at narrow widths and enlarged text',
      () {
        for (final content in [
          blocks('breadcrumb', 'neon', 280, viewport: 320),
          blocks('breadcrumb', 'neon', 335, scale: 1.3),
          blocks('breadcrumb', 'neon', 606, viewport: 1440),
          blocks('combobox', 'neon', 335),
          blocks('dropdown-menu', 'neon', 280, viewport: 320),
          blocks('dropdown-menu', 'neon', 335, scale: 1.3),
        ]) {
          final title = content.first as Text;
          final path = source(content);
          expect(title.style!.fontSize, 36);
          expect(path.style!.fontSize, 14);
          for (final text in [title, path]) {
            expect(text.wrap, isTrue);
            expect(text.maxLines, isNull);
            expect(text.excludeSemantics, isFalse);
          }
        }
      },
    );
  });

  test('ASCII headings keep inline markers out of the section labels', () {
    final jaspr = render('jaspr/docs/installation', 'ascii').content.children;
    final lexicon = render(
      'lexicon/reference/components',
      'ascii',
    ).content.children;
    Widget headingContent(Padding wrapper) =>
        ((wrapper.child as Container).child as Column).children.first;
    final section = jaspr.whereType<ScrollTarget>().first;
    final subsection = jaspr.whereType<ScrollTarget>().singleWhere(
      (item) => item.id == 'Prerequisites',
    );
    final minor = lexicon.whereType<Column>().firstWhere(
      (item) =>
          item.children.firstOrNull
              is PlatformSlot<({Widget heading, Color ink})>,
    );
    final h2 = headingContent(section.child as Padding);
    final h3 = headingContent(subsection.child as Padding);
    for (final (child, role, prefix, size, color) in [
      (h2, TextRole.section, '## ', 16.8, 0xff6941b8),
      (h3, TextRole.subsection, '↳ ', 20, 0xff006b80),
      (minor.children.first, TextRole.minorHeading, ':: ', 16, 0xff925600),
    ]) {
      final slot = child as PlatformSlot<({Widget heading, Color ink})>;
      expect(slot.slot, asciiSection);
      expect(slot.data.ink.value, color);
      expect((slot.data.heading as Text).data, isNot(startsWith(prefix)));
      final paragraph = slot.fallback as RichText;
      expect(paragraph.role, role);
      final marker = paragraph.children.first as Text;
      expect(marker.data, prefix);
      expect(marker.style!.fontSize, closeTo(size, .001));
      expect(marker.style!.color!.value, color);
      expect(marker.excludeSemantics, isTrue);
    }
  });

  test('ASCII lists and paragraphs keep the same 76-column measure', () {
    final sections = render('jaspr/docs', 'ascii').content.children;
    final measured = sections
        .whereType<Align>()
        .map((a) => a.child)
        .whereType<Container>()
        .where((box) => box.constraints?.maxWidth == 732.094);
    expect(measured.where((box) => box.child is Column), hasLength(2));
    expect(measured.any((box) => box.child is RichText), isTrue);
  });

  test('Jaspr table punctuation follows the original HTML line breaks', () {
    final view = render(
      'jaspr/docs/concepts/permeability',
      'shadcn',
      width: 375,
    );
    final notes = view.content.children
        .whereType<ProseTable>()
        .expand((table) => table.rows)
        .map((row) => row.last.child)
        .whereType<RichText>()
        .map(
          (cell) =>
              cell.children.whereType<Text>().map((run) => run.data).join(),
        );
    expect(
      notes,
      contains("Full CSS border shorthand (e.g. '1px solid var(--border)')."),
    );
    expect(
      notes,
      contains(
        'Typed bounded radius token ( Radius.xs , Radius.sm , or Radius.md ).',
      ),
    );
  });

  test('ASCII record labels preserve the leading space of multiline HTML', () {
    for (final width in [375.0, 608.0, 609.0]) {
      final view = render(
        'jaspr/docs/concepts/permeability',
        'ascii',
        width: width,
      );
      final notes = view.content.children
          .whereType<ProseTable>()
          .expand((table) => table.rows.skip(1))
          .map((row) => row.last.child)
          .whereType<RichText>()
          .map(
            (cell) =>
                cell.children.whereType<Text>().map((run) => run.data).join(),
          );
      final prefix = width <= 608 ? ' ' : '';
      expect(notes, contains(startsWith('${prefix}Background color as a CSS')));
      expect(notes, contains(startsWith('Full CSS border shorthand')));
    }
  });

  test('ASCII Jaspr tables stack rich cells only through 38rem', () {
    Widget layout(String slug, double width) {
      final view = render(slug, 'ascii', width: width);
      final table = view.content.children.whereType<ProseTable>().first;
      return table.builder(view.context, BoxConstraints(maxWidth: width - 32));
    }

    const tokens = 'jaspr/docs/concepts/tokens';
    final records = layout(tokens, 608) as Column;
    final cells = records.children
        .whereType<Padding>()
        .map((cell) => (cell.child as RichText).children.cast<Text>())
        .toList();
    expect(cells[0].map((text) => text.data), ['✦ Token › ', 'accent']);
    expect(cells[0].last.role, TextRole.code);
    expect(cells[0].last.style!.fontSize, 12.6);
    expect(cells[1].first.data, 'CSS Variable › ');
    expect(cells[2].last.data, 'Primary accent color');
    expect(cells[3].first.data, '✦ Token › ');
    expect(layout(tokens, 609), isA<SingleChildScrollView>());
    expect(
      layout('lexicon/features/tables', 375),
      isA<SingleChildScrollView>(),
    );
  });

  test(
    'narrow Jaspr tables use equal columns while Lexicon stays intrinsic',
    () {
      for (final (slug, width, fixed) in [
        ('jaspr/docs/concepts/tokens', 721.0, false),
        ('jaspr/docs/concepts/tokens', 720.0, true),
        ('jaspr/docs/components-catalog', 375.0, true),
        ('lexicon/features/tables', 375.0, false),
      ]) {
        final view = render(slug, 'shadcn', width: width);
        final tables = view.content.children.whereType<ProseTable>();
        expect(tables, isNotEmpty);
        for (final table in tables) {
          expect(table.fixedColumns, fixed);
          expect(table.rows.first.first.padding!.top, 12);
          expect(table.rows[1].first.padding!.left, 12);
          final scroll = table.builder(
            view.context,
            const BoxConstraints(maxWidth: 335),
          ) as SingleChildScrollView;
          final rows = (scroll.child as Container).child as Column;
          final row = (rows.children.first as Container).child as Row;
          final columns = row.children.cast<Expanded>();
          expect(columns.map((c) => c.child), table.rows.first);
          if (fixed) expect(columns.map((c) => c.flex), everyElement(1));
        }
      }
    },
  );
}
