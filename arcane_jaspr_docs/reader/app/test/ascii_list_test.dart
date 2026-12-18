import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

import 'article_layout_test.dart' show render;

void main() {
  test('Lexicon ASCII bullets preserve the first space of wrapped HTML', () {
    final blocks = render(
      'lexicon/reference/theming',
      'ascii',
      width: 375,
    ).content.children;
    final bullets = blocks
        .whereType<Align>()
        .map((block) => (block.child as Container).child)
        .whereType<Column>()
        .last;
    final firstRuns = bullets.children.whereType<Row>().map((row) {
      final content = (row.children.last as Expanded).child as RichText;
      return (content.children.first as Text).data;
    });
    // The three items contain 101, 92 and 120 characters including tags.
    expect(firstRuns, ['\u00a0', 'NeonStylesheet', '\u00a0']);
  });
}
