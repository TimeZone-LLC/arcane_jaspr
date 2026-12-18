import 'dart:typed_data';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('observatory preserves the original grid density and mobile bounds', () {
    expect(AsciiField.backdropGrid(283.2, 448, 1), (48, 45));
    expect(AsciiField.backdropGrid(338.2, 448, 1), (57, 45));
    expect(AsciiField.backdropGrid(1232, 648, 1), (206, 65));
    expect(AsciiField.backdropGrid(1232, 648, .7), (145, 46));
    expect(AsciiField.backdropGrid(2048, 960, 1), (250, 84));
  });

  test('ASCII ink planes preserve the stylesheet order and depth', () {
    for (final p in AsciiPalette.values) {
      final dark = p.seed.isDark;
      expect(
        [for (var i = 0; i < 5; i++) p.ink(i)],
        [p.cyan, p.violet, p.coral, p.amber, p.green],
      );
      expect(p.ink(12), p.foreground);
      for (var i = 0; i < 6; i++) {
        expect(
          p.ink(i + 6),
          PaletteGenerator.blendColors(
            p.ink(i),
            p.background,
            dark ? .48 : .66,
          ),
        );
        expect(
          p.ink(i + 13),
          PaletteGenerator.blendColors(
            p.ink(i),
            p.background,
            dark ? .14 : .18,
          ),
        );
      }
    }
    expect(AsciiPalette.porcelain.ink(5), AsciiPalette.porcelain.violet);
    expect(AsciiPalette.deepSpace.ink(5), 0xffa7abb3);
  });

  test(
    'local pointer edits reuse native geometry and leave ink planes dirty',
    () {
      const effect = AsciiEffect.nebula;
      final grid = AsciiGrid(96, 24);
      grid.layers(effect, 4, pointerX: .1, pointerY: .5);
      for (final x in [.3, .7, .85, null]) {
        grid.paintCells(
          effect,
          4,
          (_, _, _, _) {},
          pointerX: x,
          pointerY: x == null ? null : .5,
        );
        expect(grid.reusedGeometry, isTrue);
      }
      expect(grid.layers(effect, 4), AsciiGrid(96, 24).layers(effect, 4));
      grid.paintCells(effect, 5, (_, _, _, _) {}, pointerX: .2, pointerY: .5);
      expect(grid.reusedGeometry, isFalse);
      grid.paintCells(effect, 5, (_, _, _, _) {}, pointerX: .5, pointerY: .5);
      expect(grid.reusedGeometry, isTrue);
      expect(
        grid.layers(effect, 5, pointerX: .8, pointerY: .5),
        AsciiGrid(96, 24).layers(effect, 5, pointerX: .8, pointerY: .5),
      );
    },
  );

  test('cell drawing preserves transitions, glyph sets and browser cache boundaries', () {
    const width = 160, height = 56;
    final grid = AsciiGrid(width, height, seed: 42);
    final reference = AsciiGrid(width, height, seed: 42);
    for (final glyphs in AsciiGlyphs.values) {
      grid.layers(AsciiEffect.nebula, 5, pointerX: .3, pointerY: .4);
      reference.layers(AsciiEffect.nebula, 5, pointerX: .3, pointerY: .4);
      final snapshot = grid.snapshot();
      for (final progress in [0.0, .5, 1.0]) {
        final cells = <(int, int, int, int)>[];
        grid.paintCells(
          AsciiEffect.terrain,
          9,
          (x, y, code, ink) => cells.add((x, y, code, ink)),
          glyphs: glyphs,
          density: .8,
          previous: snapshot,
          progress: progress,
          protectCenter: true,
        );
        final rows = reference.frame(
          AsciiEffect.terrain,
          9,
          glyphs: glyphs,
          density: .8,
          previous: snapshot,
          progress: progress,
          protectCenter: true,
        );
        final expected = <(int, int, int, int)>[];
        for (final (y, row) in rows.indexed) {
          var x = 0;
          for (final run in row) {
            for (final code in run.text.codeUnits) {
              if (code != 32) expected.add((x, y, code, run.ink));
              x++;
            }
          }
        }
        expect(cells, expected);
        expect(grid.text, reference.text);
      }
      expect(
        grid.layers(AsciiEffect.nebula, 5, pointerX: .7, pointerY: .3),
        reference.layers(AsciiEffect.nebula, 5, pointerX: .7, pointerY: .3),
      );
    }
  });

  test(
    'all Ascii scheme pairs produce usable light and dark control palettes',
    () {
      expect(
        AsciiScheme.values.expand((s) => [s.light, s.dark]),
        unorderedEquals(AsciiPalette.values),
      );
      final themes = AsciiScheme.values.map((s) => s.theme).toList();
      expect(validateThemes([...ArcaneTheme.presets, ...themes]), isEmpty);
      for (final scheme in AsciiScheme.values) {
        final theme = scheme.theme;
        expect(theme.surfaceStyle, SurfaceStyle.terminal);
        expect(theme.radius, 0);
        expect(theme.font, 'monospace');
        expect(
          theme.preferences(highContrast: true).colors,
          same(Palette.contrast),
        );
        for (final dark in [false, true]) {
          final source = dark ? scheme.dark : scheme.light;
          final palette = theme.preferences(dark: dark).colors;
          expect(source.seed.isDark, dark);
          expect(palette.background, source.background);
          expect(palette.accent, source.cyan);
          expect(palette.fill(ButtonVariant.success), source.green);
          expect(palette.fill(ButtonVariant.warning), source.amber);
          expect(palette.fill(ButtonVariant.destructive), source.coral);
        }
      }
    },
  );
  test(
    'adaptive resolution ignores spikes and requires sustained recovery',
    () {
      final policy = AsciiSampling();
      void record(int count, {bool slow = false, bool fast = false}) {
        for (var i = 0; i < count; i++) {
          policy.record(slow: slow, fast: fast);
        }
      }

      for (var i = 0; i < 20; i++) {
        record(1, slow: true);
        record(2);
      }
      expect(policy.compact, isFalse);
      record(5, slow: true);
      expect(policy.compact, isTrue);
      record(89, fast: true);
      record(1);
      record(89, fast: true);
      expect(policy.compact, isTrue);
      record(1, fast: true);
      expect(policy.compact, isFalse);
      record(5, slow: true);
      policy.reset();
      expect(policy.compact, isFalse);
    },
  );
  test('transparent and blank pictures retain every line in colored runs', () {
    for (final mode in AsciiImageColor.values) {
      for (final alpha in [0, 255]) {
        final picture = AsciiRaster(
          1,
          1,
          Uint8List.fromList([0, 0, 0, alpha]),
        ).convert(columns: 8, color: mode);
        final art = AsciiArt(picture.text, picture: picture);
        expect(picture.text.trim(), isEmpty);
        expect(art.colors.map((run) => run.$2).join(), picture.text);
      }
    }
  });

  test(
    'color layers and native runs agree during pointer movement and exit',
    () {
      const width = 48, height = 16;
      for (final effect in AsciiEffect.values) {
        final browser = AsciiGrid(width, height);
        final canvas = AsciiGrid(width, height);
        for (final interaction in AsciiInteraction.values) {
          for (final x in <double?>[.1, .4, .9, null]) {
            final planes = browser.layers(
              effect,
              7,
              interaction: interaction,
              pointerX: x,
              pointerY: x == null ? null : .5,
            );
            final expected = AsciiGrid(width, height).frame(
              effect,
              7,
              interaction: interaction,
              pointerX: x,
              pointerY: x == null ? null : .5,
            );
            final pixels = List<int>.filled(width * height, 0);
            for (final (index, plane) in planes.indexed) {
              for (final (row, line) in plane.split('\n').indexed) {
                for (final (col, code) in line.codeUnits.indexed) {
                  if (code == 32) continue;
                  final at = row * width + col;
                  if (pixels[at] != 0) {
                    fail('Overlapping inks at $at in $effect');
                  }
                  pixels[at] = index * 65536 + code;
                }
              }
            }
            final native = [
              for (final row in expected)
                for (final run in row)
                  for (final code in run.text.codeUnits)
                    code == 32 ? 0 : run.ink * 65536 + code,
            ];
            final cells = List<int>.filled(width * height, 0);
            var last = -1;
            canvas.paintCells(
              effect,
              7,
              (col, row, code, ink) {
                final at = row * width + col;
                if (at <= last || code == 32 || col < 0 || col >= width) {
                  fail('Invalid glyph at ($col,$row) in $effect');
                }
                last = at;
                cells[at] = ink * 65536 + code;
              },
              interaction: interaction,
              pointerX: x,
              pointerY: x == null ? null : .5,
            );
            expect(cells, native, reason: '$effect $interaction at $x');
            expect(canvas.text, browser.text);
            expect(pixels, native, reason: '$effect $interaction at $x');
          }
        }
      }
    },
  );
}
