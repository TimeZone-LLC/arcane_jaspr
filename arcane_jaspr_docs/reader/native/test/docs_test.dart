import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';

import 'reader_flow.dart';

void main() {
  for (final size in [const Size(390, 844), const Size(1200, 800)]) {
    testWidgets('search and open Button at ${size.width}px', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      await readButtonPage(tester);
    });
  }
}
