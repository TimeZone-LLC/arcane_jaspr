import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/browsing.dart' show NativeScrollArea;
import 'package:arcane_ui_flutter/src/scene.dart' show NativeScene;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _ArticlePaint extends CustomPainter {
  int paints = 0;

  @override
  void paint(Canvas canvas, Size size) {
    paints++;
  }

  @override
  bool shouldRepaint(_ArticlePaint oldDelegate) => false;
}

void main() {
  testWidgets('scrolling retains static content and suspends clipped scenes', (
    tester,
  ) async {
    final article = _ArticlePaint();
    final field = a.AsciiFieldController();
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: NativeScrollArea(
            const a.ArcaneScrollArea(
              height: 360,
              padding: a.EdgeInsets.all(16),
              child: a.SizedBox(),
            ),
            CustomPaint(
              painter: article,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  NativeScene(a.AsciiField(controller: field, height: 240), (
                    enabled: true,
                    intensity: 1,
                  )),
                  const SizedBox(height: 3000),
                ],
              ),
            ),
            a.ArcaneTheme.shadcn,
          ),
        ),
      ),
    );
    const step = Duration(milliseconds: 33);
    await tester.pump(step);
    final before = field.capture();
    final count = article.paints;
    expect(count, isPositive);
    final scroll = Scrollable.of(tester.element(find.byType(NativeScene)));
    for (var i = 1; i <= 12; i++) {
      scroll.position.jumpTo(i * 40);
      await tester.pump(step);
    }
    final clipped = field.capture();
    expect(clipped, isNot(before));
    await tester.pump(const Duration(milliseconds: 250));
    expect(field.capture(), clipped);
    scroll.position.jumpTo(0);
    await tester.pump(step);
    await tester.pump(step);
    await tester.pump(step);
    expect(field.capture(), isNot(clipped));
    expect(article.paints, count);
  });
}
