import 'dart:math' as math;
import 'dart:typed_data';

import 'package:arcane_ui_theme/arcane_ui_theme.dart';
import 'package:characters/characters.dart';

enum AsciiImageColor { palette, original, single }

/// RGBA pixels in row-major order. Conversion is independent of browser APIs.
class AsciiRaster {
  final int width, height;
  final Uint8List pixels;
  AsciiRaster(this.width, this.height, this.pixels) {
    if (width < 1 || height < 1 || pixels.length != width * height * 4) {
      throw ArgumentError('Expected four channels per pixel.');
    }
  }

  /// Box-filter into cells twice as tall as they are wide.
  AsciiPicture convert({
    int columns = 88,
    int maxRows = 72,
    bool invert = false,
    String ramp = ' .:-=+*#%@',
    AsciiImageColor color = AsciiImageColor.palette,
  }) {
    final glyphs = ramp.characters.toList(growable: false);
    if (columns < 1 ||
        maxRows < 1 ||
        glyphs.length < 2 ||
        ramp.codeUnits.any((c) => c < 32 || c == 127)) {
      throw ArgumentError(
        'Provide positive bounds and at least two printable glyphs.',
      );
    }
    final w = math.min(
      columns,
      math.max(1, (maxRows * 2 * width / height).round()),
    );
    final h = (w * height / width * .5).round().clamp(1, maxRows);
    final output = StringBuffer();
    final runs = <(String, String)>[];
    final run = StringBuffer();
    // A fully transparent or blank picture still contains spacing runs.
    String ink = 'cyan';
    void flush() {
      if (run.isNotEmpty) runs.add((ink, run.toString()));
      run.clear();
    }

    for (int row = 0; row < h; row++) {
      final y0 = row * height ~/ h,
          y1 = math.max(y0 + 1, (row + 1) * height ~/ h);
      for (int x = 0; x < w; x++) {
        final x0 = x * width ~/ w, x1 = math.max(x0 + 1, (x + 1) * width ~/ w);
        int r = 0, g = 0, b = 0, a = 0;
        for (int y = y0; y < y1; y++) {
          for (int j = x0; j < x1; j++) {
            final i = 4 * (y * width + j), alpha = pixels[i + 3];
            r += alpha * pixels[i];
            g += alpha * pixels[i + 1];
            b += alpha * pixels[i + 2];
            a += alpha;
          }
        }
        final area = (y1 - y0) * (x1 - x0);
        final light = a == 0
            ? 0.0
            : (.2126 * r + .7152 * g + .0722 * b) / (a * 255);
        final value = (invert ? 1 - light : light) * a / (area * 255);
        final level = (value * (glyphs.length - 1)).round();
        final glyph = a == 0 ? ' ' : glyphs[level];
        if (glyph != ' ' && a > 0) {
          final next = switch (color) {
            AsciiImageColor.single => 'var(--cyan)',
            AsciiImageColor.original => 'rgb(${r ~/ a} ${g ~/ a} ${b ~/ a})',
            AsciiImageColor.palette => const [
              'violet',
              'cyan',
              'green',
              'amber',
              'coral',
            ][(value * 5).floor().clamp(0, 4)],
          };
          if (next != ink) {
            flush();
            ink = next;
          }
        }
        run.write(glyph);
        output.write(glyph);
      }
      if (row < h - 1) {
        run.writeln();
        output.writeln();
      }
    }
    flush();
    return AsciiPicture._(w, h, output.toString(), runs);
  }
}

class AsciiPicture {
  final String text;
  final int columns, rows;
  final List<(String, String)> runs;
  const AsciiPicture._(this.columns, this.rows, this.text, this.runs);
}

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

String asciiSparkline(List<num> values) {
  if (values.isEmpty) return '';
  final low = values.fold<num>(values.first, math.min),
      range = values.fold<num>(values.first, math.max) - low;
  return [
    for (final value in values)
      '▁▂▃▄▅▆▇█'[range == 0 ? 3 : ((value - low) / range * 7).round()],
  ].join();
}

/// Plot an interpolated series at two horizontal and four vertical samples per cell.
String asciiWaveform(List<double> values, {int columns = 30, int rows = 3}) {
  if (values.isEmpty || columns < 1 || rows < 1) return '';
  final cells = List.filled(columns * rows, 0);
  int? last;
  for (int x = 0; x < columns * 2; x++) {
    final t = x * (values.length - 1) / (columns * 2 - 1);
    final left = values[t.floor()];
    final value = left + (values[t.ceil()] - left) * (t - t.floor());
    final y = ((rows * 4 - 1) * (1 - value.clamp(0, 1))).round();
    for (int r = math.min(last ?? y, y); r <= math.max(last ?? y, y); r++) {
      cells[r ~/ 4 * columns + x ~/ 2] |= const [
        1,
        2,
        4,
        64,
        8,
        16,
        32,
        128,
      ][x % 2 * 4 + r % 4];
    }
    last = y;
  }
  return [
    for (int i = 0; i < cells.length; i += columns)
      String.fromCharCodes(cells.skip(i).take(columns).map((m) => 0x2800 + m)),
  ].join('\n');
}

enum AsciiPalette {
  porcelain(
    0xfff7f5ef,
    0xff182031,
    0xff006b80,
    0xff6941b8,
    0xff925600,
    0xff147545,
    0xffb52a47,
  ),
  deepSpace(
    0xff090c13,
    0xffe8ecf4,
    0xff57e3f5,
    0xffb89aff,
    0xffffcb72,
    0xff75e6a4,
    0xffff8294,
  ),
  phosphorLight(
    0xffeaf8ed,
    0xff102b1d,
    0xff006336,
    0xff20634e,
    0xff54601b,
    0xff165127,
    0xff834033,
  ),
  phosphorDark(
    0xff021009,
    0xffdefee2,
    0xff61ff93,
    0xffa3ffce,
    0xffd3fc74,
    0xff42eb85,
    0xfff7ffae,
  ),
  amberLight(
    0xfffff6de,
    0xff352209,
    0xff884300,
    0xff7e4c17,
    0xff915100,
    0xff66500c,
    0xffa33212,
  ),
  amberDark(
    0xff140c04,
    0xfffff2cf,
    0xffffc254,
    0xfff79b46,
    0xffffe38d,
    0xffead17e,
    0xffff9874,
  ),
  ultravioletLight(
    0xfff7f0ff,
    0xff211237,
    0xff5137b3,
    0xff793399,
    0xff85365e,
    0xff185776,
    0xff9f285a,
  ),
  ultravioletDark(
    0xff110821,
    0xfff7ebff,
    0xffb796ff,
    0xfff689f3,
    0xffffbb92,
    0xff73dcff,
    0xffff84ae,
  ),
  monoLight(
    0xfff5f5f5,
    0xff131313,
    0xff272727,
    0xff424242,
    0xff545454,
    0xff353535,
    0xff171717,
  ),
  monoDark(
    0xff101010,
    0xfff5f5f5,
    0xffefefef,
    0xffc5c5c5,
    0xffdedede,
    0xffbcbcbc,
    0xffffffff,
  ),
  deepOceanLight(
    0xffecf8fc,
    0xff08273e,
    0xff00567c,
    0xff194c99,
    0xff865015,
    0xff006657,
    0xff9b3552,
  ),
  deepOceanDark(
    0xff031526,
    0xffe5f5ff,
    0xff44def8,
    0xff87acff,
    0xffffdb91,
    0xff4cf4cf,
    0xffff94a6,
  );

  final int background, foreground, cyan, violet, amber, green, coral;
  const AsciiPalette(
    this.background,
    this.foreground,
    this.cyan,
    this.violet,
    this.amber,
    this.green,
    this.coral,
  );

  /// Color roles shared by the Ascii scene and application controls.
  ThemeSeed get seed => ThemeSeed(
    primary: cyan,
    background: background,
    secondary: background,
    accent: violet,
    border: foreground,
    destructive: coral,
    success: green,
    warning: amber,
    info: cyan,
    isDark: this == deepSpace || name.endsWith('Dark'),
  );

  /// Color planes follow the original ascii-grid order. Faint and distant
  /// glyphs sit on the opaque scene background on both hosts.
  int ink(int index) {
    if (index == 12) return foreground;
    final dark = this == deepSpace || name.endsWith('Dark');
    final tone = switch ((index >= 13 ? index - 13 : index) % 6) {
      0 => cyan,
      1 => violet,
      2 => coral,
      3 => amber,
      4 => green,
      _ =>
        dark
            ? PaletteGenerator.blendColors(foreground, background, .71)
            : violet,
    };
    if (index < 6) return tone;
    final strength = index >= 13 ? (dark ? .14 : .18) : (dark ? .48 : .66);
    return PaletteGenerator.blendColors(tone, background, strength);
  }
}

enum AsciiScheme {
  original('Original', AsciiPalette.porcelain, AsciiPalette.deepSpace),
  phosphor(
    'Phosphor green',
    AsciiPalette.phosphorLight,
    AsciiPalette.phosphorDark,
  ),
  amber('Amber CRT', AsciiPalette.amberLight, AsciiPalette.amberDark),
  ultraviolet(
    'Ultraviolet',
    AsciiPalette.ultravioletLight,
    AsciiPalette.ultravioletDark,
  ),
  mono('Monochrome', AsciiPalette.monoLight, AsciiPalette.monoDark),
  deepOcean(
    'Deep ocean',
    AsciiPalette.deepOceanLight,
    AsciiPalette.deepOceanDark,
  );

  const AsciiScheme(this.label, this.light, this.dark);
  final String label;
  final AsciiPalette light, dark;

  /// Use the scheme for application controls as well as scene glyphs.
  ArcaneTheme get theme => ArcaneTheme(
    'Ascii / $label',
    columns: ArcaneTheme.ascii.columns,
    surfaceStyle: ArcaneTheme.ascii.surfaceStyle,
    galleryCaptionPlacement: ArcaneTheme.ascii.galleryCaptionPlacement,
    icons: ArcaneTheme.ascii.icons,
    font: ArcaneTheme.ascii.font,
    radius: ArcaneTheme.ascii.radius,
    colors: Palette.fromSeed(light.seed),
    darkColors: Palette.fromSeed(dark.seed),
  );
}

String decodeAscii(String text, int step) {
  if (step <= 0 || step >= 10) return text;
  final letters = text.characters.toList(growable: false);
  return [
    for (final (i, c) in letters.indexed)
      i * 10 < letters.length * step || c == ' ' ? c : '%#+~*λ'[(i + step) % 6],
  ].join();
}
