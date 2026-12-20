import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reader_test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadReaderTestFonts);

  final page = book.pages.singleWhere((p) => p.id == 'jaspr/ascii');
  final style = originalStyles.firstWhere((s) => s.id == 'ascii');
  for (final dark in [false, true]) {
    testWidgets('ASCII quote insets, amber markers and semantics, dark=$dark', (
      tester,
    ) async {
      await tester.pumpWidget(
        ArcaneApp(
          child: a.ArcaneThemeProvider(
            theme: style.themeFor(dark),
            brightness: dark ? a.Brightness.dark : a.Brightness.light,
            reduceMotion: true,
            child: a.ArcaneScrollArea(
              height: 600,
              child: Article(page: page, open: (_) {}, viewportWidth: 800),
            ),
          ),
        ),
      );

      final top = find.text('╭─ !');
      final bottom = find.text('╰───');
      await Scrollable.ensureVisible(tester.element(top), alignment: .4);
      await tester.pump();
      final amber = Color(dark ? 0xffffcb72 : 0xff925600);
      for (final marker in [top, bottom]) {
        expect(tester.widget<Text>(marker).style!.color, amber);
      }

      final quote = find
          .ancestor(of: top, matching: find.byType(Padding))
          .first;
      final box = tester.getRect(quote);
      final start = tester.getRect(top);
      final end = tester.getRect(bottom);
      expect(start.top - box.top, closeTo(12, .01));
      expect(box.bottom - end.bottom, closeTo(12, .01));
      for (final line in [start, end]) {
        // The study reserves an extra 4px for the transparent left border.
        expect(line.left - box.left, closeTo(20, .01));
        expect(box.right - line.right, closeTo(16, .01));
      }

      final phrase = RegExp('Keep the source values beside a plot');
      final text = tester.getRect(
        find.textContaining(phrase, findRichText: true),
      );
      expect(text.top, closeTo(start.bottom, .01));
      expect(end.top - text.bottom, closeTo(16, .01));
      expect(find.bySemanticsLabel(phrase), findsWidgets);
      // The lab's code toggle also uses a decorative opening corner.
      expect(find.text('╭─'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('╭─|╰───')), findsNothing);
    });
  }
}
