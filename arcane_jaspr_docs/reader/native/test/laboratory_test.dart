import 'dart:ui' show Size;

import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/demos.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Full pages have their own compact layout suite. The original labs also
  // expose examples without separate documentation routes.
  final pages = book.pages.map((p) => p.component).toSet();
  final standalone = componentNames.where((id) => !pages.contains(id));
  for (final style in {for (final s in originalStyles) s.id: s}.values) {
    for (final id in standalone) {
      testWidgets('${style.id} compact laboratory $id', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 720);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          ArcaneApp(
            child: a.ArcaneThemeProvider(
              theme: style.theme,
              child: a.ArcaneScrollArea(
                height: 720,
                padding: const a.EdgeInsets.all(36),
                child: componentDemo(id)!,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 150));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
