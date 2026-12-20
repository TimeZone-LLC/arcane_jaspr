import 'dart:io';

import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reader_test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final faces = [
    ('Times', File('/System/Library/Fonts/Times.ttc'), 'Inter-400.ttf'),
    ('serif', File('/System/Library/Fonts/Times.ttc'), 'Inter-400.ttf'),
    ('Courier', File('/System/Library/Fonts/Courier.ttc'), 'Hack-Regular.ttf'),
    ('Roboto', File('/System/Library/Fonts/SFNS.ttf'), 'Inter-400.ttf'),
    (
      '.AppleSystemUIFont',
      File('/System/Library/Fonts/SFNS.ttf'),
      'Inter-400.ttf',
    ),
  ];
  final systemFonts =
      Platform.isMacOS && faces.every((face) => face.$2.existsSync());
  setUpAll(() async {
    await loadReaderTestFonts();
    // Bind a complete set of faces so Flutter's Ahem test font cannot replace
    // missing system families and force the file path onto two lines.
    for (final (family, file, bundled) in faces) {
      final loader = FontLoader(family);
      loader.addFont(
        systemFonts
            ? file.readAsBytes().then(ByteData.sublistView)
            : rootBundle.load('fonts/$bundled'),
      );
      await loader.load();
    }
  });

  final page = book.pages.singleWhere(
    (p) => p.id == 'lexicon/reference/components',
  );
  final install = book.pages.singleWhere(
    (p) => p.id == 'lexicon/guide/basics/installation',
  );
  testWidgets(
    'NeuBrutalism preserves fractional line heights in wrapped Installation prose',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 900);
      addTearDown(tester.view.reset);
      final style = lexiconStyles.firstWhere((s) => s.id == 'neubrutalism');
      await tester.pumpWidget(
        ArcaneApp(
          child: a.ArcaneThemeProvider(
            theme: style.themeFor(false),
            brightness: a.Brightness.light,
            child: a.ArcaneScrollArea(
              height: 900,
              padding: const a.EdgeInsets.symmetric(horizontal: 16),
              child: Article(page: install, open: (_) {}, viewportWidth: 320),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // At 288px of usable width the original Inter paragraphs take three
      // and five lines. Measure from the preceding block so rounding cannot
      // hide in the text's leading or accumulate from earlier sections.
      final date = tester.getBottomLeft(find.text('2025-01-11')).dy;
      final yaml = find
          .byWidgetPredicate(
            (w) =>
                w is SingleChildScrollView &&
                w.scrollDirection == Axis.horizontal,
          )
          .first;
      final afterYaml = tester.getBottomLeft(yaml).dy;
      double headingTop(String text) => tester
          .getTopLeft(
            find.byWidgetPredicate(
              (w) => w is RichText && w.text.toPlainText() == text,
            ),
          )
          .dy;
      // Include the metadata's lower padding and the 3px panel borders.
      const line = 16 * 1.72;
      expect(
        headingTop('Add Dependencies') - date,
        closeTo(13.6 + 3 + 24 + 3 * line + 68, .5),
      );
      expect(
        headingTop('Install') - afterYaml,
        closeTo(3 + 24 + 5 * line + 68, .5),
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  for (final id in ['ascii', 'minimalism', 'neon', 'shadcn', 'neubrutalism']) {
    testWidgets(
      '$id inline code keeps the installation paragraph line height',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(375, 900);
        addTearDown(tester.view.reset);
        final style = lexiconStyles.firstWhere((s) => s.id == id);
        final inset = switch (id) {
          'ascii' => 13.6,
          'neubrutalism' => 16.0,
          _ => 20.0,
        };
        for (final dark in [false, true]) {
          await tester.pumpWidget(
            ArcaneApp(
              child: a.ArcaneThemeProvider(
                theme: style.themeFor(dark),
                brightness: dark ? a.Brightness.dark : a.Brightness.light,
                child: a.ArcaneScrollArea(
                  height: 900,
                  padding: a.EdgeInsets.symmetric(horizontal: inset),
                  child: Article(
                    page: install,
                    open: (_) {},
                    viewportWidth: 375,
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));
          final paragraph = find.byWidgetPredicate(
            (w) =>
                w is RichText &&
                w.text.toPlainText().startsWith('With your site'),
          );
          // Chromium wraps the two package names onto separate lines at 375px.
          // The ASCII paragraph occupies three lines in its monospace face.
          final lines = id == 'ascii' ? 3 : 2;
          expect(
            tester.getSize(paragraph).height,
            closeTo(lines * style.light.bodyLineHeight, 1),
            reason: 'dark=$dark',
          );
        }
      },
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    );

    testWidgets('$id inline keys, file path and badges at 375px', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 900);
      addTearDown(tester.view.reset);
      final style = lexiconStyles.firstWhere((s) => s.id == id);
      Size box(String text) => tester.getSize(
        find
            .ancestor(of: find.text(text), matching: find.byType(DecoratedBox))
            .first,
      );

      for (final dark in [false, true]) {
        await tester.pumpWidget(
          ArcaneApp(
            child: a.ArcaneThemeProvider(
              theme: style.themeFor(dark),
              brightness: dark ? a.Brightness.dark : a.Brightness.light,
              child: a.ArcaneScrollArea(
                height: 900,
                padding: const a.EdgeInsets.symmetric(horizontal: 20),
                child: Article(page: page, open: (_) {}, viewportWidth: 375),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        // Original Chromium measurements on macOS, or the bundled Inter/Hack
        // measurements when those system families are unavailable.
        final serif = !dark && (id == 'neon' || id == 'shadcn');
        final (pathWidth, badgeWidth) = switch (id) {
          'ascii' => (275.92, 269.75),
          'neubrutalism' => (298.72, 221.78),
          _ when !systemFonts && serif => (262.13, 221.77),
          _ when !systemFonts => (292.41, id == 'minimalism' ? 212.48 : 213.09),
          _ when serif => (221.20, 192.42),
          _ => (291.56, 212.16),
        };
        final path = box('content/reference/components.md');
        expect(
          path.height,
          closeTo(
            id == 'ascii'
                ? 17.83
                : id == 'neon'
                ? 29.8
                : 22.09,
            .5,
          ),
        );
        expect(path.width, lessThanOrEqualTo(335));
        expect(box('K').width, closeTo(23.2, .5));
        expect(box('⌘').height, closeTo(21.59, .5));

        const labels = 'Beta Stable Preview Breaking';
        final badges = tester.renderObject<RenderParagraph>(
          find.text(labels, findRichText: true),
        );
        expect(badges.size.height, closeTo(style.light.bodyLineHeight, .5));
        final runs = badges.getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: labels.length),
        );
        expect(runs.last.right - runs.first.left, closeTo(badgeWidth, .5));
        expect(path.width, closeTo(pathWidth, .5));
        expect(
          box('⌘').width,
          closeTo(systemFonts && serif ? 25.08 : 23.19, .5),
        );
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }
}
