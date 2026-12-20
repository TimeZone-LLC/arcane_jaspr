import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('compact switches keep distinct full-row actions', (
    tester,
  ) async {
    final taps = <String>[];
    await tester.pumpWidget(
      ArcaneApp(
        child: a.Theme(
          data: a.ArcaneTheme.shadcn,
          child: a.Column(
            crossAxisAlignment: a.CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              for (final label in ['Sync', 'Save'])
                a.ArcaneToggleSwitch(
                  value: false,
                  label: label,
                  onChanged: (_) => taps.add(label),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final rows = find.byType(SwitchListTile);
    expect(rows, findsNWidgets(2));
    final first = tester.getRect(rows.first);
    final second = tester.getRect(rows.last);
    expect(second.top - first.bottom, closeTo(8, .01));
    await tester.tapAt(first.centerRight - const Offset(8, 0));
    await tester.tapAt(Offset(first.center.dx, first.bottom + 4));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(taps, ['Sync', 'Save']);
  });

  for (final style in a.ButtonStyleId.values) {
    testWidgets(
      '${style.name} choices retain native activation and semantics',
      (tester) async {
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
              child: a.Container(
                color: const a.Color(0xffeeeeee),
                width: 280,
                child: a.Collection(
                  children: [
                    a.ArcaneCheckbox(
                      checked: true,
                      label: 'Sync',
                      onChanged: (v) => log.add('sync $v'),
                    ),
                    a.ArcaneCheckbox(
                      checked: false,
                      disabled: true,
                      label: 'Locked',
                      onChanged: (_) => log.add('disabled'),
                    ),
                    a.ArcaneToggleSwitch(
                      value: false,
                      label: 'Public',
                      labelLeft: true,
                      onChanged: (v) => log.add('public $v'),
                    ),
                    a.ArcaneRadioGroup(
                      value: 'one',
                      options: const [
                        a.RadioOption(
                          value: 'one',
                          label: 'One',
                          description: 'First choice',
                        ),
                        a.RadioOption(value: 'two', label: 'Two'),
                      ],
                      onChanged: (v) => log.add(v),
                    ),
                    a.ArcaneCheckbox(
                      checked: false,
                      ariaLabel: 'Select row',
                      onChanged: (v) => log.add('row $v'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (style == a.ButtonStyleId.win95) {
          final label = tester.widget<Text>(find.text('Locked')).style!;
          expect(label.color, const Color(0xff808080));
          expect(label.shadows!.single.offset, const Offset(1, 1));
          expect(label.shadows!.single.color, Colors.white);
        }
        if (style == a.ButtonStyleId.shadcn) {
          final help = tester.widget<Text>(find.text('First choice')).style!;
          expect(help.fontSize! * help.height!, closeTo(25.6, .01));
        }
        if (style == a.ButtonStyleId.ascii) {
          for (final glyph in ['[×]', '[ ]', '(●)────', '(●)', '( )']) {
            expect(find.text(glyph), findsWidgets);
            expect(find.bySemanticsLabel(glyph), findsNothing);
          }
        }
        expect(
          tester.getSemantics(find.text('Sync')),
          isSemantics(
            label: 'Sync',
            hasCheckedState: true,
            isChecked: true,
            isEnabled: true,
          ),
        );
        expect(
          tester.getSemantics(find.text('Public')),
          isSemantics(label: 'Public', hasToggledState: true, isToggled: false),
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Locked'));
        await tester.tap(find.text('Public'));
        await tester.tap(find.text('Two'));
        await tester.tap(find.byType(Checkbox).last);
        await tester.pumpAndSettle();
        expect(log, ['sync false', 'public true', 'two', 'row true']);
      },
    );
  }
}
