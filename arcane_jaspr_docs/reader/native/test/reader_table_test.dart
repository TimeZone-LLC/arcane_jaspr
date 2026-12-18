import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

import 'reader_test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadReaderTestFonts);

  testWidgets('ASCII catalogue wraps paths in labelled phone records', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final style = originalStyles.firstWhere((s) => s.id == 'ascii');
    final page = book.pages.singleWhere(
      (p) => p.id == 'jaspr/docs/components-catalog',
    );
    Future<void> show(double width) async {
      tester.view.physicalSize = Size(width, 780);
      await tester.pumpWidget(
        ArcaneApp(
          child: a.ArcaneThemeProvider(
            theme: style.theme,
            child: a.ArcaneScrollArea(
              height: 780,
              padding: const a.EdgeInsets.symmetric(horizontal: 16),
              child: Article(page: page, open: (_) {}, viewportWidth: width),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder line(String text) => find.text(text, findRichText: true);
    final component = line('✦ Component › accordion');
    final symbol = line('Symbol › ArcaneAccordion');
    final source = line('Source › lib/component/interactive/accordion.dart');
    for (final width in [320.0, 375.0]) {
      await show(width);
      final first = tester.getRect(component);
      final second = tester.getRect(symbol);
      final third = tester.getRect(source);
      expect(first.bottom, lessThan(second.top));
      expect(second.bottom, lessThan(third.top));
      expect(third.left, first.left);
      expect(third.right, lessThanOrEqualTo(width - 16));
      expect(third.height, greaterThan(first.height));
      expect(
        tester.renderObject<RenderParagraph>(source).didExceedMaxLines,
        isFalse,
      );
    }
    await show(609);
    expect(component, findsNothing);
    expect(
      tester.getTopLeft(line('Component')).dy,
      tester.getTopLeft(line('Symbol').first).dy,
    );
  });
}
