import 'dart:ui' show Size;

import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_docs/book.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reader_test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadReaderTestFonts);

  final families = {
    for (final s in [...originalStyles, ...lexiconStyles]) (s.site, s.id): s,
  };
  for (final style in families.values) {
    final theme = style.theme;
    for (final page in book.pages) {
      if (style.site == 'Lexicon' && !page.id.startsWith('lexicon')) continue;
      testWidgets('${theme.name} compact layout for ${page.id}', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 700);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          ArcaneApp(
            child: a.ArcaneThemeProvider(
              theme: theme,
              child: a.ArcaneScrollArea(
                height: 700,
                padding: const a.EdgeInsets.all(17),
                child: Article(page: page, open: (_) {}, viewportWidth: 320),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
