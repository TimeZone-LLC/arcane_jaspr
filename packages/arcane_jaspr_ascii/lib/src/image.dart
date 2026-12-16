import 'dart:math' as math;
import 'dart:typed_data';
import 'package:characters/characters.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr/dom.dart' as dom;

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
    String ink = '';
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
  final List<(String, String)> _runs;
  const AsciiPicture._(this.columns, this.rows, this.text, this._runs);
}

/// Display a converted image as selectable text with an accessible description.
class AsciiImage extends StatelessComponent {
  final AsciiPicture picture;
  final String label;
  const AsciiImage(this.picture, {required this.label, super.key});
  @override
  Component build(BuildContext context) => dom.div(classes: 'ascii-image', [
    dom.pre(
      classes: 'ascii-art',
      attributes: {'role': 'img', 'aria-label': label},
      styles: dom.Styles(
        raw: {'--columns': '${picture.columns}', '--rows': '${picture.rows}'},
      ),
      [
        dom.span(
          attributes: const {'aria-hidden': 'true'},
          [
            for (final (ink, text) in picture._runs)
              if (ink.isEmpty)
                Component.text(text)
              else
                dom.span(
                  styles: dom.Styles(
                    raw: {
                      'color': ink.startsWith('rgb') || ink.startsWith('var')
                          ? ink
                          : 'var(--$ink)',
                    },
                  ),
                  [Component.text(text)],
                ),
          ],
        ),
      ],
    ),
  ]);
}
