part of 'grid.dart';

extension _Landscapes on AsciiGrid {
  bool _landscape(
    AsciiEffect effect,
    double tick,
    double density,
    double dx,
    double dy,
  ) {
    final t = tick * .06;
    switch (effect) {
      case AsciiEffect.blackHole:
        _lens(t, density, dx, dy);
      case AsciiEffect.ocean:
        _ocean(t, density, dx, dy);
      case AsciiEffect.cybercity:
        _city(t, density, dx, dy);
      case AsciiEffect.dna:
        _helix(t, density, dx, dy);
      case AsciiEffect.topography:
        _contours(t, density, dx, dy);
      case AsciiEffect.fireflies:
        _swarm(t, density, dx, dy);
      case AsciiEffect.constellations:
        _skyMap(t, density, dx, dy);
      case AsciiEffect.vortex:
        _tunnel(t, density, dx, dy);
      default:
        return false;
    }
    return true;
  }

  // The rear half of each orbit forms a secondary image above the shadow.
  void _lens(double t, double density, double dx, double dy) {
    final r = math.min(width * .19, height * .48);
    final cx = width * (.5 + .3 * dx), cy = height * (.5 + .3 * dy);
    for (int n = 0; n < width * height * density; n++) {
      final a = n * 2.39996 + t * (1.9 - n % 53 / 45);
      final radius = r * (1.03 + 1.43 * math.pow(n % 53 / 53, 1.65));
      final x = math.cos(a) * radius, z = math.sin(a);
      final y = z * (.16 + .12 * dy) * radius - .12 * x;
      if (z < 0) {
        final bent = math.sqrt(math.max(0, r * r * 1.08 - x * x));
        final arc = math.max(-y, bent + (-z) * (radius - r) * .41);
        _dot(cx + x, cy - arc * .6, n % 5 == 0 ? 12 : 3);
        if (n.isEven) _dot(cx + x, cy + arc * .55, 8);
      } else {
        _dot(
          cx + x,
          cy + y * .6,
          n % 53 < 8
              ? 12
              : x > 0
              ? 2
              : 3,
        );
      }
    }
  }

  void _ocean(double t, double density, double dx, double dy) {
    final horizon = height * (.21 + dy * .16);
    for (int row = 0; row < 22 * density; row++) {
      final depth = ((row / (22 * density) + t * .042) % 1);
      final y = horizon + depth * depth * height * .79;
      for (int i = 0; i < width * 2; i++) {
        final x = i * .5;
        final a = x / width * (42 - 29 * depth) + depth * 23 - t * 1.8 + dx * 6;
        final h =
            math.sin(a) +
            .43 * math.sin(2.1 * a + t * 2) +
            .3 * math.sin(x * .37 - t);
        final py = y + h * (.24 + depth * height * .065);
        _dot(
          x,
          py,
          h < -.94
              ? 12
              : depth < .22
              ? 7
              : row % 3 == 0
              ? 1
              : 0,
        );
        if (h < -1.2 && i % 3 == 0) _dot(x, py - .45, 4);
      }
    }
  }

  void _city(double t, double density, double dx, double dy) {
    for (int layer = 0; layer < 3; layer++) {
      final size = 5 + layer * 4;
      for (int n = -3; n < width ~/ size + 4; n++) {
        final h = (n * 179 + seed + layer * 61) % 97;
        final left = n * size + (dx * (layer + 1) * 5).round();
        final roof = (height * (.15 + .19 * layer + .32 * h / 97 + dy * .1))
            .round();
        if (h % 3 == 0) {
          _mark(left + 2, roof - 2, 43, 3);
          _mark(left + 2, roof - 1, 0x2502, 1);
        }
        for (int y = roof; y < height; y++) {
          for (int i = 0; i < size - 1; i++) {
            final on =
                (y * 71 + h + i * 17 + (t * .72).floor()) % 41 < 14 * density;
            final wall = i == 0 || i == size - 2;
            _mark(
              left + i,
              y,
              y == roof
                  ? 0x2500
                  : wall
                  ? 0x2502
                  : y.isEven && i.isEven && on
                  ? 0x25aa
                  : 32,
              wall || y == roof
                  ? 7
                  : layer == 0
                  ? 6
                  : h % 2 == 0
                  ? 3
                  : 0,
            );
          }
        }
      }
    }
    for (int n = 0; n < width * density; n++) {
      final row = (n * 37 + t * 19) % height;
      _mark((n * 73 - row * .32).floor() % width, row.floor(), 47, 6);
    }
    for (int lane = 0; lane < 2; lane++) {
      for (int i = 0; i < width; i += 23) {
        final x = (i + (lane == 0 ? t * 14 : 7 - t * 19)).floor() % width;
        final y = height - 4 + lane * 2;
        for (int a = 0; a < 5; a++) {
          _mark(
            (x + a) % width,
            y,
            a == 2 ? 0x25c6 : 0x2500,
            lane == 0 ? 2 : 0,
          );
        }
      }
    }
  }

  void _helix(double t, double density, double dx, double dy) {
    for (int i = 0; i < width * 2; i++) {
      final x = i * .5, a = x / width * math.pi * 4 + t + dx * 4;
      final h = math.sin(a) * height * .3;
      final center = height * (.5 + dy * .18 + .075 * math.cos(a * .45));
      if (i % math.max(3, (7 / density).round()) == 0) {
        for (double j = -h.abs(); j < h.abs(); j += .65) {
          _dot(x, center + j, j < 0 ? 9 : 10);
        }
      }
      for (final side in [-1, 1]) {
        final y = center + h * side;
        final front = side * math.cos(a) > 0;
        for (double j = 0; j < (front ? 1.5 : .8); j += .25) {
          _dot(x, y + j, (side > 0 ? 0 : 2) + (front ? 0 : 6));
        }
      }
    }
  }

  void _contours(double t, double density, double dx, double dy) {
    // Trace crossings of equal elevations along both axes.
    final prior = Int32List(width * 2);
    for (int y = 0; y < height * 3; y++) {
      final v = y / (height * 3) * 8 + dy * 3;
      final sw = math.sin(v * .82 + t * .27), cw = math.cos(v * 1.54 - t * .43);
      int last = 0;
      for (int i = 0; i < width * 2; i++) {
        final u = i / width * 5 + dx * 3;
        final z =
            math.sin(u + sw + t * .22) +
            sw +
            .36 * math.cos(u * 2 - v + t * .51) +
            cw * .51;
        final k = (z * 3.2 * density).floor();
        if ((i > 0 && k != last) || (y > 0 && k != prior[i])) {
          _dot(i * .5, y / 3, k % 5);
        }
        prior[i] = last = k;
      }
    }
  }

  // Five groups follow moving centers. Individual phases give each
  // member a separate wingbeat, orbit and light cycle.
  void _swarm(double t, double density, double dx, double dy) {
    final agents = List.generate((width * 1.4 * density).round(), (i) {
      final phase = i * 2.39996 + seed, a = i % 5 * 1.257 + t * .44;
      final x =
          width *
          (.5 +
              .31 * math.cos(a) +
              dx * .22 +
              .125 * math.sin(phase + t * .9) +
              .06 * math.cos(phase * 5 + t * 2));
      final y =
          height *
          (.5 +
              .32 * math.sin(a * 2 + t * .21 + .3) +
              dy * .22 +
              .155 * math.cos(2 * phase + t * 1.14) +
              .08 * math.sin(t * 2 + phase));
      return (x, y);
    });
    for (final (i, (u, v)) in agents.indexed) {
      // Flock members share a leader's velocity. Steer clear of neighbors
      // in the same flock without requiring a simulation on the server.
      double x = u, y = v;
      for (int j = i % 5; j < agents.length; j += 5) {
        if (i == j) continue;
        final a = u - agents[j].$1, b = v - agents[j].$2;
        final d = a * a + 2.7 * b * b;
        if (d < 25) {
          final separation = (25 - d) / (25 * (1 + d));
          x += a * separation;
          y += b * separation;
        }
      }
      final glow = math.sin(t * 2.6 + i * 1.923 + seed);
      _mark(
        x.floor(),
        y.floor(),
        glow > .81
            ? 0x2726
            : glow > .3
            ? 43
            : 183,
        glow > .8
            ? 3
            : glow > 0
            ? 4
            : 10,
      );
      if (glow > .91) {
        for (int j = 0; j < 14; j++) {
          _dot(
            x + .5 + 1.85 * math.cos(j * .45),
            y + .5 + 1.05 * math.sin(j * .45),
            9,
          );
        }
      }
    }
  }

  void _skyMap(double t, double density, double dx, double dy) {
    final stars = [
      for (int i = 0; i < 12 + 22 * density; i++)
        (
          width * (.5 + .43 * math.sin(seed + i * 1.61 + t * .16 + dx * .87)),
          height *
              (.5 +
                  .42 * math.sin(i * 3.78 + math.sin(i * 1.71) + t * .21 + dy)),
        ),
    ];
    for (int i = 0; i < stars.length; i++) {
      final (x, y) = stars[i];
      for (int j = 0; j < i; j++) {
        final u = stars[j].$1 - x, v = stars[j].$2 - y;
        final distance = math.sqrt(u * u + v * v * 2.72);
        if (distance > math.min(width * .26, height * .55)) continue;
        for (int k = 1; k < distance * 1.5; k++) {
          _dot(
            x + u * k / distance / 1.5,
            y + v * k / distance / 1.5,
            i.isEven ? 7 : 6,
          );
        }
      }
    }
    for (final (i, (x, y)) in stars.indexed) {
      _mark(
        x.floor(),
        y.floor(),
        i % 3 == 0 ? 0x2726 : 0x22c6,
        i % 3 == 0 ? 3 : 12,
      );
    }
  }

  void _tunnel(double t, double density, double dx, double dy) {
    for (int i = 0; i < width * height * .23 * density; i++) {
      final depth = (i * .618034 - t * .09) % 1;
      final r = .02 + .62 * depth * depth;
      final arm = i % 9;
      final a =
          arm * math.pi * 2 / 9 +
          depth * 6 +
          t * .7 +
          .12 * math.sin(i.toDouble());
      final x = width * (.5 + dx * (1 - depth) * .62 + r * math.cos(a));
      final y = height * (.5 + dy * (1 - depth) * .62 + r * math.sin(a));
      _mark(
        x.floor(),
        y.floor(),
        '·:.+*#@'[(depth * 7).floor()].codeUnitAt(0),
        arm % 5 + (depth < .33 ? 6 : 0),
      );
    }
  }
}
