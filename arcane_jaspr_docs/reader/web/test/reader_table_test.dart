import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/server_test.dart';

void main() {
  testServer(
    'ASCII mobile table retains headers and uses the active record palette',
    (tester) async {
      final style = originalStyles.firstWhere((s) => s.id == 'ascii');
      final page = book.pages.singleWhere(
        (p) => p.id == 'jaspr/docs/concepts/tokens',
      );
      tester.pumpComponent(
        ArcaneApp(
          child: a.Theme(
            data: style.theme,
            child: Article(page: page, open: (_) {}, viewportWidth: 375),
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      expect(html, contains('data-records="ascii"'));
      expect(html, contains('scope="col"'));
      expect(html, contains('data-label="Token"'));
      expect(html, contains('data-label="CSS Variable"'));
      expect(html, matches(RegExp(r'--record-mark:\s*#925600ff')));
      expect(html, contains('var(--record-mark)'));
    },
  );
}
