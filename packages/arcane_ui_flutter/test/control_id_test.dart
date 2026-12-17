import 'dart:ui' show SemanticsAction, SemanticsValidationResult, Tristate;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'switch and select expose validation without reading web IDs as hints',
    (tester) async {
      final services = a.PlatformServices();
      final changes = <bool>[];
      Future<void> render(bool invalid) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.Collection(
              children: [
                a.ArcaneFormField(
                  controlId: 'outer',
                  children: [
                    const a.ArcaneFieldLabel('Updates'),
                    a.ArcaneToggleSwitch.success(
                      id: 'logical',
                      controlId: 'updates',
                      describedBy: 'external-id',
                      invalid: invalid,
                      value: false,
                      onChanged: changes.add,
                    ),
                    const a.ArcaneFieldDescription('Public updates'),
                  ],
                ),
                a.ArcaneSelect(
                  id: 'team',
                  label: 'Team',
                  options: const [],
                  invalid: invalid,
                  describedBy: 'external-id',
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      for (final invalid in [true, false]) {
        await render(invalid);
        for (final id in ['updates', 'team']) {
          final data = tester
              .getSemantics(find.bySemanticsIdentifier(id))
              .getSemanticsData();
          expect(
            data.validationResult,
            invalid
                ? SemanticsValidationResult.invalid
                : SemanticsValidationResult.none,
          );
          expect(data.hint, isNot(contains('external-id')));
          if (id == 'updates') expect(data.hint, contains('Public updates'));
        }
        expect(find.bySemanticsIdentifier('logical'), findsNothing);
        expect(find.bySemanticsIdentifier('outer'), findsNothing);
      }
      await tester.tap(find.byType(f.Switch));
      await tester.pumpAndSettle();
      expect(changes, [true]);
    },
  );

  testWidgets(
    'topic buttons expose the active mode and reject inactive handlers',
    (tester) async {
      final services = a.PlatformServices();
      final events = <String>[];
      Future<void> render(
        a.ToggleGroupType mode, {
        bool readOnly = false,
      }) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.ArcaneToggleGroup.controlled(
              id: 'topics',
              ariaLabel: 'Topics',
              type: mode,
              value: 'Design',
              values: const {'Shipping'},
              items: [
                a.ToggleGroupItem.text('Design'),
                a.ToggleGroupItem.text('Shipping'),
                a.ToggleGroupItem.text('Archived', disabled: true),
              ],
              onChanged: readOnly && mode == a.ToggleGroupType.single
                  ? null
                  : (v) => events.add('single $v'),
              onMultiChanged: readOnly && mode == a.ToggleGroupType.multiple
                  ? null
                  : (v) => events.add('many ${v.join(",")}'),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      Tristate toggled(String text) {
        final data = tester.getSemantics(find.text(text)).getSemanticsData();
        expect(data.label, text);
        expect(data.flagsCollection.isButton, isTrue);
        expect(data.hasAction(SemanticsAction.tap), isTrue);
        return data.flagsCollection.isToggled;
      }

      void expectDisabled(String text) {
        final data = tester.getSemantics(find.text(text)).getSemanticsData();
        expect(data.label, text);
        expect(data.flagsCollection.isEnabled, Tristate.isFalse);
        expect(data.hasAction(SemanticsAction.tap), isFalse);
        expect(
          tester
              .widget<f.FilledButton>(find.widgetWithText(f.FilledButton, text))
              .onPressed,
          isNull,
        );
      }

      await render(a.ToggleGroupType.single);
      expect(toggled('Design'), Tristate.isTrue);
      expect(toggled('Shipping'), Tristate.isFalse);
      await tester.tap(find.text('Design'));
      await tester.pumpAndSettle();
      expect(toggled('Design'), Tristate.isTrue);
      await render(a.ToggleGroupType.multiple);
      expect(toggled('Design'), Tristate.isFalse);
      expect(toggled('Shipping'), Tristate.isTrue);
      expectDisabled('Archived');
      await tester.tap(find.text('Design'));
      await tester.pumpAndSettle();
      expect(events, ['single null', 'many Shipping,Design']);
      for (final mode in a.ToggleGroupType.values) {
        await render(mode, readOnly: true);
        expectDisabled('Design');
        expectDisabled('Shipping');
        expect(find.bySemanticsIdentifier('topics'), findsOneWidget);
      }
    },
  );

  testWidgets('only the primary control inherits the supplied field ID', (
    tester,
  ) async {
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Collection(
          children: [
            a.ArcaneFormField(
              controlId: 'pin',
              children: [
                const a.ArcaneFieldLabel(
                  'Pin schedule',
                  trailing: [
                    a.Button(label: 'Help'),
                    a.Button(id: 'undo', label: 'Undo'),
                  ],
                ),
                a.ArcaneToggleButton(
                  label: 'Pin',
                  value: true,
                  onChanged: (_) {},
                ),
                const a.ArcaneFieldDescription('Keep the schedule open'),
              ],
            ),
            const a.ArcaneFormField(
              controlId: 'description',
              children: [a.ArcaneFieldLabel('Notes'), a.TextArea(rows: 2)],
            ),
            const a.ArcaneFormField(
              controlId: 'default',
              children: [
                a.ArcaneFieldLabel('Name'),
                a.TextInput(id: 'name'),
              ],
            ),
            const a.ArcaneFormField(
              children: [
                a.ArcaneFieldLabel('Status'),
                a.ArcaneCheckbox(checked: true),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final id in ['pin', 'undo', 'description', 'name']) {
      expect(find.bySemanticsIdentifier(id), findsOneWidget, reason: id);
    }
    for (final id in ['default', 'native-field']) {
      expect(find.bySemanticsIdentifier(id), findsNothing, reason: id);
    }
    final pin = tester
        .getSemantics(find.bySemanticsIdentifier('pin'))
        .getSemanticsData();
    expect(pin.hint, contains('Keep the schedule open'));
    final undo = tester
        .getSemantics(find.bySemanticsIdentifier('undo'))
        .getSemanticsData();
    expect(undo.hint, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('parent controls the sidebar and slider mode across builds', (
    tester,
  ) async {
    final services = a.PlatformServices();
    final events = <Object>[];
    Future<void> render(bool range) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.Collection(
            children: [
              a.ArcaneSidebar.controlled(
                isCollapsed: range,
                children: const [],
                onToggleCollapse: () => events.add('request'),
                onCollapseChanged: events.add,
              ),
              a.ArcaneSlider.controlled(
                min: 3,
                max: 11,
                isRange: range,
                rangeMin: 4,
                onChanged: events.add,
                onRangeChanged: (low, high) => events.add((low, high)),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await render(false);
    await tester.tap(find.text('Collapse sidebar'));
    await tester.pumpAndSettle();
    expect(find.text('Collapse sidebar'), findsOneWidget);
    final single = tester.widget<f.Slider>(find.byType(f.Slider));
    expect(single.value, 3);
    single.onChanged!(5);
    await render(true);
    expect(find.byTooltip('Expand sidebar'), findsOneWidget);
    expect(find.byType(f.Slider), findsNothing);
    final range = tester.widget<f.RangeSlider>(find.byType(f.RangeSlider));
    expect(range.values, const f.RangeValues(4, 11));
    range.onChanged!(const f.RangeValues(5, 9));
    await render(false);
    expect(find.byType(f.RangeSlider), findsNothing);
    expect(events, ['request', 5, (5, 9)]);
  });
  testWidgets('field IDs carry names, validation and label focus to sliders', (
    tester,
  ) async {
    final services = a.PlatformServices();
    final values = <double>[];
    Future<void> render(bool disabled) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.ArcaneFormField(
            disabled: disabled,
            controlId: 'fallback',
            children: [
              const a.ArcaneFieldLabel('Capacity'),
              a.ArcaneSlider.primary(
                id: 'hours',
                value: 5,
                min: 0,
                max: 10,
                onChanged: values.add,
              ),
              const a.ArcaneFieldDescription('Per week'),
              const a.ArcaneFieldError('Review hours'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await render(false);
    final hours = find.bySemanticsIdentifier('hours');
    expect(hours, findsOneWidget);
    final data = tester.getSemantics(hours).getSemanticsData();
    expect(data.label, contains('Capacity'));
    expect(data.hint, contains('Per week'));
    expect(data.validationResult, SemanticsValidationResult.invalid);
    await tester.tap(find.text('Capacity'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<f.Slider>(find.byType(f.Slider)).focusNode!.hasFocus,
      isTrue,
    );
    await render(true);
    expect(tester.widget<f.Slider>(find.byType(f.Slider)).onChanged, isNull);
    expect(values, isEmpty);
  });

  testWidgets('group IDs occur once and stay distinct from their controls', (
    tester,
  ) async {
    final services = a.PlatformServices();
    await tester.pumpWidget(
      ArcaneApp(
        services: services,
        child: a.Collection(
          children: [
            a.ArcaneFormField(
              children: [
                const a.ArcaneFieldLabel('Delivery mode'),
                a.ArcaneRadioGroup<int>(
                  id: 'mode',
                  options: const [a.RadioOption(value: 1, label: 'Daily')],
                  onChanged: (_) {},
                ),
              ],
            ),
            a.ArcaneToggleGroup.multiple(
              id: 'tags',
              items: [a.ToggleGroupItem.text('A'), a.ToggleGroupItem.text('B')],
              onMultiChanged: (_) {},
            ),
            a.ArcaneCycleButton<int>(
              id: 'step',
              value: 1,
              options: const [
                a.CycleOption(value: 1, label: 'One'),
                a.CycleOption(value: 2, label: 'Two'),
              ],
              onChanged: (_) {},
            ),
            a.ArcaneToggleButton(
              id: 'pin',
              label: 'Pin',
              value: true,
              onChanged: (_) {},
            ),
            a.ArcaneSlider.range(
              id: 'limits',
              minValue: 4,
              maxValue: 9,
              onRangeChanged: (_, _) {},
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final id in ['mode', 'tags', 'step', 'pin', 'limits']) {
      expect(find.bySemanticsIdentifier(id), findsOneWidget, reason: id);
    }
    expect(
      tester
          .getSemantics(find.bySemanticsIdentifier('mode'))
          .getSemanticsData()
          .label,
      'Delivery mode',
    );
    await tester.pumpWidget(
      ArcaneApp(
        services: services,
        child: a.ArcaneCalendar(id: 'calendar', month: DateTime(2026, 2)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsIdentifier('calendar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
