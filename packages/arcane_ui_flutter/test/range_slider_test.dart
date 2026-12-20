import 'dart:ui' show SemanticsAction, SemanticsValidationResult, Tristate;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final range in [false, true]) {
    testWidgets(
      '${range ? "Range" : "Primitive"} slider holds use field feedback without Material shadows',
      (tester) async {
        final changes = <double>[];
        await tester.pumpWidget(
          ArcaneApp(
            child: a.Theme(
              data: a.ArcaneTheme.ascii,
              child: a.Center(
                child: a.SizedBox(
                  width: 320,
                  child: range
                      ? a.ArcaneSlider.range(
                          id: 'cost',
                          label: 'Cost',
                          minValue: 25,
                          maxValue: 75,
                          onRangeChanged: (low, high) => changes.add(low),
                        )
                      : a.Slider(
                          label: 'Cost',
                          value: .5,
                          onChanged: changes.add,
                        ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final track = find.byType(range ? f.RangeSlider : f.Slider);
        final thumb = range ? find.bySemanticsIdentifier('cost-min') : track;
        final decoration = find
            .ancestor(of: track, matching: find.byType(f.CustomPaint))
            .first;
        f.CustomPainter? fieldPaint() =>
            tester.widget<f.CustomPaint>(decoration).painter;
        expect(fieldPaint(), isNull);
        final hold = await tester.startGesture(tester.getCenter(thumb));
        await tester.pump(const Duration(milliseconds: 800));
        expect(fieldPaint(), isNotNull);
        final theme = f.SliderTheme.of(tester.element(track));
        expect(theme.overlayColor, f.Colors.transparent);
        if (range) {
          final shape = theme.rangeThumbShape! as f.RoundRangeSliderThumbShape;
          expect(shape.elevation, 0);
          expect(shape.pressedElevation, 0);
        } else {
          final shape = theme.thumbShape! as f.RoundSliderThumbShape;
          expect(shape.elevation, 0);
          expect(shape.pressedElevation, 0);
        }
        await hold.moveBy(const f.Offset(36, 0));
        await tester.pump();
        expect(fieldPaint(), isNotNull, reason: 'dragging keeps the hold');
        await hold.up();
        await tester.pumpAndSettle();
        expect(changes.last, greaterThan(range ? 25 : .5));
        expect(fieldPaint(), isNull);
        final cancelled = await tester.startGesture(tester.getCenter(thumb));
        await tester.pump(const Duration(milliseconds: 200));
        expect(fieldPaint(), isNotNull);
        await cancelled.cancel();
        await tester.pumpAndSettle();
        expect(fieldPaint(), isNull);
      },
    );
  }

  testWidgets('the range exposes two named, adjustable controls', (
    tester,
  ) async {
    final events = <(double, double)>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.ArcaneSlider.range(
          id: 'hours',
          label: 'Review hours',
          minValue: 2,
          maxValue: 6,
          max: 10,
          step: 1,
          valueSuffix: ' h',
          onRangeChanged: (lo, hi) => events.add((lo, hi)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final names = tester.semantics
        .simulatedAccessibilityTraversal()
        .where((n) => n.getSemanticsData().hasAction(SemanticsAction.increase))
        .map((n) => n.label);
    expect(names, ['Review hours minimum', 'Review hours maximum']);
    expect(find.bySemanticsIdentifier('hours'), findsOneWidget);
    final minimum = tester
        .getSemantics(find.bySemanticsIdentifier('hours-min'))
        .getSemanticsData();
    final maximum = tester
        .getSemantics(find.bySemanticsIdentifier('hours-max'))
        .getSemanticsData();
    expect(minimum.value, '2 h');
    expect(minimum.increasedValue, '3 h');
    expect(maximum.decreasedValue, '5 h');
    tester.semantics.increase(find.semantics.byLabel('Review hours minimum'));
    tester.semantics.decrease(find.semantics.byLabel('Review hours maximum'));
    await tester.pumpAndSettle();
    expect(events, [(3.0, 6.0), (2.0, 5.0)]);
    expect(find.text('2 h – 6 h'), findsOneWidget);
  });

  for (final rtl in [false, true]) {
    testWidgets(
      'range keyboard and semantics stay in sync in all themes, rtl=$rtl',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const f.Size(320, 660);
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final services = a.PlatformServices();
        var low = 2.0, high = 6.0;
        Future<void> press(LogicalKeyboardKey key) async {
          await tester.sendKeyEvent(key);
          await tester.pumpAndSettle();
        }

        final right = rtl
            ? LogicalKeyboardKey.arrowLeft
            : LogicalKeyboardKey.arrowRight;
        final left = rtl
            ? LogicalKeyboardKey.arrowRight
            : LogicalKeyboardKey.arrowLeft;
        for (final theme in a.ArcaneTheme.presets) {
          low = 2;
          high = 6;
          await tester.pumpWidget(
            f.StatefulBuilder(
              builder: (_, setState) => ArcaneApp(
                services: services,
                child: a.Theme(
                  data: theme,
                  child: a.ArcaneDirection(
                    value: rtl
                        ? a.ArcaneDirectionValue.rtl
                        : a.ArcaneDirectionValue.ltr,
                    children: [
                      a.ArcaneSlider.range(
                        id: 'hours',
                        label: 'Review hours',
                        minValue: low,
                        maxValue: high,
                        max: 10,
                        step: 1,
                        valueSuffix: ' h',
                        onRangeChanged: (a, b) => setState(() {
                          low = a;
                          high = b;
                        }),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final minimum = find.bySemanticsIdentifier('hours-min');
          final maximum = find.bySemanticsIdentifier('hours-max');
          expect(
            tester.getCenter(minimum).dx > tester.getCenter(maximum).dx,
            rtl,
          );
          await press(LogicalKeyboardKey.tab);
          expect(
            tester
                .getSemantics(minimum)
                .getSemanticsData()
                .flagsCollection
                .isFocused,
            Tristate.isTrue,
          );
          await press(right);
          expect((low, high), (3, 6));
          await press(LogicalKeyboardKey.end);
          expect((low, high), (6, 6));
          expect(
            tester
                .getSemantics(minimum)
                .getSemanticsData()
                .hasAction(SemanticsAction.increase),
            isFalse,
          );
          await press(LogicalKeyboardKey.tab);
          expect(
            tester
                .getSemantics(maximum)
                .getSemanticsData()
                .flagsCollection
                .isFocused,
            Tristate.isTrue,
          );
          await press(LogicalKeyboardKey.home);
          expect((low, high), (6, 6));
          await press(right);
          expect((low, high), (6, 7));
          await press(LogicalKeyboardKey.pageUp);
          expect((low, high), (6, 10));
          await press(left);
          expect((low, high), (6, 9));
          await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
          await press(LogicalKeyboardKey.tab);
          await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
          await press(LogicalKeyboardKey.arrowDown);
          expect((low, high), (5, 9));
          await tester.pumpWidget(const f.SizedBox());
          await tester.pumpAndSettle();
        }
      },
    );
  }

  testWidgets('field label, error, fractional steps and disabled state', (
    tester,
  ) async {
    final services = a.PlatformServices();
    final events = <(double, double)>[];
    Future<void> render(bool disabled) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.ArcaneFormField(
            controlId: 'balance',
            disabled: disabled,
            children: [
              const a.ArcaneFieldLabel('Balance'),
              a.ArcaneSlider.range(
                min: -1,
                max: 1,
                minValue: -.5,
                maxValue: .25,
                step: .25,
                valueDecimals: 2,
                onRangeChanged: (lo, hi) => events.add((lo, hi)),
              ),
              const a.ArcaneFieldDescription('Per week'),
              const a.ArcaneFieldError('Review balance'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await render(false);
    await tester.tap(find.text('Balance'));
    await tester.pumpAndSettle();
    final low = find.bySemanticsIdentifier('balance-min');
    final data = tester.getSemantics(low).getSemanticsData();
    expect(data.label, 'Balance minimum');
    expect(data.hint, contains('Review balance'));
    expect(data.validationResult, SemanticsValidationResult.invalid);
    expect(data.increasedValue, '-0.25');
    expect(data.flagsCollection.isFocused, Tristate.isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(events, [(-.25, .25)]);
    await render(true);
    expect(
      tester.widget<f.RangeSlider>(find.byType(f.RangeSlider)).onChanged,
      isNull,
    );
    for (final end in ['min', 'max']) {
      final disabled = tester
          .getSemantics(find.bySemanticsIdentifier('balance-$end'))
          .getSemanticsData();
      expect(disabled.flagsCollection.isEnabled, Tristate.isFalse);
      expect(disabled.flagsCollection.isFocused, Tristate.none);
      expect(disabled.hasAction(SemanticsAction.increase), isFalse);
      expect(disabled.hasAction(SemanticsAction.decrease), isFalse);
      expect(disabled.hasAction(SemanticsAction.focus), isFalse);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    expect(events, hasLength(1));
  });

  testWidgets(
    'a field can switch slider modes and release focus to the next button',
    (tester) async {
      final services = a.PlatformServices();
      final changes = <String>[];
      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }

      for (final range in [true, false, true]) {
        changes.clear();
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.Collection(
              children: [
                a.ArcaneFormField(
                  controlId: 'capacity',
                  children: [
                    const a.ArcaneFieldLabel('Capacity'),
                    a.ArcaneSlider.controlled(
                      isRange: range,
                      value: 50,
                      rangeMin: 20,
                      rangeMax: 60,
                      step: 1,
                      onChanged: (n) => changes.add('value $n'),
                      onRangeChanged: (a, b) => changes.add('range $a $b'),
                    ),
                  ],
                ),
                a.Button(label: 'Apply', onPressed: () => changes.add('apply')),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byType(f.RangeSlider),
          range ? findsOneWidget : findsNothing,
        );
        expect(find.byType(f.Slider), range ? findsNothing : findsOneWidget);
        await tester.tap(find.text('Capacity'));
        await tester.pumpAndSettle();
        await press(LogicalKeyboardKey.arrowUp);
        await press(LogicalKeyboardKey.tab);
        if (range) {
          await press(LogicalKeyboardKey.arrowDown);
          await press(LogicalKeyboardKey.tab);
        }
        await press(LogicalKeyboardKey.enter);
        expect(
          changes,
          range
              ? ['range 21.0 60.0', 'range 20.0 59.0', 'apply']
              : ['value 51.0', 'apply'],
        );
      }
    },
  );

  testWidgets('dragging either thumb still works through its focus ring', (
    tester,
  ) async {
    final services = a.PlatformServices();
    var low = 2.0, high = 6.0;
    await tester.pumpWidget(
      f.StatefulBuilder(
        builder: (_, update) => ArcaneApp(
          services: services,
          child: a.Center(
            child: a.SizedBox(
              width: 320,
              child: a.ArcaneSlider.range(
                id: 'hours',
                label: 'Review hours',
                minValue: low,
                maxValue: high,
                max: 10,
                step: 1,
                onRangeChanged: (a, b) => update(() {
                  low = a;
                  high = b;
                }),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final minimum = find.bySemanticsIdentifier('hours-min');
    final maximum = find.bySemanticsIdentifier('hours-max');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.dragFrom(tester.getCenter(minimum), const f.Offset(55, 0));
    await tester.pumpAndSettle();
    expect((low, high), (4, 6));
    await tester.dragFrom(tester.getCenter(maximum), const f.Offset(55, 0));
    await tester.pumpAndSettle();
    expect((low, high), (4, 8));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect((low, high), (4, 7));
  });
}
