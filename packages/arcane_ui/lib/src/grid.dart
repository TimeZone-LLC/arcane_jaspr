import 'dart:math' as math;
import 'dart:typed_data';

part 'scenes.dart';
part 'landscapes.dart';
part 'cells.dart';

enum AsciiInteraction { scene, attract, disperse, ripple }

enum AsciiGlyphs { original, terminal, blocks, stars, binary }

enum AsciiEffect {
  nebula,
  wave,
  dust,
  constellation,
  ripple,
  flow,
  pulse,
  morph,
  trace,
  aurora,
  tide,
  rain,
  terrain,
  bloom,
  meteors,
  blackHole,
  ocean,
  cybercity,
  dna,
  topography,
  fireflies,
  constellations,
  vortex,
}

/// Frozen glyphs used for a short reveal when switching effects.
final class AsciiSnapshot {
  final int _width;
  final Uint16List _cells;
  final Uint8List _inks;

  AsciiSnapshot._(AsciiGrid grid)
    : _width = grid.width,
      _cells = Uint16List.fromList(grid._cells),
      _inks = Uint8List.fromList(grid._inks);
}

typedef AsciiRun = ({int ink, String text});
typedef _Orbit = ({double u, double v, double lift, int band, double scatter});

/// A deterministic, reusable field. Coordinates are normalized to the available
/// box. Each Braille cell collects a 2 by 4 array of projected points.
class AsciiGrid {
  final int width, height, seed;
  late final _orbits = _makeOrbits();
  final _cos = Float64List(64), _sin = Float64List(64);
  final List<(int, int, int)> _stars = [];
  late final _masks = Uint8List(width * height);
  late final _cells = Uint16List(width * height);
  late final _inks = Uint8List(width * height);
  late final _depth = _readingDepth();

  // Map the foreground into a soft pool of light. There are still visible
  // stars between the letters. The pool narrows gradually towards the actions.
  Uint8List _readingDepth() {
    final w = (54 / width).clamp(.24, .48);
    final h = (14 / height).clamp(.17, width < 90 ? .245 : .31);
    return Uint8List.fromList(
      List.generate(width * height, (i) {
        final y = ((i ~/ width + .5) / height - .5) / h;
        final taper = 1 - .26 * (1 + math.sin(y.clamp(-1.0, 1.0) * 1.57));
        final x = ((i % width + .5) / width - .5) / (w * taper);
        final d = x * x * x * x + y * y * y * y;
        // A little stable dithering keeps the shade changes out of sync.
        final noise = ((i * 997 + seed * 31) % 103) / 103;
        return (255 * (d / (d + 2) + .09 * (noise - .5))).round().clamp(0, 255);
      }),
    );
  }

  AsciiGrid(this.width, this.height, {this.seed = 451})
    : assert(width > 0 && height > 0) {
    // The same integer operations on the VM and in JavaScript.
    int state = seed & 0xffffff;
    double random() {
      state = (state * 1664525 + 1013904223) & 0xffffff;
      return state / 0x1000000;
    }

    for (int n = 0; n < width * height ~/ 47; n++) {
      _stars.add((
        (random() * width).floor(),
        (random() * height).floor(),
        (random() * 100).floor(),
      ));
    }
    _random = random;
  }

  late final double Function() _random;

  // Only the galaxy needs the particle table. Group neighboring orbits
  // so their rotation can be evaluated once per band per frame.
  List<_Orbit> _makeOrbits() {
    final random = _random;
    return List.generate(width * height * 2, (n) {
      final radius = math.sqrt(random());
      final scatter = (random() + random() + random() - 1.5);
      final phase =
          (n % 2) * math.pi + radius * 5.7 + scatter * (.21 + random() * .55);
      return (
        u: radius * math.cos(phase),
        v: radius * math.sin(phase),
        lift: 1 + .55 * (1 - radius),
        band: ((1 - radius) * 63).round(),
        scatter: (random() - .5) * .08,
      );
    }, growable: false);
  }

  void _mark(int x, int y, int char, int ink) {
    if (x < 0 || x >= width || y < 0 || y >= height) return;
    final i = y * width + x;
    _cells[i] = char;
    _inks[i] = ink;
  }

  AsciiSnapshot snapshot() => AsciiSnapshot._(this);

  // Reveal a new drawing with a traveling front of scattered dots. Only
  // the outgoing still is retained, so the cost stays at one scene per tick.
  void _reveal(AsciiSnapshot previous, double progress) {
    if (progress >= 1 ||
        previous._width != width ||
        previous._cells.length != _cells.length) {
      return;
    }
    for (int i = 0; i < _cells.length; i++) {
      final x = i % width, y = i ~/ width;
      final noise = ((x * 139 + y * 271 + x * y) % 101) / 101;
      final arrival = .72 * x / width + .14 * y / height + .14 * noise;
      if (arrival >= progress) {
        _cells[i] = previous._cells[i];
        _inks[i] = previous._inks[i];
      } else if (arrival + .06 > progress &&
          progress < .94 &&
          (_cells[i] != 32 || previous._cells[i] != 32)) {
        _cells[i] = noise > .8 ? 43 : 183;
        _inks[i] = 6 + _inks[i] % 6;
      }
    }
  }

  void _paint(
    AsciiEffect effect,
    double tick, {
    double density = 1,
    double? pointerX,
    double? pointerY,
    double pointerStrength = 1,
    bool protectCenter = false,
  }) {
    _cells.fillRange(0, _cells.length, 32);
    _inks.fillRange(0, _inks.length, 0);
    final amount = density.clamp(0.0, 1.5);
    if (amount == 0) return;
    final strength = pointerStrength.clamp(0.0, 1.0);
    final dx = ((pointerX ?? .5) - .5) * strength,
        dy = ((pointerY ?? .5) - .5) * strength;
    for (final (x, y, b) in _stars) {
      if (b > amount * 93) continue;
      final drift = effect == AsciiEffect.dust
          ? (tick * (.12 + b * .003) + dx * width * b / 350).floor()
          : 0;
      _mark(
        (x + drift) % width,
        effect == AsciiEffect.dust
            ? (y + (dy * height * b / 350).round()) % height
            : y,
        b < 5
            ? 0x22c6
            : b < 10
            ? 43
            : 183,
        b < 10 ? 3 : 5,
      );
    }
    if (effect == AsciiEffect.nebula) {
      _masks.fillRange(0, _masks.length, 0);
      for (int i = 0; i < _cos.length; i++) {
        final a = tick * .006 + .42 * math.sin(tick * (.007 + .008 * i / 63));
        _cos[i] = math.cos(a);
        _sin[i] = math.sin(a);
      }
      // Portrait: tilt the orbital plane so the arms read above and
      // below the lettering instead of disappearing under the wordmark.
      final portrait = protectCenter && width < height * 1.85;
      final count = (_orbits.length * amount / 1.5).round();
      for (int n = 0; n < count; n++) {
        final p = _orbits[n];
        final c = _cos[p.band], s = _sin[p.band];
        final u = p.u * c - p.v * s;
        final v = p.u * s + p.v * c;
        final lift = protectCenter ? p.lift : 1.0;
        final x =
            .5 + (portrait ? .29 * u + .23 * v : .45 * u + .15 * v) * lift;
        final y =
            .5 +
            (portrait ? -.37 * u + .27 * v : -.21 * u + .38 * v) * lift +
            p.scatter;
        final px = (x * width * 2).floor(), py = (y * height * 4).floor();
        if (px < 0 || py < 0 || px >= 2 * width || py >= 4 * height) continue;
        final cell = py ~/ 4 * width + px ~/ 2;
        if (protectCenter && (n * 157 % 256) > 48 + _depth[cell]) continue;
        _masks[cell] |= const [
          1,
          2,
          4,
          64,
          8,
          16,
          32,
          128,
        ][px % 2 * 4 + py % 4];
      }
      for (int i = 0; i < _masks.length; i++) {
        final m = _masks[i];
        if (m == 0) continue;
        final x = i % width, y = i ~/ width;
        final region = x / width + .20 * (y / height - .5);
        final ink = region < .25
            ? 2
            : region < .48
            ? 1
            : region < .73
            ? 0
            : region < .88
            ? 3
            : 4;
        final sparse = (m & (m - 1)) == 0;
        final bright = (m & 0x1b) == 0x1b;
        _mark(x, y, 0x2800 + m, bright ? 12 : ink + (sparse ? 6 : 0));
      }
    } else if (effect == AsciiEffect.constellation) {
      final nodes = [
        for (int i = 0; i < 12; i++)
          (
            (width * (.06 + .88 * i / 11 + dx * .1)).floor(),
            (height * (.5 + .32 * math.sin(i * 2.2 + tick * .04 + dy * 2)))
                .floor(),
          ),
      ];
      for (int i = 1; i < nodes.length; i++) {
        final (x, y) = nodes[i - 1];
        final (a, b) = nodes[i];
        final steps = math.max(a - x, (b - y).abs());
        for (int j = 1; j < steps; j++) {
          _mark(
            x + ((a - x) * j / steps).round(),
            y + ((b - y) * j / steps).round(),
            183,
            1,
          );
        }
      }
      for (final (x, y) in nodes) {
        _mark(x, y, 0x2726, 3);
      }
    } else if (effect == AsciiEffect.aurora) {
      _aurora(tick, amount, dx, dy);
    } else if (effect == AsciiEffect.tide) {
      _tide(tick, amount, dx, dy);
    } else if (effect == AsciiEffect.rain) {
      _rain(tick, amount, pointerX, pointerY, strength);
    } else if (effect == AsciiEffect.terrain) {
      _terrain(tick, amount, dx, dy);
    } else if (effect == AsciiEffect.bloom) {
      _bloom(tick, amount, dx, dy);
    } else if (effect == AsciiEffect.meteors) {
      _meteors(tick, amount, dx, dy);
    } else if (_landscape(effect, tick, amount, dx, dy)) {
      // The scene has filled the grid.
    } else if (effect != AsciiEffect.dust) {
      for (int x = 0; x < width; x++) {
        final u = x / width - .5 - dx * .52;
        for (int y = 0; y < height; y++) {
          final v = y / height - .5 - dy * .52;
          final d = math.sqrt(u * u + v * v);
          final t = tick * .13;
          final power = switch (effect) {
            AsciiEffect.wave =>
              1 -
                  (v -
                              .20 * math.sin(u * 10 + t) -
                              .09 * math.sin(u * 24 - t * .4))
                          .abs() *
                      6,
            AsciiEffect.ripple => math.cos(d * 48 - t * 2) * .85,
            AsciiEffect.pulse => 1 - (d - .2 - .11 * math.sin(t)).abs() * 16,
            AsciiEffect.morph =>
              1 -
                  ((d + (.5 + .5 * math.sin(t)) * (u.abs() + v.abs() - d)) -
                              .35)
                          .abs() *
                      20,
            AsciiEffect.flow => v.abs() < .09 ? math.cos(u * 32 - t * 2) : 0.0,
            AsciiEffect.trace =>
              ((x / width - .5).abs() > .48 || (y / height - .5).abs() > .45) &&
                      math.atan2(v, u) + math.pi < ((t + dx + dy) % 7)
                  ? 1.0
                  : 0.0,
            _ => 0.0,
          };
          final index = (power * amount * 9).round().clamp(0, 9);
          if (index > 0) {
            _mark(
              x,
              y,
              effect == AsciiEffect.flow
                  ? 0x2192
                  : ' ·.:;+*#%@'.codeUnitAt(index),
              x * 5 ~/ width,
            );
          }
        }
      }
    }

    if (protectCenter) {
      for (int i = 0; i < _cells.length; i++) {
        if (_cells[i] == 32) continue;

        // Keep the sun and crescent luminous beyond the title. The text
        // occupies a narrower vertical band than the nebula's soft halo.
        final depth = _depth[i];
        if (effect == AsciiEffect.tide || effect == AsciiEffect.meteors) {
          final y = (i ~/ width + .5) / height;
          if (y < .28 || y > .71 || depth >= 128) continue;
        }
        if (depth < 100) {
          _inks[i] = 13 + _inks[i] % 6;
        } else if (depth < 178 && _inks[i] < 13) {
          _inks[i] = 6 + _inks[i] % 6;
        }
      }
    }
  }

  // A brush affects a small disc. Restore only the displaced cells between
  // ambient frames and reuse the untouched color planes during pointer moves.
  AsciiSnapshot? _base;
  (AsciiEffect, double, double, bool, AsciiGlyphs)? _baseKey;
  final _changed = <int>[];
  final _dirty = List.filled(inkCount, true);
  final _strings = List.filled(inkCount, '');
  bool _reused = false;
  bool get reusedGeometry => _reused;

  void _moveCells(
    AsciiInteraction brush,
    double x,
    double y,
    double strength,
    double phase,
  ) {
    final base = _base!;
    final radius = math.min(width * .31, height * .52);
    final cx = x * width, cy = y * height;
    final left = math.max(0, (cx - radius).floor()),
        right = math.min(width, (cx + radius).ceil());
    final top = math.max(0, (cy - radius * .62).floor()),
        bottom = math.min(height, (cy + radius * .62).ceil());
    final start = _changed.length;
    for (int row = top; row < bottom; row++) {
      for (int col = left; col < right; col++) {
        final i = row * width + col;
        if (base._cells[i] == 32) continue;
        final dx = col + .5 - cx, dy = (row + .5 - cy) * 1.65;
        if (dx * dx + dy * dy >= radius * radius) continue;
        _changed.add(i);
        _dirty[_inks[i]] = true;
        _cells[i] = 32;
      }
    }
    final count = _changed.length;
    for (int n = start; n < count; n++) {
      final i = _changed[n];
      final dx = i % width + .5 - cx, dy = i ~/ width + .5 - cy;
      final d = math.sqrt(dx * dx + dy * dy * 2.7225) / radius;
      final falloff = 1 - d;
      final force =
          strength *
          falloff *
          switch (brush) {
            AsciiInteraction.disperse => 1.35,
            AsciiInteraction.ripple => .68 * math.sin(d * 15 - phase),
            _ => -.85,
          };
      final tx = i % width + (dx * force).round(),
          ty = i ~/ width + (dy * force).round();
      if (tx < 0 || tx >= width || ty < 0 || ty >= height) continue;
      final j = ty * width + tx;
      if (_cells[j] != 32) _dirty[_inks[j]] = true;
      if (j != i) _changed.add(j);
      _cells[j] = base._cells[i];
      _inks[j] = base._inks[i];
    }
  }

  String get text => [
    for (int i = 0; i < _cells.length; i += width)
      String.fromCharCodes(_cells, i, i + width).trimRight(),
  ].join('\n');

  // With a stable element per ink, an animated field only changes text.
  // Crop the trailing spaces of each scanline before handing it to layout.
  static const inkCount = 19;
  // A plain list takes the JS array fast path in String.fromCharCodes.
  // With Uint16List, dart2js iterates and copies each code unit instead.
  late final _planes = List.generate(
    inkCount,
    (_) => List<int>.filled((width + 1) * height, 32),
  );
  final _lengths = Uint32List(inkCount);
  final _rows = Uint32List(inkCount);
  final _columns = Uint32List(inkCount);

  void _prepare(
    AsciiEffect effect,
    double tick, {
    double density = 1,
    double? pointerX,
    double? pointerY,
    double pointerStrength = 1,
    bool protectCenter = false,
    AsciiSnapshot? previous,
    double progress = 1,
    AsciiGlyphs glyphs = AsciiGlyphs.original,
    AsciiInteraction interaction = AsciiInteraction.scene,
    double? motionPhase,
  }) {
    final local =
        interaction != AsciiInteraction.scene || effect == AsciiEffect.nebula;
    final key = (effect, tick, density, protectCenter, glyphs);
    final brushing =
        pointerX != null && pointerY != null && pointerStrength > 0;
    final reuse = local && previous == null && _baseKey == key && _base != null;
    // Native draws can run between browser reads. Keep collecting dirty inks
    // until layers() consumes them, even when the base geometry is reused.
    if (!reuse) _dirty.fillRange(0, inkCount, true);
    _reused = reuse;
    if (reuse) {
      for (final i in _changed) {
        _dirty[_base!._inks[i]] = true;
        _cells[i] = _base!._cells[i];
        _inks[i] = _base!._inks[i];
      }
    } else {
      _paint(
        effect,
        tick,
        density: density,
        pointerX: local ? null : pointerX,
        pointerY: local ? null : pointerY,
        pointerStrength: pointerStrength,
        protectCenter: protectCenter,
      );
      final ramp = switch (glyphs) {
        AsciiGlyphs.original => '',
        AsciiGlyphs.terminal => '.:-+*#%@',
        AsciiGlyphs.blocks => '░▒▓█',
        AsciiGlyphs.stars => '·+⋆✧✦',
        AsciiGlyphs.binary => '01',
      };
      if (ramp.isNotEmpty) {
        for (int i = 0; i < _cells.length; i++) {
          if (_cells[i] != 32) {
            _cells[i] = ramp.codeUnitAt((_cells[i] + i) % ramp.length);
          }
        }
      }
      _baseKey = null;
      if (local && brushing && previous == null) {
        _baseKey = key;
        final base = _base ??= snapshot();
        base._cells.setAll(0, _cells);
        base._inks.setAll(0, _inks);
      }
    }
    _changed.clear();
    if (local && brushing && previous == null) {
      _moveCells(
        interaction,
        pointerX,
        pointerY,
        pointerStrength.clamp(0.0, 1.0),
        motionPhase ?? tick,
      );
    }
    if (previous != null) _reveal(previous, progress);
  }

  List<String> layers(
    AsciiEffect effect,
    double tick, {
    double density = 1,
    double? pointerX,
    double? pointerY,
    double pointerStrength = 1,
    bool protectCenter = false,
    AsciiSnapshot? previous,
    double progress = 1,
    AsciiGlyphs glyphs = AsciiGlyphs.original,
    AsciiInteraction interaction = AsciiInteraction.scene,
    double? motionPhase,
  }) {
    _prepare(
      effect,
      tick,
      density: density,
      pointerX: pointerX,
      pointerY: pointerY,
      pointerStrength: pointerStrength,
      protectCenter: protectCenter,
      previous: previous,
      progress: progress,
      glyphs: glyphs,
      interaction: interaction,
      motionPhase: motionPhase,
    );
    _lengths.fillRange(0, inkCount, 0);
    _rows.fillRange(0, inkCount, 0);
    _columns.fillRange(0, inkCount, 0);
    for (int i = 0; i < _cells.length; i++) {
      if (_cells[i] == 32) continue;
      final ink = _inks[i];
      if (!_dirty[ink]) continue;
      final plane = _planes[ink];
      final y = i ~/ width, x = i % width;
      var end = _lengths[ink];
      while (_rows[ink] < y) {
        plane[end++] = 10;
        _rows[ink]++;
        _columns[ink] = 0;
      }
      final start = end + x - _columns[ink];
      while (end < start) {
        plane[end++] = 32;
      }
      plane[end++] = _cells[i];
      _columns[ink] = x + 1;
      _lengths[ink] = end;
    }
    final result = List.generate(
      inkCount,
      (ink) => _dirty[ink]
          ? (_strings[ink] = String.fromCharCodes(
              _planes[ink],
              0,
              _lengths[ink],
            ))
          : _strings[ink],
    );
    _dirty.fillRange(0, inkCount, false);
    return result;
  }

  List<List<AsciiRun>> frame(
    AsciiEffect effect,
    double tick, {
    double density = 1,
    double? pointerX,
    double? pointerY,
    double pointerStrength = 1,
    bool protectCenter = false,
    AsciiSnapshot? previous,
    double progress = 1,
    AsciiGlyphs glyphs = AsciiGlyphs.original,
    AsciiInteraction interaction = AsciiInteraction.scene,
    double? motionPhase,
  }) {
    _prepare(
      effect,
      tick,
      density: density,
      pointerX: pointerX,
      pointerY: pointerY,
      pointerStrength: pointerStrength,
      protectCenter: protectCenter,
      previous: previous,
      progress: progress,
      glyphs: glyphs,
      interaction: interaction,
      motionPhase: motionPhase,
    );
    _baseKey = null; // frame() does not populate the browser layer cache.
    return List.generate(height, (y) {
      final runs = <AsciiRun>[];
      int start = y * width, ink = -1;
      final end = start + width;
      for (int i = start; i < end; i++) {
        if (_cells[i] == 32) continue;
        if (ink >= 0 && ink != _inks[i]) {
          runs.add((ink: ink, text: String.fromCharCodes(_cells, start, i)));
          start = i;
        }
        ink = _inks[i];
      }
      runs.add((
        ink: ink < 0 ? 0 : ink,
        text: String.fromCharCodes(_cells, start, end),
      ));
      return runs;
    });
  }
}
