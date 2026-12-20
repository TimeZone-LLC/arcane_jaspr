import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> mount(
  WidgetTester tester,
  a.Widget child, {
  a.ButtonStyleId style = a.ButtonStyleId.shadcn,
  bool bottom = false,
}) async {
  await tester.pumpWidget(
    ArcaneApp(
      services: a.PlatformServices(),
      child: a.Theme(
        data: a.ArcaneTheme(
          style.name,
          columns: a.ArcaneTheme.grid,
          colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
          controls: a.ControlConfig(buttonStyle: style),
        ),
        child: a.Align(
          alignment: bottom ? a.Alignment.bottomCenter : a.Alignment.topCenter,
          child: a.SizedBox(width: 280, child: child),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> key(WidgetTester tester, LogicalKeyboardKey value) async {
  await tester.sendKeyEvent(value);
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

a.ArcaneCombobox<int> colors(List<int?> selected) => a.ArcaneCombobox<int>(
  placeholder: 'Color',
  options: const [
    a.ComboboxOption(value: 1, label: 'Red'),
    a.ComboboxOption(value: 2, label: 'Blue', disabled: true),
    a.ComboboxOption(value: 3, label: 'Green'),
    a.ComboboxOption(value: 4, label: 'Black'),
  ],
  onChanged: selected.add,
);

void main() {
  testWidgets('anchored combobox filters choices and rejects disabled rows', (
    tester,
  ) async {
    final selected = <int?>[];
    await mount(tester, colors(selected));
    await tap(tester, 'Color');
    final field = find.byType(EditableText);
    expect(tester.widget<EditableText>(field).focusNode.hasFocus, isTrue);
    await tester.enterText(field, 'absent');
    await tester.pumpAndSettle();
    expect(find.text('No results found'), findsOneWidget);
    await key(tester, LogicalKeyboardKey.enter);
    expect(selected, isEmpty);
    await tester.enterText(field, 'bl');
    await tester.pumpAndSettle();
    expect(find.text('Red'), findsNothing);
    expect(find.text('Black'), findsOneWidget);
    await tap(tester, 'Blue');
    expect(selected, isEmpty);
    expect(field, findsOneWidget);
    await tester.tap(field);
    await key(tester, LogicalKeyboardKey.enter);
    expect(selected, [4]);
    expect(field, findsNothing);
  });

  testWidgets('anchored combobox ignores stale search results', (tester) async {
    final selected = <int?>[];
    final searches = <String>[];
    late void Function(String) publish;
    await mount(
      tester,
      a.ArcaneFormProvider(
        builder: (form) {
          publish = (query) => form.setValue('query', query);
          final term = form.values['query'] as String? ?? '';
          return a.ArcaneCombobox<int>(
            placeholder: 'Color',
            externalFilter: true,
            resultsQuery: term,
            onSearch: searches.add,
            onChanged: selected.add,
            options: [
              if (term == 'blu')
                const a.ComboboxOption(value: 1, label: 'Blue')
              else
                const a.ComboboxOption(value: 2, label: 'Black'),
            ],
          );
        },
      ),
    );
    await tap(tester, 'Color');
    final editor = find.byType(EditableText);
    await tester.enterText(editor, 'b');
    await tester.pumpAndSettle();
    await tester.enterText(editor, 'blu');
    publish('b');
    await tester.pumpAndSettle();
    expect(find.text('Loading...'), findsOneWidget);
    expect(find.text('Black'), findsNothing);
    await key(tester, LogicalKeyboardKey.enter);
    expect(selected, isEmpty);
    publish('blu');
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(editor).controller.text, 'blu');
    expect(tester.widget<EditableText>(editor).focusNode.hasFocus, isTrue);
    await key(tester, LogicalKeyboardKey.enter);
    expect(selected, [1]);
    expect(searches, ['b', 'blu', '']);
  });

  testWidgets('anchored combobox skips disabled choices and restores focus', (
    tester,
  ) async {
    final selected = <int?>[];
    await mount(tester, colors(selected), style: a.ButtonStyleId.ascii);
    void checkTrigger(String leading) {
      final trigger = find.widgetWithText(InkWell, 'Color');
      for (final glyph in [leading, '↕', ']']) {
        expect(
          find.descendant(of: trigger, matching: find.text(glyph)),
          findsOneWidget,
        );
      }
    }

    checkTrigger('[');
    await key(tester, LogicalKeyboardKey.tab);
    final trigger = FocusManager.instance.primaryFocus;
    await key(tester, LogicalKeyboardKey.enter);
    expect(find.byType(EditableText), findsOneWidget);
    checkTrigger('⌄');
    await key(tester, LogicalKeyboardKey.escape);
    checkTrigger('[');
    expect(find.byType(EditableText), findsNothing);
    expect(FocusManager.instance.primaryFocus, same(trigger));
    expect(selected, isEmpty);

    for (final (steps, expected) in [
      ([LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.arrowDown], 3),
      ([LogicalKeyboardKey.arrowUp], 4),
      ([LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.end], 4),
      ([LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.home], 1),
    ]) {
      await key(tester, LogicalKeyboardKey.enter);
      for (final step in steps) {
        await key(tester, step);
      }
      await key(tester, LogicalKeyboardKey.enter);
      expect(selected, [expected], reason: steps.toString());
      expect(find.byType(EditableText), findsNothing);
      expect(FocusManager.instance.primaryFocus, same(trigger));
      selected.clear();
    }
  });

  testWidgets('anchored date opens on the selected day for keyboard users', (
    tester,
  ) async {
    final selected = <DateTime?>[];
    final date = DateTime(2026, 4, 24);
    await mount(
      tester,
      a.ArcaneDatePicker(value: date, onChanged: selected.add),
    );
    await key(tester, LogicalKeyboardKey.tab);
    final trigger = FocusManager.instance.primaryFocus;
    await key(tester, LogicalKeyboardKey.enter);
    expect(find.text('April 2026'), findsOneWidget);
    expect(
      Focus.of(tester.element(find.text('24'))).hasFocus,
      isTrue,
      reason: FocusManager.instance.primaryFocus.toString(),
    );
    await key(tester, LogicalKeyboardKey.enter);
    expect(selected, [date]);
    expect(find.text('April 2026'), findsNothing);
    expect(FocusManager.instance.primaryFocus, same(trigger));
  });

  testWidgets('anchored date without a close action allows route pop', (
    tester,
  ) async {
    await mount(
      tester,
      a.ArcaneDatePicker.controlled(
        isOpen: true,
        value: DateTime(2026, 4, 24),
        displayText: 'April',
      ),
    );
    expect(find.text('April 2026'), findsOneWidget);
    final route = ModalRoute.of(tester.element(find.text('April')))!;
    expect(route.popDisposition, isNot(RoutePopDisposition.doNotPop));
  });

  testWidgets('anchored date range stays open until both dates are chosen', (
    tester,
  ) async {
    final selected = <a.DateRange?>[];
    DateTime april(int day) => DateTime(2026, 4, day);
    await mount(
      tester,
      a.ArcaneDatePicker.range(
        rangeValue: a.DateRange(start: april(20), end: april(21)),
        formatDate: (date) => 'Apr ${date.day}',
        disabledDates: (date) => date.day == 10,
        onRangeChanged: selected.add,
      ),
    );
    await key(tester, LogicalKeyboardKey.tab);
    final trigger = FocusManager.instance.primaryFocus;
    await key(tester, LogicalKeyboardKey.enter);
    final month = find.text('April 2026');
    expect(month, findsOneWidget);
    await key(tester, LogicalKeyboardKey.escape);
    expect(month, findsNothing);
    expect(FocusManager.instance.primaryFocus, same(trigger));
    await key(tester, LogicalKeyboardKey.enter);
    await tap(tester, '10');
    await tap(tester, '17');
    expect(month, findsOneWidget);
    expect(selected, isEmpty);
    await tap(tester, '12');
    expect(selected.single!.start, april(12));
    expect(selected.single!.end, april(17));
    expect(month, findsNothing);
    expect(FocusManager.instance.primaryFocus, same(trigger));
  });

  for (final style in a.ButtonStyleId.values) {
    testWidgets('${style.name} anchored pickers fit and dismiss outside', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 680));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final selected = <int?>[];
      final dates = <DateTime?>[];
      for (final bottom in [false, true]) {
        await mount(
          tester,
          bottom
              ? a.ArcaneDatePicker(
                  value: DateTime(2026, 4, 24),
                  onChanged: dates.add,
                )
              : colors(selected),
          style: style,
          bottom: bottom,
        );
        final label = bottom ? 'Apr 24, 2026' : 'Color';
        final trigger = tester.getRect(find.text(label));
        await tap(tester, label);
        final content = bottom
            ? find.text('April 2026')
            : find.byType(EditableText);
        final box = tester.getRect(content);
        expect(box.left, greaterThanOrEqualTo(0));
        expect(box.right, lessThanOrEqualTo(320));
        if (bottom) {
          expect(box.top, greaterThanOrEqualTo(0));
          final lastDay = tester.getRect(find.byType(TextButton).last);
          expect(trigger.top - lastDay.bottom, inInclusiveRange(0, 72));
        } else {
          expect(box.top - trigger.bottom, inInclusiveRange(0, 72));
        }
        await tester.tapAt(const Offset(2, 2));
        await tester.pumpAndSettle();
        expect(content, findsNothing);
        if (bottom) {
          expect(dates, isEmpty);
          await tap(tester, label);
          await tap(tester, '12');
          expect(dates, [DateTime(2026, 4, 12)]);
          expect(content, findsNothing);
        }
        expect(tester.takeException(), isNull);
      }
      expect(selected, isEmpty);
    });
  }
}
