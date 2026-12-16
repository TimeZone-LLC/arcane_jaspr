import 'dart:math' as math;
import 'dart:typed_data';
import 'package:arcane_jaspr/arcane_jaspr.dart';
import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart';
import 'package:arcane_jaspr_ascii/src/renderers/chart.dart';
import 'package:arcane_jaspr_ascii/src/renderers/progress.dart';
import 'package:jaspr_test/server_test.dart';

double luminance(int argb) {
  double channel(int shift) {
    final v = ((argb >> shift) & 255) / 255;
    return v <= .04045
        ? v / 12.92
        : math.pow((v + .055) / 1.055, 2.4).toDouble();
  }

  return .2126 * channel(16) + .7152 * channel(8) + .0722 * channel(0);
}

void main() {
  test('local edits match a fresh render after jumps and release', () {
    for (final brush in AsciiInteraction.values) {
      final grid = AsciiGrid(144, 54);
      List<String> render(AsciiGrid grid, double? x) => grid.layers(
        AsciiEffect.nebula,
        12,
        interaction: brush,
        pointerX: x,
        pointerY: x == null ? null : .3,
        protectCenter: true,
      );
      for (final x in <double?>[.23, .24, .25, .63, .99, 0, .55, null]) {
        expect(
          render(grid, x),
          render(AsciiGrid(144, 54), x),
          reason: '$brush at $x',
        );
      }
    }
  });
  test('custom glyphs survive the frame export', () {
    final grid = AsciiGrid(90, 36);
    final rows = grid.frame(
      AsciiEffect.blackHole,
      5,
      glyphs: AsciiGlyphs.binary,
    );
    expect(grid.text, contains('1'));
    expect(grid.text, matches(RegExp(r'^[01\s]+$')));
    expect(
      rows.map((r) => r.map((v) => v.text).join().trimRight()).join('\n'),
      grid.text,
    );
  });
  test('transparent pixels stay blank when inverted', () {
    final source = AsciiRaster(
      3,
      1,
      Uint8List.fromList([255, 255, 255, 255, 0, 0, 0, 255, 255, 255, 255, 0]),
    );
    expect(source.convert(columns: 3).text, '@  ');
    expect(source.convert(columns: 3, ramp: '.🌟').text, '🌟. ');
    expect(() => source.convert(ramp: '🌟'), throwsArgumentError);
    expect(() => source.convert(ramp: 'a\tb'), throwsArgumentError);
    expect(source.convert(columns: 3, invert: true).text, ' @ ');
    expect(source.convert(columns: 3, ramp: ' .#').text, '#  ');
    expect(() => AsciiRaster(2, 2, Uint8List(2)), throwsArgumentError);
    expect(() => source.convert(columns: 0), throwsArgumentError);
    expect(AsciiRaster(1, 640, Uint8List(2560)).convert().rows, 72);
  });
  test('plots interpolate, scale signed values and handle flat lines', () {
    expect(asciiSparkline([]), '');
    expect(asciiSparkline([-4, 0, 4]), '▁▅█');
    expect(asciiSparkline(<double>[3, 3]), '▄▄');
    expect(asciiWaveform([1], columns: 2, rows: 1), '⠉⠉');
    expect(asciiWaveform([0, 1], columns: 5, rows: 2).length, 11);
  });
  for (final palette in AsciiPalette.values) {
    test('${palette.name} text and accents meet AA on the canvas', () {
      final a = luminance(palette.background);
      for (final ink in [
        palette.foreground,
        palette.cyan,
        palette.violet,
        palette.amber,
        palette.green,
        palette.coral,
      ]) {
        final b = luminance(ink);
        expect(
          (math.max(a, b) + .05) / (math.min(a, b) + .05),
          greaterThanOrEqualTo(4.5),
        );
      }
    });
  }
  test('banners preserve letter spacing and support plain-text copying', () {
    expect(asciiBanner('a 1', ink: '#').split('\n').first, ' ###          #');
    expect(asciiBanner('A', ink: ' '), asciiBanner('A'));
    expect(asciiBanner('Å!'), 'Å!');
    for (final ink in asciiFamilies.values) {
      expect(asciiBanner('Arcane', ink: ink).split('\n'), hasLength(7));
    }
  });
  test('fallback preserves grid spacing and density', () {
    expect(asciiFallback('┌──┐\n│⠀⣿│'), '+--+\n| @|');
  });
  test('partial blocks round and clamp at the endpoints', () {
    expect(blockMeter(-1, cells: 3), '░░░');
    expect(blockMeter(.5, cells: 3), '█▌░');
    expect(blockMeter(4, cells: 3), '███');
  });
  for (final effect in AsciiEffect.values) {
    test(
      '${effect.name} layers preserve the ink and position of each glyph',
      () {
        const width = 83, height = 32;
        final grid = AsciiGrid(width, height);
        for (final t in [0.0, 12.75]) {
          final layers = grid.layers(effect, t, protectCenter: true);
          final frame = grid.frame(effect, t, protectCenter: true);
          expect(
            grid.layers(
              effect,
              t,
              protectCenter: true,
              pointerX: .18,
              pointerY: .73,
              pointerStrength: 0,
            ),
            layers,
          );
          final expected = <int, (int, int)>{};
          final actual = <int, (int, int)>{};
          for (final (y, row) in frame.indexed) {
            int i = y * width;
            for (final run in row) {
              for (final code in run.text.codeUnits) {
                if (code != 32) expected[i] = (code, run.ink);
                i++;
              }
            }
          }
          for (final (ink, layer) in layers.indexed) {
            final lines = layer.split('\n');
            expect(lines.length, lessThanOrEqualTo(height));
            for (final (y, line) in lines.indexed) {
              expect(line.length, lessThanOrEqualTo(width));
              for (final (x, code) in line.codeUnits.indexed) {
                if (code == 32) continue;
                final i = y * width + x;
                expect(actual.containsKey(i), isFalse);
                actual[i] = (code, ink);
              }
            }
          }
          expect(actual, expected);
        }
        expect(grid.layers(effect, 1, density: 0), everyElement(isEmpty));
        expect(
          grid.layers(effect, 1, density: 3),
          grid.layers(effect, 1, density: 1.5),
        );
        expect(
          grid.layers(effect, 5, pointerX: .3, pointerY: .15),
          isNot(equals(grid.layers(effect, 5))),
        );
      },
    );
    test('${effect.name} is reproducible across renders and bounded', () {
      const width = 83;
      final grid = AsciiGrid(width, 32);
      final initial = grid.frame(effect, 0);
      final next = grid.frame(effect, 21);
      expect(next, isNot(equals(initial)));
      expect(grid.frame(effect, 0), initial);
      expect(AsciiGrid(width, 32).frame(effect, 21), next);
      for (final row in next) {
        expect(row.map((r) => r.text).join().length, width);
      }
    });
  }
  test('scene reveal uses the previous drawing and finishes at the target', () {
    final grid = AsciiGrid(103, 35);
    final before = grid.layers(AsciiEffect.aurora, 11);
    final snapshot = grid.snapshot();
    final after = grid.layers(AsciiEffect.rain, 12);
    List<String> at(double progress) => grid.layers(
      AsciiEffect.rain,
      12,
      previous: snapshot,
      progress: progress,
    );
    expect(at(0), before);
    expect(at(.5), isNot(equals(before)));
    expect(at(.5), isNot(equals(after)));
    expect(at(1), after);
    final resized = AsciiGrid(75, 40);
    expect(
      resized.layers(AsciiEffect.tide, 2, previous: snapshot, progress: .2),
      resized.layers(AsciiEffect.tide, 2),
    );
  });
  test('orbits respect the seed, pointer and reading area', () {
    final grid = AsciiGrid(128, 50);
    const effect = AsciiEffect.nebula;
    final initial = grid.frame(effect, 0);
    expect(
      AsciiGrid(128, 50, seed: 7).frame(effect, 0),
      isNot(equals(initial)),
    );
    expect(
      grid.frame(effect, 0, pointerX: .5, pointerY: .25),
      isNot(equals(initial)),
    );
    final masked = grid.frame(effect, 0, protectCenter: true);
    // The spiral is visible behind the title, with quieter ink for contrast.
    final center = [
      for (final row in masked.skip(22).take(6))
        ...row
            .expand((run) => run.text.codeUnits.map((c) => (c, run.ink)))
            .skip(48)
            .take(32)
            .where((cell) => cell.$1 != 32),
    ];
    expect(center, isNotEmpty);
    expect(center.every((cell) => cell.$2 >= 13), isTrue);
    expect(masked.expand((row) => row).any((r) => r.ink < 6), isTrue);
  });
  testServer('server includes still artwork and accessible content', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneThemeProvider(
        stylesheet: AsciiStylesheet(),
        child: AsciiNebula(
          child: Column(
            children: [
              AsciiHeading('ASCII'),
              AsciiText('Search the stars'),
              Button(label: 'Explore', href: '/docs'),
              TextInput(label: 'Query', value: 'Vega'),
            ],
          ),
        ),
      ),
    );
    final body = (await tester.request('/')).body;
    expect(body, contains('aria-label="ASCII"'));
    expect(body, contains(RegExp('class="ascii-grid"[^>]*aria-hidden="true"')));
    expect(body, contains(RegExp('[⠁-⣿]')));
    expect(body, contains('href="/docs"'));
    expect(body, contains('value="Vega"'));
    expect(body, contains('Search the stars'));
    expect(body, contains('ascii-edges'));
  });
  testServer('Braille chart plots signed values on opposite sides of zero', (
    tester,
  ) async {
    tester.pumpComponent(
      const AsciiChart(
        ChartProps(
          points: [
            ChartPointProps(label: 'Low', value: -5),
            ChartPointProps(label: 'High', value: 5),
          ],
        ),
      ),
    );
    final body = (await tester.request('/')).body;
    final plot = RegExp(
      '[⠁-⣿⠀]{30}',
    ).allMatches(body).map((m) => m[0]!).toList();
    expect(plot, hasLength(3));
    expect(plot.first[0], '⠀');
    expect(plot.last[0], isNot('⠀'));
    expect(plot.first[29], isNot('⠀'));
    expect(plot.last[29], '⠀');
    expect(body, contains('-5'));
  });
  test('theme is self-contained', () {
    const sheet = AsciiStylesheet();
    expect(sheet.id, 'ascii');
    expect(sheet.renderers, isA<AsciiRenderers>());
    expect(sheet.layouts, isA<AsciiLayouts>());
    expect(sheet.fontFaces, contains('data:font/woff2'));
    expect(sheet.fontFaces, contains('font-family:ArcaneCells'));
    expect(
      sheet.componentCss,
      isNot(contains(RegExp(r'gradient\(|url\(|<svg|<canvas'))),
    );
  });
}
