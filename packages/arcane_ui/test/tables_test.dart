import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  final context = BuildContext(
    (_) => null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );
  test('ragged tables retain extra data and fill absent cells', () {
    const table = StaticTable(
      headers: ['A'],
      rows: [
        [Text('first')],
        [Text('second'), Text('extra')],
      ],
    );
    expect(table.columnCount, 2);
    expect(table.header(1), 'Column 2');
    expect(table.cell(0, 1), isA<SizedBox>());
    expect((table.cell(1, 1) as Text).data, 'extra');
    expect(table.alignment(1), TextAlign.start);
  });
  test('markdown alignment and escaped pipes survive CRLF', () {
    const source =
        '| Text | Count | Owner |\r\n| :-- | --: | :-: |\r\n| x\\|y | 2 | Jo |';
    final table = const ArcaneTableMd(source).build(context) as StaticTable;
    expect(table.headers, ['Text', 'Count', 'Owner']);
    expect(table.alignments, [
      TextAlign.start,
      TextAlign.end,
      TextAlign.center,
    ]);
    expect((table.cell(0, 0) as Text).data, 'x|y');
    expect(const ArcaneTableMd('a|b\n--|oops').build(context), isA<Card>());
  });
  test('a paragraph after a list and an unclosed code block retain order', () {
    final ticks = String.fromCharCodes([96, 96, 96]);
    final blocks = Markdown(
      '- one\nparagraph\n$ticks\n  value\n  other',
    ).build(context) as Collection;
    expect(blocks.children.first, isA<Column>());
    expect((blocks.children[1] as Text).data, 'paragraph');
    expect(
      ((blocks.children.last as Card).child as Text).data,
      '  value\n  other',
    );
  });
}
