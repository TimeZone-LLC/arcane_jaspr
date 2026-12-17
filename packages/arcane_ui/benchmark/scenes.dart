import 'dart:io';

import 'package:arcane_ui/arcane_ui.dart';

/// Measures portable simulation and character grouping, excluding host drawing.
void main() {
  for (final effect in AsciiEffect.values) {
    final grid = AsciiGrid(100, 32);
    final elapsed = <int>[];
    final timer = Stopwatch();
    for (var frame = 0; frame < 150; frame++) {
      timer
        ..reset()
        ..start();
      grid.frame(
        effect,
        frame / 6,
        pointerX: (frame % 100) / 100,
        pointerY: .5,
      );
      timer.stop();
      if (frame >= 30) elapsed.add(timer.elapsedMicroseconds);
    }
    elapsed.sort();
    stdout.writeln(
      '${effect.name},${elapsed[60]},${elapsed[113]},${elapsed.last}',
    );
  }
}
