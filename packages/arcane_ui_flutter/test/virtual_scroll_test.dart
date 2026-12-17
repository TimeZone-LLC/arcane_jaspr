import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'a tighter parent bounds the last row and preserves visible edits',
    (tester) async {
      final services = a.PlatformServices();
      final events = <double>[];
      Future<void> show(int count, double available, double top) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.Center(
              child: a.SizedBox(
                height: available,
                child: a.ArcaneVirtualScroll<int>(
                  items: List.generate(count, (i) => i),
                  height: 320,
                  itemHeight: 80,
                  scrollTop: top,
                  onScroll: events.add,
                  overscan: 0,
                  itemBuilder: (_, item, _) => item == 0
                      ? const a.TextInput(label: 'Note')
                      : a.Text('Row $item'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(100, 160, double.infinity);
      final position = f.Scrollable.of(tester.element(find.text('Row 99')))
          .position;
      expect(position.pixels, 7840);
      expect(events, isEmpty);
      await show(100, 240, double.infinity);
      expect(position.pixels, 7760);
      expect(events, [7760]);
      await show(100, 240, 0);
      final input = find.byType(f.TextField);
      await tester.enterText(input, 'Draft');
      await tester.pumpAndSettle();
      final controller = tester.widget<f.TextField>(input).controller!;
      await show(10000, 240, 0);
      expect(tester.widget<f.TextField>(input).controller, same(controller));
      expect(controller.text, 'Draft');
      expect(position.maxScrollExtent, 799760);
      expect(position.pixels, 0);
      expect(events, [7760]);
    },
  );

  testWidgets(
    'virtual offsets follow edits, user input and shrinking results',
    (tester) async {
      final events = <double>[];
      final built = <int>{};
      final services = a.PlatformServices();
      Future<void> show(
        double top, {
        int count = 10000,
        double height = 100,
      }) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.Center(
              child: a.ArcaneVirtualScroll<int>(
                items: List.generate(count, (i) => i),
                itemHeight: 25,
                height: height,
                overscan: 2,
                scrollTop: top,
                onScroll: events.add,
                itemBuilder: (_, item, index) {
                  built.add(index);
                  return a.Text('Row $item');
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(2500);
      expect(find.text('Row 100'), findsOneWidget);
      expect(find.text('Row 0'), findsNothing);
      expect(built.length, lessThanOrEqualTo(10));
      final position = f.Scrollable.of(tester.element(find.text('Row 100')))
          .position;
      expect(position.pixels, 2500);
      expect(events, isEmpty);
      position.jumpTo(2501);
      await tester.pumpAndSettle();
      expect(events, [2501]);
      await show(2500);
      expect(position.pixels, 2501);
      await show(2501);
      expect(events, [2501]);
      await show(1500);
      expect(position.pixels, 1500);
      expect(find.text('Row 60'), findsOneWidget);
      expect(events, [2501]);
      await show(1500, count: 10);
      expect(position.pixels, 150);
      expect(events, [2501, 150]);
      await show(1500, count: 10, height: 150);
      expect(position.pixels, 100);
      expect(events, [2501, 150, 100]);
      await show(1500, count: 0);
      await show(1500);
      expect(position.pixels, 0);
      expect(events, [2501, 150, 100, 0]);
      expect(find.text('Row 0'), findsOneWidget);
      // Keep identical visible rows and change only the offscreen count.
      await show(1500, count: 1111);
      expect(position.maxScrollExtent, 1111 * 25 - 100);
      await show(1500);
      expect(position.maxScrollExtent, 10000 * 25 - 100);
      expect(position.pixels, 0);
      expect(events, [2501, 150, 100, 0]);
      await show(double.infinity);
      expect(position.pixels, position.maxScrollExtent);
      expect(find.text('Row 9999'), findsOneWidget);
      await show(-10);
      expect(position.pixels, 0);
      expect(events, [2501, 150, 100, 0]);
      await tester.drag(
        find.byType(f.CustomScrollView),
        const f.Offset(0, -60),
      );
      await tester.pumpAndSettle();
      expect(events.last, greaterThan(0));
      expect(events.last, position.pixels);
      await tester.pumpWidget(const f.SizedBox.shrink());
      expect(tester.takeException(), isNull);
    },
  );
}
