import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';

class StaticTable extends Widget {
  final List<String> headers;
  final String label;
  final double maxHeight;

  final List<List<Widget>> rows;
  final bool showDividers;
  final bool striped;
  final bool stickyHeader;
  final List<TextAlign>? alignments;
  final bool showHeader;

  const StaticTable({
    required this.headers,
    this.label = 'Table',
    this.maxHeight = 360,
    required this.rows,
    this.showDividers = true,
    this.striped = false,
    this.stickyHeader = false,
    this.alignments,
    this.showHeader = true,
    super.key,
  }) : assert(maxHeight > 0 && maxHeight < double.infinity);

  int get columnCount => rows.fold<int>(
    headers.length,
    (n, row) => n > row.length ? n : row.length,
  );
  TextAlign alignment(int i) {
    final values = alignments;
    return values != null && i < values.length ? values[i] : TextAlign.start;
  }

  String header(int i) => i < headers.length ? headers[i] : 'Column ${i + 1}';
  Widget cell(int row, int column) =>
      column < rows[row].length ? rows[row][column] : const SizedBox.shrink();
}

class KeyValueRow {
  final String key;
  final Widget value;

  const KeyValueRow({required this.key, required this.value});

  factory KeyValueRow.text(String key, String value) =>
      KeyValueRow(key: key, value: Text(value));
}

class KeyValueTable extends Widget {
  final List<KeyValueRow> rows;
  final double? keyWidth;
  final bool showDividers;

  const KeyValueTable({
    required this.rows,
    this.keyWidth,
    this.showDividers = true,
    super.key,
  }) : assert(keyWidth == null || (keyWidth > 0 && keyWidth < double.infinity));
}

class Markdown extends StatelessWidget {
  final String data;

  const Markdown(this.data, {super.key});

  @override
  Widget build(BuildContext context) =>
      Collection(gap: 12, children: _MarkdownBlockParser.parse(data));
}

class ArcaneTableMd extends StatelessWidget {
  final String text;

  const ArcaneTableMd(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final List<String> lines = text
        .split('\n')
        .map((String line) => line.trim())
        .where((String line) => line.isNotEmpty)
        .toList();

    if (!_MarkdownBlockParser.isTableHeader(lines, 0)) {
      return Card(child: Text.body(text));
    }

    final List<String> headers = _MarkdownBlockParser.splitCells(lines.first);
    final List<List<Widget>> rows = lines.skip(2).map((String line) {
      final List<String> cells = _MarkdownBlockParser.splitCells(line);
      return cells.map((String cell) => Text.body(cell)).toList();
    }).toList();

    final alignments = _MarkdownBlockParser.splitCells(lines[1]).map((cell) {
      if (!cell.endsWith(':')) return TextAlign.start;
      return cell.startsWith(':') ? TextAlign.center : TextAlign.end;
    }).toList();
    return StaticTable(headers: headers, rows: rows, alignments: alignments);
  }
}

class _MarkdownBlockParser {
  static List<Widget> parse(String data) {
    final List<String> lines = data.replaceAll('\r\n', '\n').split('\n');
    final List<Widget> widgets = <Widget>[];
    final List<String> paragraphLines = <String>[];
    final List<String> listItems = <String>[];
    final List<String> codeLines = <String>[];
    bool inCodeBlock = false;
    int index = 0;

    while (index < lines.length) {
      final String line = lines[index];
      final String trimmed = line.trim();

      if (trimmed.startsWith('```')) {
        _flushParagraph(paragraphLines, widgets);
        _flushList(listItems, widgets);
        if (inCodeBlock) {
          widgets.add(
            Card(
              child: Text(
                codeLines.join('\n'),
                family: FontFamily.mono,
                role: TextRole.code,
                whiteSpace: WhiteSpace.preWrap,
              ),
            ),
          );
          codeLines.clear();
        }
        inCodeBlock = !inCodeBlock;
        index += 1;
        continue;
      }

      if (inCodeBlock) {
        codeLines.add(line);
        index += 1;
        continue;
      }

      if (isTableHeader(lines, index)) {
        _flushParagraph(paragraphLines, widgets);
        _flushList(listItems, widgets);
        final List<String> tableLines = <String>[
          lines[index],
          lines[index + 1],
        ];
        index += 2;
        while (index < lines.length && lines[index].trim().contains('|')) {
          tableLines.add(lines[index]);
          index += 1;
        }
        widgets.add(ArcaneTableMd(tableLines.join('\n')));
        continue;
      }

      if (trimmed.isEmpty) {
        _flushParagraph(paragraphLines, widgets);
        _flushList(listItems, widgets);
        index += 1;
        continue;
      }

      if (trimmed.startsWith('# ')) {
        _flushParagraph(paragraphLines, widgets);
        _flushList(listItems, widgets);
        widgets.add(Text.pageTitle(trimmed.substring(2)));
        index += 1;
        continue;
      }

      if (trimmed.startsWith('## ')) {
        _flushParagraph(paragraphLines, widgets);
        _flushList(listItems, widgets);
        widgets.add(Text.sectionTitle(trimmed.substring(3)));
        index += 1;
        continue;
      }

      if (trimmed.startsWith('### ')) {
        _flushParagraph(paragraphLines, widgets);
        _flushList(listItems, widgets);
        widgets.add(Text.heading2(trimmed.substring(4)));
        index += 1;
        continue;
      }

      if (trimmed.startsWith('> ')) {
        _flushParagraph(paragraphLines, widgets);
        _flushList(listItems, widgets);
        widgets.add(Card(child: Text.body(trimmed.substring(2))));
        index += 1;
        continue;
      }

      if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
        _flushParagraph(paragraphLines, widgets);
        listItems.add(trimmed.substring(2).trim());
        index += 1;
        continue;
      }

      _flushList(listItems, widgets);
      paragraphLines.add(trimmed);
      index += 1;
    }

    _flushParagraph(paragraphLines, widgets);
    _flushList(listItems, widgets);

    if (inCodeBlock && codeLines.isNotEmpty) {
      widgets.add(
        Card(
          child: Text(
            codeLines.join('\n'),
            family: FontFamily.mono,
            role: TextRole.code,
            whiteSpace: WhiteSpace.preWrap,
          ),
        ),
      );
    }

    return widgets;
  }

  static bool isTableHeader(List<String> lines, int index) {
    if (index + 1 >= lines.length) {
      return false;
    }
    final String header = lines[index].trim();
    final String divider = lines[index + 1].trim();
    if (!header.contains('|')) return false;
    final cells = splitCells(divider);
    return cells.isNotEmpty &&
        cells.length == splitCells(header).length &&
        cells.every((cell) => RegExp(r'^:?-+:?$').hasMatch(cell));
  }

  static List<String> splitCells(String line) {
    final text = line.trim();
    final cells = <String>[];
    final cell = StringBuffer();
    for (int i = text.startsWith('|') ? 1 : 0; i < text.length; i++) {
      if (text[i] == '\\' && i + 1 < text.length && text[i + 1] == '|') {
        cell.write('|');
        i++;
      } else if (text[i] == '|') {
        cells.add(cell.toString().trim());
        cell.clear();
      } else {
        cell.write(text[i]);
      }
    }
    if (cell.isNotEmpty || !text.endsWith('|')) {
      cells.add(cell.toString().trim());
    }
    return cells;
  }

  static void _flushParagraph(
    List<String> paragraphLines,
    List<Widget> widgets,
  ) {
    if (paragraphLines.isEmpty) {
      return;
    }
    widgets.add(Text.body(paragraphLines.join(' ')));
    paragraphLines.clear();
  }

  static void _flushList(List<String> listItems, List<Widget> widgets) {
    if (listItems.isEmpty) {
      return;
    }
    widgets.add(
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: listItems
            .map(
              (String item) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: <Widget>[
                  const Text('•'),
                  Expanded(child: Text.body(item)),
                ],
              ),
            )
            .toList(),
      ),
    );
    listItems.clear();
  }
}

/// A label and value that move onto separate lines when space is limited.
class ArcaneSpecRow extends StatelessWidget {
  final String label, value;
  final bool highlight;
  final Color? labelColor, valueColor;
  final double? fontSize;

  const ArcaneSpecRow({
    required this.label,
    required this.value,
    this.highlight = false,
    this.labelColor,
    this.valueColor,
    this.fontSize,
    super.key,
  }) : assert(fontSize == null || (fontSize > 0 && fontSize < double.infinity));

  ArcaneSpecRow copyWith({
    String? label,
    String? value,
    bool? highlight,
    Color? labelColor,
    Color? valueColor,
    double? fontSize,
  }) => ArcaneSpecRow(
    key: key,
    label: label ?? this.label,
    value: value ?? this.value,
    highlight: highlight ?? this.highlight,
    labelColor: labelColor ?? this.labelColor,
    valueColor: valueColor ?? this.valueColor,
    fontSize: fontSize ?? this.fontSize,
  );

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 4,
    children: [
      Text(
        label,
        size: FontSize.sm,
        color: TextColor.muted,
        style: TextStyle(color: labelColor, fontSize: fontSize),
      ),
      Text(
        value,
        size: FontSize.sm,
        weight: FontWeight.w600,
        color: highlight ? TextColor.accent : TextColor.primary,
        style: TextStyle(color: valueColor, fontSize: fontSize),
      ),
    ],
  );
}
