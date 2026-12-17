import 'dart:ui' show ImageByteFormat;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Win95 elevated shadows stay outside translucent cards', (
    tester,
  ) async {
    const key = Key('surface');
    for (final color in [0x00000000, 0x800000ff]) {
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ArcaneApp(
            child: a.ArcaneThemeProvider(
              theme: a.ArcaneTheme.win95,
              brightness: a.Brightness.light,
              child: a.Container(
                color: const a.Color(0xffffffff),
                child: a.Center(
                  child: a.SizedBox(
                    width: 100,
                    height: 80,
                    child: a.Card(
                      backgroundColor: a.Color(color),
                      border: false,
                      child: const a.SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(key),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        try {
          final pixels = (await image.toByteData(
            format: ImageByteFormat.rawRgba,
          ))!;
          int sample(int dx) => pixels.getUint32(
            ((image.height ~/ 2) * image.width + image.width ~/ 2 + dx) * 4,
          );
          expect(sample(0), color == 0 ? 0xffffffff : 0x7f7fffff);
          expect(sample(50), 0x333333ff);
          expect(sample(52), 0xffffffff);
        } finally {
          image.dispose();
        }
      });
    }
  });
}
