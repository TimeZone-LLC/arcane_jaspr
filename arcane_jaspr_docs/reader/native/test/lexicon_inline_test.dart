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
  setUpAll(() async {
    await loadReaderTestFonts();
    // Flutter tests do not see installed system fonts by default.
    for (final (family, face) in [
      ('Times', 'Times.ttc'),
      ('Courier', 'Courier.ttc'),
      ('.AppleSystemUIFont', 'SFNS.ttf'),
    ]) {
      final file = File('/System/Library/Fonts/$face');
      if (!file.existsSync()) continue;
      final loader = FontLoader(family);
      loader.addFont(file.readAsBytes().then(ByteData.sublistView));
      await loader.load();
    }
  });

  final page = book.pages.singleWhere(
    (p) => p.id == 'lexicon/reference/components',
  );
  for (final id in ['ascii', 'minimalism', 'neon', 'shadcn', 'neubrutalism']) {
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
        // Chromium on macOS, with the original stylesheet and system fonts.
        final serif = !dark && (id == 'neon' || id == 'shadcn');
        final (pathWidth, badgeWidth) = switch (id) {
          'ascii' => (275.92, 269.75),
          'neubrutalism' => (298.72, 221.78),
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
        if (Platform.isMacOS) {
          final runs = badges.getBoxesForSelection(
            const TextSelection(baseOffset: 0, extentOffset: labels.length),
          );
          expect(runs.last.right - runs.first.left, closeTo(badgeWidth, .5));
          expect(path.width, closeTo(pathWidth, .5));
          expect(box('⌘').width, closeTo(serif ? 25.08 : 23.19, .5));
        }
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }
}
