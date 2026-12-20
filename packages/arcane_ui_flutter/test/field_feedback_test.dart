import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/menu.dart' show NativeMenu;
import 'package:arcane_ui_flutter/src/field_feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('scrolling clears a choice hold before the finger lifts', (
    tester,
  ) async {
    final log = <bool>[];
    await tester.pumpWidget(
      ArcaneApp(
        child: a.Theme(
          data: a.ArcaneTheme.win95,
          child: a.ArcaneScrollArea(
            height: 240,
            child: a.Collection(
              children: [
                const a.SizedBox(height: 80),
                a.Checkbox(label: 'Show', value: false, onChanged: log.add),
                const a.SizedBox(height: 500),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final choice = find.text('Show');
    final feedback = find.ancestor(
      of: choice,
      matching: find.byType(FieldFeedback),
    );
    final paint = find
        .descendant(of: feedback, matching: find.byType(CustomPaint))
        .first;
    CustomPainter? edge() =>
        tester.widget<CustomPaint>(paint).foregroundPainter;
    expect(edge(), isNull);
    final finger = await tester.startGesture(tester.getCenter(choice));
    await tester.pump(const Duration(milliseconds: 750));
    expect(edge(), isNotNull);
    await finger.moveBy(const Offset(0, -2));
    await tester.pump();
    expect(edge(), isNotNull, reason: 'minor finger motion keeps the hold');
    await finger.moveBy(const Offset(0, -30));
    await finger.moveBy(const Offset(0, -15));
    await tester.pump();
    expect(Scrollable.of(tester.element(choice)).position.pixels, isPositive);
    expect(edge(), isNull);
    await finger.up();
    await tester.pumpAndSettle();
    expect(log, isEmpty);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    expect(log, [true]);
  });

  for (final style in a.ButtonStyleId.values) {
    testWidgets('${style.name} custom actions own holds and picker focus', (
      tester,
    ) async {
      final log = <String>[];
      final theme = a.ArcaneTheme(
        style.name,
        columns: a.ArcaneTheme.grid,
        colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
        controls: a.ControlConfig(buttonStyle: style),
      );
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: a.Column(
              children: [
                a.Button(
                  child: const a.Text('Custom'),
                  onPressed: () => log.add('Custom'),
                ),
                a.ArcaneToggleGroup(
                  items: const [
                    a.ToggleGroupItem(
                      value: 'Toggle',
                      child: a.Container(child: a.Text('Toggle')),
                    ),
                  ],
                  onChanged: (value) => log.add(value!),
                ),
                const a.Text('Prose'),
                a.ArcaneDatePicker.controlled(
                  label: 'Date',
                  displayText: 'Choose date',
                  value: DateTime(2026, 4, 24),
                  onToggle: () => log.add('Date'),
                  onClear: () => log.add('Clear'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Finder selection(String label) => find.ancestor(
        of: find.text(label),
        matching: find.byType(SelectionArea),
      );
      expect(selection('Prose'), findsOneWidget);
      for (final label in ['Custom', 'Toggle']) {
        expect(selection(label), findsNothing);
        final hold = await tester.startGesture(
          tester.getCenter(find.text(label)),
        );
        await tester.pump(const Duration(milliseconds: 900));
        expect(log, isNot(contains(label)));
        await hold.up();
        await tester.pumpAndSettle();
        expect(log.last, label);
      }
      final date = find.ancestor(
        of: find.text('Choose date'),
        matching: find.byType(InkWell),
      );
      final clear = find.descendant(
        of: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'Clear date',
        ),
        matching: find.byType(InkWell),
      );
      for (final target in [date, clear]) {
        final ink = tester.widget<InkWell>(target);
        expect(ink.enableFeedback, isFalse);
        expect(ink.splashFactory, NoSplash.splashFactory);
        expect(
          ink.overlayColor!.resolve({WidgetState.pressed}),
          Colors.transparent,
        );
        if (target == date) {
          Focus.of(tester.element(find.text('Choose date'))).requestFocus();
        } else {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        }
        await tester.pumpAndSettle();
        if (target == clear ||
            style == a.ButtonStyleId.ascii ||
            style == a.ButtonStyleId.neon) {
          expect(
            find.descendant(
              of: target,
              matching: find.byWidgetPredicate(
                (w) =>
                    w is DecoratedBox &&
                    w.position == DecorationPosition.foreground &&
                    w.decoration is BoxDecoration &&
                    (w.decoration as BoxDecoration).border != null,
              ),
            ),
            findsOneWidget,
          );
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
      }
      expect(log, ['Custom', 'Toggle', 'Date', 'Clear']);
    });
  }

  const theme = a.ArcaneTheme.win95;
  testWidgets('native controls keep callbacks without Material highlights', (
    tester,
  ) async {
    final log = <String>[];
    await tester.pumpWidget(
      ArcaneApp(
        child: a.Theme(
          data: theme,
          child: a.Column(
            children: [
              const a.TextInput(label: 'Name'),
              a.Checkbox(
                label: 'Show',
                value: true,
                onChanged: (v) => log.add('show $v'),
              ),
              a.ToggleSwitch(
                label: 'Hide',
                value: false,
                onChanged: (v) => log.add('hide $v'),
              ),
              a.Slider(label: 'Scale', value: .5, onChanged: (_) {}),
              a.ArcaneSelect.strings(
                label: 'Style',
                value: 'One',
                options: const ['One', 'Two'],
                onChanged: log.add,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final color in [
      tester.widget<Checkbox>(find.byType(Checkbox)).overlayColor,
      tester.widget<Switch>(find.byType(Switch)).overlayColor,
      tester.widget<Slider>(find.byType(Slider)).overlayColor,
    ]) {
      expect(color!.resolve({WidgetState.pressed}), Colors.transparent);
      expect(color.resolve({WidgetState.focused}), Colors.transparent);
    }
    final field = find.byType(TextField);
    await tester.enterText(field, 'Mira');
    expect(
      tester
          .widget<TextField>(field)
          .decoration!
          .focusedBorder!
          .borderSide
          .color,
      Color(theme.colors.focusRing),
    );
    for (final label in ['Show', 'Hide']) {
      final hold = await tester.startGesture(
        tester.getCenter(find.text(label)),
      );
      await tester.pump(const Duration(seconds: 1));
      await hold.up();
      await tester.pumpAndSettle();
    }
    final select = find.byType(NativeMenu);
    await tester.tap(select);
    await tester.pumpAndSettle();
    final option = find.text('Two').hitTestable().last;
    expect(
      Theme.of(tester.element(option)).splashFactory,
      NoSplash.splashFactory,
    );
    await tester.tap(option);
    await tester.pumpAndSettle();
    expect(log, ['show false', 'hide true', 'Two']);
    expect(find.text('Mira'), findsOneWidget);
  });

  testWidgets(
    'menu choices preserve keyboard navigation with themed feedback',
    (tester) async {
      bool selected = false;
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: a.ArcaneDropdownMenu(
              trigger: const a.Button(label: 'Options'),
              items: [
                a.MenuItemAction(
                  label: 'Save',
                  onSelect: () => selected = true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      final style = tester
          .widget<MenuItemButton>(find.byType(MenuItemButton))
          .style!;
      expect(style.splashFactory, NoSplash.splashFactory);
      expect(
        style.overlayColor!.resolve({WidgetState.focused}),
        Colors.transparent,
      );
      expect(style.backgroundBuilder, isNotNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(selected, isTrue);
    },
  );
}
