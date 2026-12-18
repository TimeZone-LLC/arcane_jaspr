import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('narrow input groups shrink the editor beside the action', (
    tester,
  ) async {
    for (final style in a.ButtonStyleId.values) {
      final theme = a.ArcaneTheme(
        'Compact search',
        columns: const a.Adaptive(compact: 1),
        colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
        controls: a.ControlConfig(buttonStyle: style),
      );
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: const a.Center(
              child: a.SizedBox(
                width: 180,
                child: a.ArcaneInputGroup(
                  children: [
                    a.TextInput(placeholder: 'Search', fullWidth: true),
                    a.Button.primary(label: 'Go'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final field = tester.getRect(find.byType(TextField));
      final label = tester.getRect(
        find
            .byWidgetPredicate(
              (widget) =>
                  widget is Semantics && widget.properties.button == true,
            )
            .first,
      );
      expect(field.width, greaterThan(0));
      expect(
        field.width,
        lessThan(theme.fieldFace(a.ButtonSize.md)!.groupedWidth),
      );
      expect(label.left, greaterThan(field.right));
      expect(label.top, lessThan(field.bottom));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('grouped inputs and indexed digits retain stylesheet widths', (
    tester,
  ) async {
    for (final style in a.ButtonStyleId.values) {
      final theme = a.ArcaneTheme(
        'Grouped fields',
        columns: const a.Adaptive(compact: 1),
        colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
        controls: a.ControlConfig(buttonStyle: style),
      );
      final face = theme.fieldFace(a.ButtonSize.md)!;
      List<String>? edited;
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Theme(
            data: theme,
            child: a.Center(
              child: a.Collection(
                fillWidth: false,
                children: [
                  const a.ArcaneInputGroup(
                    children: [
                      a.TextInput(placeholder: 'Search', fullWidth: true),
                      a.Button.primary(label: 'Go'),
                    ],
                  ),
                  a.ArcaneOtpInput.indexed(
                    digits: '123456'.split(''),
                    onDigitsChanged: (digits) => edited = digits,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(7));
      expect(
        tester.getSize(fields.first).width,
        closeTo(face.groupedWidth, .01),
      );
      final first = tester.getRect(fields.at(1));
      expect(first.width, closeTo(face.digitWidth, .01));
      expect(
        tester.getRect(fields.at(2)).left - first.right,
        closeTo(face.digitGap, .01),
      );
      await tester.enterText(fields.at(1), '098-765');
      await tester.pump();
      expect(edited, '098765'.split(''));
      expect(tester.takeException(), isNull);
    }
  });
}
