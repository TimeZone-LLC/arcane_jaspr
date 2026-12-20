import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'checkbox captions align with their marks and mobile rows accept edge taps',
    (tester) async {
      final mobile = defaultTargetPlatform != TargetPlatform.macOS;
      for (final style in a.ButtonStyleId.values) {
        final taps = <String>[];
        await tester.pumpWidget(
          ArcaneApp(
            child: a.Theme(
              data: a.ArcaneTheme(
                style.name,
                columns: a.ArcaneTheme.grid,
                colors: a.Palette.fromSeed(
                  const a.ThemeSeed(primary: 0xff006b80),
                ),
                controls: a.ControlConfig(buttonStyle: style),
              ),
              child: a.Column(
                spacing: 8,
                children: [
                  for (final label in ['Sync', 'Save'])
                    a.ArcaneCheckbox(
                      checked: false,
                      label: label,
                      description: label == 'Sync' ? null : 'Keep changes',
                      onChanged: (_) => taps.add(label),
                    ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final rows = find.byType(CheckboxListTile);
        final marks = find.byWidgetPredicate(
          (w) => w is ExcludeSemantics && w.child is IgnorePointer,
        );
        expect(marks, findsNWidgets(2));
        for (final (i, label) in ['Sync', 'Save'].indexed) {
          final row = tester.getRect(rows.at(i));
          final mark = tester.getRect(marks.at(i));
          // The tile lays out fractional line boxes. Flutter paints the
          // glyphs centered in those boxes at whole-pixel line advances.
          final tile = tester.widget<CheckboxListTile>(rows.at(i));
          final caption = tester.getRect(find.byWidget(tile.title!));
          expect(find.text(label), findsOneWidget);
          if (i == 0) {
            expect(
              mark.center.dy,
              closeTo(caption.center.dy, 3),
              reason: style.name,
            );
          } else {
            final offset = switch (style) {
              a.ButtonStyleId.ascii || a.ButtonStyleId.win95 => 2,
              a.ButtonStyleId.neon => 1,
              _ => 0,
            };
            expect(
              mark.top - caption.top,
              closeTo(offset, .01),
              reason: style.name,
            );
          }
          if (mobile) {
            expect(row.height, greaterThanOrEqualTo(48), reason: style.name);
          } else if (i == 0) {
            expect(row.height, lessThan(48), reason: style.name);
          }
          await tester.tapAt(row.topCenter + const Offset(0, 1));
          await tester.tapAt(row.bottomCenter - const Offset(0, 1));
        }
        expect(taps, ['Sync', 'Sync', 'Save', 'Save'], reason: style.name);
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  testWidgets(
    'NeuBrutalism lifts only the enabled mark without stealing taps',
    (tester) async {
      final changes = <bool>[];
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: a.ArcaneTheme(
              'neubrutalism',
              columns: a.ArcaneTheme.grid,
              colors: a.Palette.fromSeed(
                const a.ThemeSeed(primary: 0xff006b80),
              ),
              controls: const a.ControlConfig(
                buttonStyle: a.ButtonStyleId.neubrutalism,
              ),
            ),
            child: a.Column(
              spacing: 8,
              children: [
                a.ArcaneCheckbox(
                  checked: false,
                  label: 'Save',
                  onChanged: changes.add,
                ),
                a.ArcaneCheckbox(
                  checked: false,
                  label: 'Disabled',
                  disabled: true,
                  onChanged: changes.add,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final marks = find.byWidgetPredicate(
        (w) => w is ExcludeSemantics && w.child is IgnorePointer,
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(600, 500));
      addTearDown(mouse.removePointer);
      final mark = marks.first;
      final idle = tester.getRect(mark);
      final disabled = tester.getRect(marks.last);
      final label = tester.getRect(find.text('Save'));
      Offset shadow() =>
          (tester
                      .widget<Container>(
                        find
                            .descendant(
                              of: mark,
                              matching: find.byType(Container),
                            )
                            .first,
                      )
                      .decoration!
                  as BoxDecoration)
              .boxShadow!
              .single
              .offset;
      final initial = shadow();
      await mouse.moveTo(idle.center);
      await tester.pumpAndSettle();
      const shift = Offset(1, 1);
      expect(tester.getRect(mark), idle.shift(-shift));
      expect(shadow(), initial + shift);
      expect(tester.getRect(find.text('Save')), label);
      await mouse.down(idle.center);
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.getRect(mark), idle.shift(-shift));
      await mouse.up();
      await mouse.moveTo(label.center);
      await tester.pumpAndSettle();
      expect(tester.getRect(mark), idle);
      expect(shadow(), initial);
      await mouse.moveTo(disabled.center);
      await tester.pumpAndSettle();
      expect(tester.getRect(marks.last), disabled);
      expect(changes, [true]);
    },
  );

  for (final toggle in [false, true]) {
    final kind = toggle ? 'switches' : 'checkboxes';
    testWidgets('compact $kind keep distinct full-row actions', (tester) async {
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
                  if (toggle)
                    a.ArcaneToggleSwitch(
                      value: false,
                      label: label,
                      onChanged: (_) => taps.add(label),
                    )
                  else
                    a.ArcaneCheckbox(
                      checked: false,
                      label: label,
                      onChanged: (_) => taps.add(label),
                    ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final rows = find.byType(toggle ? SwitchListTile : CheckboxListTile);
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
  }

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
