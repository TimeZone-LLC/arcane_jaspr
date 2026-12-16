import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';

/// Grid-safe alternatives for terminals or fonts without the extended set.
String asciiFallback(String text) {
  const equivalents = {
    '─': '-',
    '│': '|',
    '═': '=',
    '║': '|',
    '✦': '*',
    '✧': '*',
    '⋆': '*',
    '◌': 'o',
    '≋': '~',
    '⌂': '^',
    '→': '>',
    '←': '<',
    '✓': 'x',
  };
  return String.fromCharCodes(
    text.runes.map((r) {
      if (r < 128) return r;
      if (r >= 0x2800 && r <= 0x28ff) {
        var bits = r - 0x2800;
        int count = 0;
        while (bits > 0) {
          bits &= bits - 1;
          count++;
        }
        return ' .:;+*#%@'.codeUnitAt(count);
      }
      final match = equivalents[String.fromCharCode(r)];
      if (match != null) return match.codeUnitAt(0);
      if (r >= 0x2500 && r < 0x2580) return 43;
      if (r >= 0x2580 && r < 0x25a0) return 35;
      return 42;
    }),
  );
}

const asciiFamilies = <String, String>{
  'Density': ' ·.:;+*#%@',
  'Geometry': '┌ ┐ └ ┘ ─ │ ┬ ┼',
  'Heavy geometry': '╔ ═ ╗ ║ ╚ ╝',
  'Blocks': '░ ▒ ▓ █ ▀ ▄ ▌ ▐',
  'Braille': '⠁ ⠃ ⠇ ⡇ ⣧ ⣿',
  'Mathematics': '∑ ∆ ∞ ≈ ⊕ ∫ √',
  'Celestial': '✦ ✧ ⋆ *',
  'Directions': '← → ↗ ↳ ⇢ »',
  'Organic': '~ ≋ ≈ ◌',
  'Alphanumeric': 'A–Z a–z 0–9',
};

const decorative = <String, String>{'aria-hidden': 'true'};

class AsciiArt extends StatelessComponent {
  final String text;
  final String? label;
  const AsciiArt(this.text, {this.label, super.key});
  @override
  Component build(BuildContext context) => dom.pre(
    classes: 'ascii-art',
    attributes: label == null
        ? decorative
        : {'role': 'img', 'aria-label': label!},
    [
      if (label == null)
        Component.text(text)
      else
        dom.span(attributes: decorative, [Component.text(text)]),
    ],
  );
}

enum AsciiFrameStyle { corners, single, heavy }

/// Four independently clipped runs keep corners anchored to the padding box.
/// CSS supplies the characters so they never enter copied text.
class AsciiEdges extends StatelessComponent {
  final AsciiFrameStyle style;
  const AsciiEdges({this.style = AsciiFrameStyle.single, super.key});
  @override
  Component build(BuildContext context) => dom.span(
    classes: 'ascii-edges ascii-${style.name}',
    attributes: decorative,
    const [
      dom.span(classes: 'ascii-north', []),
      dom.span(classes: 'ascii-south', []),
      dom.span(classes: 'ascii-west', []),
      dom.span(classes: 'ascii-east', []),
    ],
  );
}

class AsciiFrame extends StatelessComponent {
  final Component child;
  final AsciiFrameStyle style;
  final String classes;
  const AsciiFrame({
    required this.child,
    this.style = AsciiFrameStyle.single,
    this.classes = '',
    super.key,
  });
  @override
  Component build(BuildContext context) => dom.div(
    classes: 'ascii-frame $classes',
    [AsciiEdges(style: style), child],
  );
}

class AsciiDivider extends StatelessComponent {
  final String pattern;
  const AsciiDivider({this.pattern = '─', super.key});
  @override
  Component build(BuildContext context) => dom.div(
    classes: 'ascii-divider',
    attributes: decorative,
    [Component.text(pattern * 320)],
  );
}

// Five-bit rows. The extra half-cell below each stroke gives the capitals
// a second face without using text shadows or raster artwork.
const _alphabet = <String, List<int>>{
  'A': [14, 17, 17, 31, 17, 17, 17],
  'B': [30, 17, 17, 30, 17, 17, 30],
  'C': [15, 16, 16, 16, 16, 16, 15],
  'D': [30, 17, 17, 17, 17, 17, 30],
  'E': [31, 16, 16, 30, 16, 16, 31],
  'F': [31, 16, 16, 30, 16, 16, 16],
  'G': [15, 16, 16, 23, 17, 17, 15],
  'H': [17, 17, 17, 31, 17, 17, 17],
  'I': [31, 4, 4, 4, 4, 4, 31],
  'J': [31, 2, 2, 2, 2, 18, 12],
  'K': [17, 18, 20, 24, 20, 18, 17],
  'L': [16, 16, 16, 16, 16, 16, 31],
  'M': [17, 27, 21, 21, 17, 17, 17],
  'N': [17, 25, 25, 21, 19, 19, 17],
  'O': [14, 17, 17, 17, 17, 17, 14],
  'P': [30, 17, 17, 30, 16, 16, 16],
  'Q': [14, 17, 17, 17, 21, 18, 13],
  'R': [30, 17, 17, 30, 20, 18, 17],
  'S': [15, 16, 16, 14, 1, 1, 30],
  'T': [31, 4, 4, 4, 4, 4, 4],
  'U': [17, 17, 17, 17, 17, 17, 14],
  'V': [17, 17, 17, 17, 17, 10, 4],
  'W': [17, 17, 17, 21, 21, 27, 17],
  'X': [17, 17, 10, 4, 10, 17, 17],
  'Y': [17, 17, 10, 4, 4, 4, 4],
  'Z': [31, 1, 2, 4, 8, 16, 31],
  '0': [14, 17, 19, 21, 25, 17, 14],
  '1': [4, 12, 4, 4, 4, 4, 14],
  '2': [14, 17, 1, 2, 4, 8, 31],
  '3': [30, 1, 1, 14, 1, 1, 30],
  '4': [2, 6, 10, 18, 31, 2, 2],
  '5': [31, 16, 16, 30, 1, 1, 30],
  '6': [14, 16, 16, 30, 17, 17, 14],
  '7': [31, 1, 2, 4, 8, 8, 8],
  '8': [14, 17, 17, 14, 17, 17, 14],
  '9': [14, 17, 17, 15, 1, 1, 14],
  ' ': [0, 0, 0, 0, 0, 0, 0],
};

/// Draw a copyable seven-line banner with the same strokes as [AsciiHeading].
/// Unsupported letters fall back to the original text.
String asciiBanner(String text, {String ink = '█'}) {
  final letters = text.toUpperCase().split('');
  if (letters.isEmpty || letters.any((c) => !_alphabet.containsKey(c))) {
    return text;
  }
  final marks = ink.runes.where((r) => r > 32).toList();
  if (marks.isEmpty) marks.add(0x2588);
  final lines = <String>[];
  for (var y = 0; y < 7; y++) {
    final row = StringBuffer();
    for (final (i, letter) in letters.indexed) {
      if (i > 0) row.write(' ');
      final mask = _alphabet[letter]![y];
      for (var x = 0; x < 5; x++) {
        final lit = (mask & (16 >> x)) != 0;
        row.writeCharCode(lit ? marks[(i + x + y) % marks.length] : 32);
      }
    }
    lines.add(row.toString().trimRight());
  }
  return lines.join('\n');
}

class AsciiHeading extends StatelessComponent {
  final String title;
  const AsciiHeading(this.title, {super.key});

  String _row(List<int> letter, int row) {
    bool lit(int i, int bit) =>
        i >= 0 && i < 7 && (letter[i] & (1 << bit)) != 0;
    return [
      for (int bit = 4; bit >= 0; bit--)
        lit(row, bit)
            ? '██'
            : lit(row - 1, bit)
            ? '▀▀'
            : '  ',
    ].join();
  }

  @override
  Component build(BuildContext context) {
    final letters = title.toUpperCase().split('');
    if (letters.any((c) => !_alphabet.containsKey(c))) {
      return dom.h1([Component.text(title)]);
    }
    return dom.h1(
      classes: 'ascii-heading',
      attributes: {'aria-label': title},
      [
        dom.span(
          attributes: decorative,
          styles: dom.Styles(raw: {'--cells': '${letters.length * 12 - 2}'}),
          [
            for (int y = 0; y < 8; y++)
              dom.span(classes: 'ascii-letter-row', [
                for (final (i, c) in letters.indexed)
                  dom.span(classes: 'ascii-ink-${i % 5}', [
                    Component.text(
                      '${i == 0 ? "" : "  "}${_row(_alphabet[c]!, y)}',
                    ),
                  ]),
              ]),
          ],
        ),
      ],
    );
  }
}
