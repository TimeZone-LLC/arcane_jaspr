part of 'grid.dart';

// All geometry is in character cells, except for the subcell Braille pen.
extension _Scenes on AsciiGrid {
  void _dot(double x, double y, int ink) {
    final px = (x * 2).floor(), py = (y * 4).floor();
    if (px < 0 || px >= width * 2 || py < 0 || py >= height * 4) return;
    final i = py ~/ 4 * width + px ~/ 2;
    final bit = const [1, 2, 4, 64, 8, 16, 32, 128][px % 2 * 4 + py % 4];
    final old = _cells[i];
    _cells[i] = (old >= 0x2800 && old < 0x2900 ? old : 0x2800) | bit;
    _inks[i] = ink;
  }

  // Two overlapping curtains. The tips of the rays follow different waves
  // from the bright lower folds, above a stationary, jagged horizon.
  void _aurora(double tick, double density, double dx, double dy) {
    final t = tick * .045 + dx * 2;
    for (int x = 0; x < width; x++) {
      final u = x / width;
      for (int layer = 0; layer < 2; layer++) {
        final a = 10 * u + t + layer * 3;
        final fold = math.sin(a + .48 * math.sin(2.6 * a - t * .4));
        final base =
            height *
            (.29 +
                layer * .12 +
                .14 * fold +
                .12 * dy +
                .034 * math.sin(a * 4 - t));
        final length =
            height *
            (.22 + .08 * math.sin(a * 4) + .065 * math.cos(x * 2.8 + t));
        final ink = layer == 0
            ? 1
            : fold > .2
            ? 0
            : 4;
        for (int j = 0; j < length; j++) {
          final light = (1 - j / length) * density;
          if (light < .16) continue;
          final glyph = '·:┆┊│⡇⣿'.codeUnitAt((light * 6).floor().clamp(0, 6));
          _mark(
            x,
            base.floor() - j,
            glyph,
            light < .4
                ? ink + 13
                : light < .83
                ? ink + 6
                : ink,
          );
        }
      }
      for (int range = 0; range < 2; range++) {
        final a = u * 16 + range * 5 + dx * (.25 + range * .5);
        final ridge =
            height *
            (.86 +
                .12 * range -
                .17 * math.sin(a).abs() -
                .055 * math.sin(a * 3.7).abs() -
                .028 * math.sin(a * 11).abs());
        for (int y = ridge.ceil(); y < height; y++) {
          final depth = y - ridge;
          final snow = depth < 1 + 1.8 * math.cos(a * 7);
          _mark(
            x,
            y,
            snow
                ? 0x2592
                : (x * 7 + y * 3) % 11 < 4 * density
                ? 0x2591
                : 32,
            snow ? (range == 0 ? 6 : 7) : (range == 0 ? 13 : 14),
          );
        }
        _dot(x + .25, ridge, range == 0 ? 0 : 1);
        _dot(x + .75, ridge, range == 0 ? 0 : 1);
      }
    }
  }

  // A striped sun, a flock and moving reflections on short wave crests.
  void _tide(double tick, double density, double dx, double dy) {
    final horizon = (height * (.71 + .09 * dy)).floor();
    final sun = width * (.824 + dx * .145);
    final radius = math.min(width * .14, height * .32);
    final cy =
        height *
        ((width < 100 ? .18 : .28) + .11 * dy + .023 * math.sin(tick * .04));
    for (int y = 0; y < height; y++) {
      final v = (y - cy) * 1.66 / radius;
      if (v.abs() <= 1) {
        final half = radius * math.sqrt(1 - v * v);
        if (v < -.1 || y % 3 != 0) {
          for (int x = (sun - half).ceil(); x <= sun + half; x++) {
            _mark(
              x,
              y,
              v < -.5
                  ? 0x2588
                  : v < .3
                  ? 0x2593
                  : 0x2592,
              v < -.08 ? 3 : 2,
            );
          }
        }
      }
      if (y < horizon) continue;
      final z = (y - horizon) / (height - horizon);
      final t = tick * .14 + y * 9;
      final reflection = sun + radius * .32 * math.sin(t + z);
      for (int x = 0; x < width; x++) {
        final crest =
            math.sin(x * .21 + t) + .65 * math.cos(x * .44 - t * .72 + y);
        final warm =
            (x - reflection).abs() < radius * (.84 - z * .53 + crest * .32);
        final strength = (crest + density - z * .6 + (warm ? .55 : 0));
        if (strength < .85 && y != horizon) {
          _mark(x, y, 32, 0);
          continue;
        }
        final ink = warm ? (crest > .65 ? 3 : 2) : (z > .47 ? 1 : 0);
        _mark(
          x,
          y,
          y == horizon
              ? 0x2500
              : strength < 1.25
              ? 183
              : strength < 2
              ? 0x2500
              : 0x2582,
          strength > 1.85 ? ink : ink + 6,
        );
      }
    }
    for (int i = 0; i < 5 * density; i++) {
      final x =
          ((.17 * width + i * 6 + tick * .25 + dx * 6) % (width + 6)).floor() -
          3;
      final y =
          (height * (.19 + .037 * (i - 2).abs()) + math.sin(tick * .11 + i))
              .round();
      final wings = math.sin(tick * .32 + i) > 0 ? r'\_/' : '/‾\\';
      for (int k = 0; k < 3; k++) {
        _mark(x + k, y, wings.codeUnitAt(k), 3);
      }
    }
  }

  void _rain(
    double tick,
    double density,
    double? px,
    double? py,
    double strength,
  ) {
    const alphabet = '01.:+=?#%<>[]{}*ABEF3789';
    for (int x = 0; x < width; x++) {
      final stream = (x * 71 + seed) % 113;
      if (stream > 65 * density) continue;
      final length = (height * (.18 + .34 * (stream % 7) / 6)).ceil();
      final head =
          ((tick * (.47 + stream % 13 * .08) + stream * 19) % (height + length))
              .floor();
      for (int j = 0; j < length; j++) {
        final y = head - j;
        if (y < 0 || y >= height) continue;
        var column = x;
        if (px != null && py != null) {
          final u = x / width - px, v = y / height - py;
          column += (u * width * .014 * strength / (.005 + u * u + v * v))
              .round();
        }
        final symbol =
            (stream * 13 + y * 7 + (tick * .31 + j * .4).floor()) %
            alphabet.length;
        final ink = stream % 4 == 0 ? 0 : 4;
        _mark(
          column,
          y,
          alphabet.codeUnitAt(symbol),
          j == 0
              ? 12
              : j < length * .24
              ? ink
              : j < length * .6
              ? ink + 6
              : ink + 13,
        );
      }
    }
  }

  // Draw each ridge from back to front. Clip the hidden contours at the
  // next crest and connect samples along receding meridians.
  void _terrain(double tick, double density, double dx, double dy) {
    final rows = (8 + density * 15).round();
    final last = Float64List(width * 2);
    for (int row = 0; row <= rows; row++) {
      final z = row / rows;
      final t = tick * .05 - z * 5;
      final ink = z < .32
          ? 1
          : z < .7
          ? 0
          : 4;
      for (int i = 0; i < width * 2; i++) {
        final x = i * .5;
        final u = (x / width - .5 - .18 * dx) / (.5 + z);
        final wave = math.cos(u * 16 + t) + .52 * math.cos(u * 29 - t * 1.25);
        final y =
            height *
            (.53 +
                .57 * z * z +
                dy * .19 -
                (.15 + wave * .15) * math.min(1, u.abs() * 4));
        if (row > 0) {
          for (int k = y.ceil(); k < last[i]; k++) {
            _mark(i ~/ 2, k, 32, 0);
          }
          if ((u * 30 - (u * 30).round()).abs() < 10 / width) {
            for (double k = last[i]; k < y; k += .5) {
              _dot(x, k, ink + 6);
            }
          }
        }
        last[i] = y;
        _dot(x, y, row % 3 == 0 ? ink : ink + 6);
      }
    }
  }

  // Phase-shift a family of polar curves so the petals open in succession.
  void _bloom(double tick, double density, double dx, double dy) {
    final loops = (density * 17).ceil();
    final steps = 6 * math.max(width, height * 2);
    final t = tick * .036;
    for (int n = 0; n < loops; n++) {
      final z = n / loops;
      final ink = const [1, 2, 3, 4, 0][n * 5 ~/ loops];
      final spin = .24 * t + dx * .65 + z * .65;
      for (int i = 0; i < steps; i++) {
        final a = 2 * math.pi * i / steps;
        final petal = math.cos(8 * a + z * 3 + t);
        final radius =
            .23 +
            .14 * z +
            (.09 + dy * .06) * petal +
            .038 * math.sin(3 * a - t + 5 * z);
        _dot(
          width * (.5 + radius * math.cos(a + spin)),
          height * (.5 + radius * math.sin(a + spin)),
          n % 3 == 0 ? ink : ink + 6,
        );
      }
    }
  }

  void _meteors(double tick, double density, double dx, double dy) {
    final moonX = width * (.155 + dx * .1), moonY = height * (.174 + dy * .09);
    final radius = math.min(width * .11, height * .22);
    for (double x = -radius; x < radius; x += .5) {
      for (double y = -radius; y < radius; y += .4) {
        if (x * x + y * y > radius * radius) continue;
        final a = x - radius * .42, b = y + radius * .24;
        if (a * a + b * b > radius * radius) {
          _dot(moonX + x, moonY + y / 1.66, 3);
        }
      }
    }
    for (int i = 0; i < density * 26; i++) {
      final f = (i * 37 + seed) % 89;
      final phase = (tick * (.007 + .00014 * (f % 33)) + f * .19) % 1.5;
      final slope = .46 + .36 * dx;
      final u = ((i * .618 + .33) % 1.2) + .18 - phase * slope;
      final v = phase - .15 + .2 * dy;
      final ink = i % 5;
      final length = (.12 + .15 * (f % 11) / 10);
      for (double j = 0; j < length; j += .23 / math.max(width, height * 2)) {
        final z = j / length;
        if (z < .14) {
          _dot((u + j * slope) * width, (v - j) * height + .25, ink);
        }
        _dot(
          (u + j * slope) * width,
          (v - j) * height,
          z < .26
              ? ink
              : z < .65
              ? ink + 6
              : ink + 13,
        );
      }
      _mark(
        (u * width).floor(),
        (v * height).floor(),
        i.isEven ? 0x2726 : 43,
        12,
      );
    }
  }
}
