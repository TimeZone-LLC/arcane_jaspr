import 'package:arcane_docs_native/main.dart' as host;
import 'package:arcane_ui/arcane_ui.dart' show ArcaneTheme;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final width in [320.0, 900.0]) {
    testWidgets('reader theme controls the native palette at ${width}px', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 700);
      addTearDown(tester.view.reset);
      host.main();
      await tester.pumpAndSettle();

      final picker = find.descendant(
        of: find.byWidgetPredicate(
          (w) =>
              w is InputDecorator && w.decoration.labelText == 'Reader theme',
        ),
        matching: find.byType(DropdownButton<String>),
      );
      if (width == 320) {
        expect(picker, findsNothing);
        await tester.tap(find.bySemanticsLabel('Browse docs'));
        await tester.pumpAndSettle();
      }
      expect(picker, findsOneWidget);
      final menu = tester.widget<DropdownButton<String>>(picker);
      final options = {
        for (final item in menu.items!) (item.child as Text).data!: item.value,
      };
      expect(
        options.keys,
        unorderedEquals([
          'Arcane Docs',
          for (final theme in ArcaneTheme.presets) theme.name,
        ]),
      );
      expect(menu.value, options['Arcane Docs']);

      ColorScheme palette() => Theme.of(tester.element(picker)).colorScheme;
      final original = palette();
      Future<void> choose(String name) async {
        await tester.tap(picker);
        await tester.pumpAndSettle();
        final item = find.text(name).last;
        await tester.ensureVisible(item);
        await tester.pumpAndSettle();
        await tester.tap(item);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: name);
        expect(
          tester.widget<DropdownButton<String>>(picker).value,
          options[name],
        );
      }

      for (final theme in ArcaneTheme.presets) {
        await choose(theme.name);
        expect(
          palette().primary,
          Color(theme.colors.accent),
          reason: theme.name,
        );
        expect(
          palette().surface,
          Color(theme.colors.surface),
          reason: theme.name,
        );
      }
      await choose('Arcane Docs');
      expect(palette().primary, original.primary);
      expect(palette().surface, original.surface);
    });
  }
}
