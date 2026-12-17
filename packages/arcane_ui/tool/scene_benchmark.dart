import 'dart:io';

import 'package:arcane_ui/arcane_ui.dart';

// Compare CPU work up to submission of visible glyphs, excluding the GPU,
// atlas lookup and platform frame scheduling. Compile this as a native exe.
void main() {
  for (final (width, height) in [(48, 16), (96, 24), (160, 56)]) {
    const palette = AsciiPalette.deepSpace;
    final colors = List.generate(AsciiGrid.inkCount, palette.ink);
    final count = 4 * AsciiEffect.values.length;
    (int, int) measure(bool direct) {
      final grid = AsciiGrid(width, height);
      var checksum = 0;
      void submit(int x, int y, int code, int color) {
        checksum =
            ((checksum * 31) ^ ((y * width + x) * 65536 + code) ^ color) &
            0xffffffff;
      }

      void cell(int x, int y, int code, int ink) =>
          submit(x, y, code, colors[ink]);
      final watch = Stopwatch()..start();
      for (var i = 0; i < count; i++) {
        final effect = AsciiEffect.values[i % AsciiEffect.values.length];
        final tick = (i + 1) * .5;
        if (direct) {
          grid.paintCells(effect, tick, cell);
        } else {
          final rows = grid.frame(effect, tick);
          for (final (y, row) in rows.indexed) {
            var x = 0;
            for (final run in row) {
              final color = palette.ink(run.ink);
              for (final code in run.text.codeUnits) {
                if (code != 32) submit(x, y, code, color);
                x++;
              }
            }
          }
        }
      }
      return (watch.elapsedMicroseconds, checksum);
    }

    final runs = <int>[], direct = <int>[];
    for (var i = 0; i < 10; i++) {
      final first = measure(i.isOdd);
      final second = measure(i.isEven);
      if (first.$2 != second.$2) throw StateError('Different visible cells');
      if (i < 2) continue;
      runs.add(i.isEven ? first.$1 : second.$1);
      direct.add(i.isOdd ? first.$1 : second.$1);
    }
    double median(List<int> times) {
      times.sort();
      return (times[3] + times[4]) / (2 * count);
    }

    stdout.writeln(
      '${width}x$height, median us/frame across ${AsciiEffect.values.length} effects, text ${median(runs).toStringAsFixed(1)}, cells ${median(direct).toStringAsFixed(1)}',
    );
  }
}
