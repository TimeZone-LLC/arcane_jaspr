import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/widgets.dart' as f;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('spinning samples retain the settled semantics widget', (
    tester,
  ) async {
    final settled = <int>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.ArcaneSlotCounter(
          minValue: 10,
          maxValue: 90,
          label: 'Ping',
          suffix: 'ms',
          basePauseSeconds: 0,
          randomPauseSeconds: 0,
          spinDurationMs: 1000,
          spinIntervalMs: 50,
          onValueChange: settled.add,
        ),
      ),
    );
    await tester.pump();
    final semantics = find.byWidgetPredicate(
      (widget) =>
          widget is f.Semantics && widget.properties.label == 'Ping 10ms',
    );
    final initial = tester.widget<f.Semantics>(semantics);
    final samples = <String>{};
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      samples.add(
        tester.widget<f.Text>(find.textContaining(RegExp(r'^\d+$'))).data!,
      );
      expect(tester.widget<f.Semantics>(semantics), same(initial));
      expect(settled, isEmpty);
    }
    expect(samples.length, greaterThan(1));
    await tester.pump(const Duration(milliseconds: 500));
    expect(settled, hasLength(1));
    expect(find.bySemanticsLabel('Ping ${settled.single}ms'), findsOneWidget);
    await tester.pumpWidget(const f.SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    expect(settled, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  for (final rtl in [false, true]) {
    testWidgets(
      'measurements wrap and preserve their labels at 200%, rtl=$rtl',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const f.Size(320, 1100);
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final services = a.PlatformServices();
        for (final theme in a.ArcaneTheme.presets) {
          await tester.pumpWidget(
            ArcaneApp(
              services: services,
              child: a.Theme(
                data: theme,
                child: a.ArcaneDirection(
                  value: rtl
                      ? a.ArcaneDirectionValue.rtl
                      : a.ArcaneDirectionValue.ltr,
                  children: const [
                    a.ArcaneSpecRow(
                      label: 'Storage allowance',
                      value: '16 gigabytes',
                      highlight: true,
                      fontSize: 16,
                      valueColor: a.Color(0xff115577),
                    ),
                    a.ArcaneSlotCounterRow(
                      counters: [
                        a.ArcaneSlotCounter(
                          label: 'Requests',
                          fixedValue: 1521,
                        ),
                        a.ArcaneSlotCounter(label: 'Reviews', fixedValue: 3287),
                      ],
                      gap: 24,
                    ),
                    a.ArcaneSlotCounterCard(
                      counter: a.ArcaneSlotCounter(
                        label: 'Time',
                        fixedValue: 7,
                        suffix: 'm',
                      ),
                      showBorder: true,
                      showBackground: true,
                    ),
                    a.ArcaneSlotCounterRow(counters: []),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: theme.name);
          expect(
            tester.getTopLeft(find.text('16 gigabytes')).dy,
            greaterThan(
              tester.getBottomLeft(find.text('Storage allowance')).dy,
            ),
          );
          final value = tester.widget<f.Text>(find.text('16 gigabytes'));
          expect(value.style!.color, const f.Color(0xff115577));
          expect(value.style!.fontSize, 16);
          for (final name in ['Requests 1521', 'Reviews 3287', 'Time 7m']) {
            expect(find.bySemanticsLabel(name), findsOneWidget);
          }
          expect(
            tester.getTopLeft(find.text('3287')).dy,
            greaterThanOrEqualTo(
              tester.getBottomLeft(find.text('Requests')).dy + 23,
            ),
          );
        }
      },
    );
  }
  testWidgets('a single wide run can scroll to its last reading', (
    tester,
  ) async {
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: const a.Center(
          child: a.SizedBox(
            width: 180,
            child: a.ArcaneSlotCounterRow(
              wrap: false,
              counters: [
                a.ArcaneSlotCounter(label: 'First', fixedValue: 1234),
                a.ArcaneSlotCounter(label: 'Last', fixedValue: 5678),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final viewport = find.byType(f.SingleChildScrollView).last;
    final bounds = tester.getRect(viewport);
    expect(tester.getTopLeft(find.text('1234')).dx, closeTo(bounds.left, 1));
    expect(tester.getTopRight(find.text('5678')).dx, greaterThan(bounds.right));
    await tester.drag(viewport, const f.Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(
      tester.getTopRight(find.text('5678')).dx,
      lessThanOrEqualTo(bounds.right + 1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'counter follows host and theme motion preferences and stops on disposal',
    (tester) async {
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final services = a.PlatformServices();
      final changes = <int>[];
      Future<void> show({bool reduced = false, int? fixed}) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.Theme(
              data: a.ArcaneTheme.shadcn.preferences(reduceMotion: reduced),
              child: a.ArcaneSlotCounter(
                minValue: 5,
                maxValue: 9,
                fixedValue: fixed,
                minDigits: 2,
                label: 'Ping',
                suffix: 'ms',
                basePauseSeconds: 0,
                randomPauseSeconds: 0,
                spinDurationMs: 100,
                spinIntervalMs: 50,
                onValueChange: changes.add,
              ),
            ),
          ),
        );
        await tester.pump();
      }

      await show(reduced: true);
      expect(find.bySemanticsLabel('Ping 05ms'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(changes, isEmpty);
      await show();
      await tester.pump(const Duration(milliseconds: 50));
      expect(changes, isEmpty);
      await tester.pump(const Duration(milliseconds: 50));
      expect(changes, hasLength(1));
      expect(
        find.bySemanticsLabel('Ping 0${changes.single}ms'),
        findsOneWidget,
      );
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(changes, hasLength(1));
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      await show(fixed: 42);
      expect(find.bySemanticsLabel('Ping 42ms'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(changes, hasLength(1));
      await show();
      await tester.pumpWidget(const f.SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
      expect(changes, hasLength(1));
    },
  );
}
