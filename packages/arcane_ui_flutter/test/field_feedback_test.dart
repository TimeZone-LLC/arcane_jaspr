import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
    final select = find.byType(DropdownButton<String>);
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
