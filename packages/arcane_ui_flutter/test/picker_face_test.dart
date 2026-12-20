import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('styled pickers keep separate dialog and clear actions', (
    tester,
  ) async {
    for (final style in a.ButtonStyleId.values) {
      final actions = <String>[];
      final theme = a.ArcaneTheme(
        style.name,
        columns: a.ArcaneTheme.grid,
        colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
        controls: a.ControlConfig(buttonStyle: style),
      );
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Theme(
            data: theme,
            child: a.Center(
              child: a.Container(
                width: 600,
                child: a.Collection(
                  children: [
                    a.ArcaneSelectDialog<String>(
                      label: 'Location',
                      placeholder: 'Choose',
                      options: const [],
                      onToggle: () => actions.add('location'),
                    ),
                    a.ArcaneDatePicker.controlled(
                      value: DateTime(2026, 1, 1),
                      label: 'Date',
                      displayText: 'Jan 1',
                      onClear: () => actions.add('clear'),
                      onToggle: () => actions.add('date'),
                    ),
                    const a.ArcaneFormField(
                      orientation: a.FieldOrientation.responsive,
                      children: [
                        a.ArcaneFieldLabel('Email'),
                        a.ArcaneFieldContent(
                          children: [
                            a.TextInput(fullWidth: true),
                            a.ArcaneFieldDescription('For notices'),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: style.name);
      final picker = a.PickerFace.resolve(theme, a.ButtonSize.md, 'Location')!;
      if (style == a.ButtonStyleId.minimalism ||
          style == a.ButtonStyleId.shadcn) {
        expect(picker.iconOpacity, .5);
        expect(
          find.ancestor(
            of: find.text(picker.glyph),
            matching: find.byWidgetPredicate(
              (w) => w is Opacity && w.opacity == .5,
            ),
          ),
          findsOneWidget,
        );
      }
      if (style == a.ButtonStyleId.neucomic) {
        expect(picker.iconInk, theme.colors.roles!.mutedForeground);
      }
      final label = find.text(
        style == a.ButtonStyleId.neucomic ? 'EMAIL' : 'Email',
      );
      expect(
        tester.getSize(find.byType(TextField)).width,
        closeTo((600 - 12 - tester.getSize(label).width) / 2, .1),
      );
      final help = tester.widget<Text>(find.text('For notices'));
      expect(
        help.style?.fontSize,
        theme.fieldFace(a.ButtonSize.md)!.descriptionSize,
      );
      await tester.tap(find.text('Choose'));
      await tester.tap(find.text('Jan 1'));
      await tester.tap(find.bySemanticsLabel('Clear date'));
      await tester.pumpAndSettle();
      expect(actions, ['location', 'date', 'clear'], reason: style.name);
    }
  });
}
