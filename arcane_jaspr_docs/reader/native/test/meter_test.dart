import 'package:arcane_docs/demos.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' show Offset, Size, Slider;
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final style in {for (final s in originalStyles) s.id: s}.values) {
    testWidgets(
      '${style.id} meters respond at compact width and stop when paused',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 720);
        addTearDown(tester.view.reset);
        Future<void> show(bool paused) => tester.pumpWidget(
          ArcaneApp(
            child: a.ArcaneThemeProvider(
              theme: style.theme,
              reduceMotion: paused,
              child: a.ArcaneScrollArea(
                height: 720,
                padding: const a.EdgeInsets.all(24),
                child: a.Collection(
                  children: [
                    for (final id in ['slider', 'progress', 'spinner'])
                      componentDemo(id)!,
                  ],
                ),
              ),
            ),
          ),
        );
        await show(false);
        await tester.pump(const Duration(milliseconds: 160));
        final control = find.byType(Slider);
        expect(tester.widget<Slider>(control).value, 42);
        final rect = tester.getRect(control);
        await tester.tapAt(rect.center + Offset(rect.width * .25, 0));
        await tester.pump(const Duration(milliseconds: 150));
        expect(tester.widget<Slider>(control).value, closeTo(75, 1));
        await show(true);
        await tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 3),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
