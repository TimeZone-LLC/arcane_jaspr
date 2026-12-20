import 'dart:ui' show PointerDeviceKind;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/button_face.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

a.ArcaneTheme themeFor(a.ButtonStyleId style, {bool reduced = false}) =>
    a.ArcaneTheme(
      'Stylesheet',
      columns: const a.Adaptive(compact: 1),
      colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
      controls: a.ControlConfig(buttonStyle: style),
      reducedMotion: reduced,
    );

Widget app(a.ArcaneTheme theme, a.Widget button) => ArcaneApp(
  services: a.PlatformServices(),
  child: a.Theme(
    data: theme,
    child: a.Center(child: button),
  ),
);

void main() {
  testWidgets(
    'prose table fallback keeps specimen and scene controls interactive',
    (tester) async {
      final taps = <String>[];
      final controls = [
        a.Theme(
          data: themeFor(a.ButtonStyleId.minimalism),
          child: a.MinimalismButton(
            familyTab: true,
            label: 'Serif',
            variant: a.ButtonVariant.secondary,
            onPressed: () => taps.add('Serif'),
          ),
        ),
        a.AsciiButton(
          label: 'Next',
          variant: a.ButtonVariant.secondary,
          appearance: a.AsciiAction.compactStep,
          onPressed: () => taps.add('Next'),
        ),
        a.AsciiSceneSelect(
          compact: true,
          ariaLabel: 'Scene',
          value: 'Sky',
          options: const [
            a.ArcaneSelectOption(label: 'Sky', value: 'Sky'),
            a.ArcaneSelectOption(label: 'Ocean', value: 'Ocean'),
          ],
          onChanged: (value) => taps.add(value),
        ),
      ];
      final rows = [
        for (final cell in [const a.Text('Preview'), ...controls])
          [a.Padding(padding: const a.EdgeInsets.all(4), child: cell)],
      ];
      await tester.pumpWidget(
        app(
          themeFor(a.ButtonStyleId.ascii),
          a.SizedBox(
            width: 280,
            child: a.ProseTable(
              rows: rows,
              textStyle: const a.TextStyle(),
              line: const a.Color(0xff333333),
              builder: (_, bounds) {
                expect(bounds.maxWidth, 280);
                return a.Collection(
                  children: [for (final row in rows) row.single],
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final tab = find.ancestor(
        of: find.text('Serif'),
        matching: find.byType(AnimatedContainer),
      );
      expect(tester.getSize(tab.first).height, 44);
      expect(
        DefaultTextStyle.of(tester.element(find.text('Next'))).style.fontSize,
        14.4,
      );
      final picker = find.byType(DropdownButton<String>);
      expect(
        tester.widget<DropdownButton<String>>(picker).style!.fontSize,
        13.6,
      );
      await tester.tap(find.text('Serif'));
      await tester.tap(find.text('Next'));
      await tester.tap(picker);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ocean').last);
      await tester.pumpAndSettle();
      expect(taps, ['Serif', 'Next', 'Ocean']);
    },
  );

  test('standard presets keep their existing ghost buttons', () {
    for (final preset in a.ArcaneTheme.presets) {
      expect(preset.buttonFace(a.ButtonVariant.ghost, a.ButtonSize.md), isNull);
    }
  });

  testWidgets(
    'ghost buttons use the original styles and retain a single label',
    (tester) async {
      const heights = {
        a.ButtonStyleId.ascii: 44.0,
        a.ButtonStyleId.minimalism: 36.0,
        a.ButtonStyleId.win95: 44.0,
        a.ButtonStyleId.neon: 40.0,
        a.ButtonStyleId.shadcn: 36.0,
        a.ButtonStyleId.neucomic: 42.0,
        a.ButtonStyleId.neubrutalism: 51.2,
      };
      for (final entry in heights.entries) {
        final theme = themeFor(entry.key);
        var taps = 0;
        await tester.pumpWidget(
          app(
            theme,
            a.Button.ghost(label: 'Quiet action', onPressed: () => taps++),
          ),
        );
        await tester.pumpAndSettle();
        final face = theme.buttonFace(a.ButtonVariant.ghost, a.ButtonSize.md)!;
        final button = find.byType(FilledButton);
        final surface = find.descendant(
          of: button,
          matching: find.byType(AnimatedContainer),
        );
        expect(tester.getSize(surface).height, closeTo(entry.value, .01));
        final label = find.text(face.comic ? 'QUIET ACTION' : 'Quiet action');
        expect(
          DefaultTextStyle.of(tester.element(label)).style.fontFamily,
          face.font,
        );
        expect(
          tester.getSemantics(button),
          isSemantics(label: 'Quiet action', hasTapAction: true),
        );
        if (!face.classic) expect(face.fill, 0);
        expect(face.shadowOffset, 0);
        if (face.terminal) {
          expect(find.text('‹'), findsOneWidget);
          expect(find.text('›'), findsOneWidget);
        }
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(tester.getCenter(button));
        await tester.pumpAndSettle();
        if (face.terminal) {
          expect(find.text('['), findsOneWidget);
          expect(find.text(']'), findsOneWidget);
        }
        final fill =
            tester.widget<AnimatedContainer>(surface).decoration!
                as BoxDecoration;
        expect(fill.color, Color(face.hoverFill));
        await mouse.removePointer();
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(taps, 1);
      }
    },
  );
  for (final style in a.ButtonStyleId.values) {
    testWidgets('${style.name} draws its face within a stationary target', (
      tester,
    ) async {
      final theme = themeFor(style);
      final face = theme.buttonFace(a.ButtonVariant.primary, a.ButtonSize.md)!;
      var taps = 0;
      await tester.pumpWidget(
        app(theme, a.Button.primary(label: 'Press', onPressed: () => taps++)),
      );
      await tester.pumpAndSettle();
      final button = find.byType(FilledButton);
      final text = find.text(face.uppercase ? 'PRESS' : 'Press');
      final surface = find.descendant(
        of: button,
        matching: find.byType(AnimatedContainer),
      );
      final target = tester.getRect(button);
      final bounds = tester.getRect(surface);
      final label = tester.getRect(text);
      final font = DefaultTextStyle.of(tester.element(text)).style;
      expect(target.height, greaterThanOrEqualTo(theme.targetSize));
      expect(bounds.height, closeTo(face.classic ? 44 : face.height, .01));
      expect(tester.widget<FilledButton>(button).clipBehavior, Clip.none);
      expect(font.fontFamily, face.font);
      expect(font.fontSize, face.size);
      expect(font.letterSpacing, face.tracking);
      expect(
        tester.getSemantics(button),
        isSemantics(label: 'Press', hasTapAction: true),
      );
      if (face.terminal) expect(find.text('→'), findsOneWidget);

      BoxDecoration decoration() =>
          tester.widget<AnimatedContainer>(surface).decoration!
              as BoxDecoration;
      expect(decoration().color, Color(face.fill));
      Offset? shadow() => tester
          .widgetList<CustomPaint>(
            find.descendant(of: button, matching: find.byType(CustomPaint)),
          )
          .map((w) => w.painter)
          .whereType<OuterCardShadow>()
          .firstOrNull
          ?.shadow
          .offset;
      if (face.shadcn) expect(shadow(), const Offset(0, 1));
      if (face.shadowOffset > 0) {
        expect(shadow(), Offset(face.shadowOffset, face.shadowOffset));
      }

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(target.center);
      await tester.pumpAndSettle();
      expect(decoration().color, Color(face.hoverFill));
      if (face.terminal) expect(find.text('»'), findsOneWidget);
      if (face.brutal) expect(shadow(), const Offset(8, 8));
      await mouse.down(target.center);
      await tester.pumpAndSettle();
      final delta = face.brutal
          ? const Offset(2, 2)
          : face.comic
          ? const Offset(3, 3)
          : Offset.zero;
      expect(tester.getRect(surface), bounds.shift(delta));
      expect(tester.getRect(text), label.shift(delta));
      expect(tester.getRect(button), target);
      if (face.shadowOffset > 0) expect(shadow(), isNull);
      if (face.terminal) expect(find.text('✓'), findsOneWidget);
      await mouse.up();
      await mouse.removePointer();
      await tester.pumpAndSettle();
      expect(taps, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(Focus.of(tester.element(text)).hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(taps, 2);
    });
  }

  testWidgets(
    'wrapped labels keep the visual gap and focus when a sibling loads',
    (tester) async {
      var taps = 0;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      Future<void> show(bool busy) async {
        await tester.pumpWidget(
          app(
            themeFor(a.ButtonStyleId.shadcn),
            a.SizedBox(
              width: 200,
              child: a.Wrap(
                runSpacing: 8,
                children: [
                  a.Button.primary(
                    label: 'Long label',
                    onPressed: () => taps++,
                  ),
                  a.Button.secondary(
                    label: 'Save',
                    loading: busy,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }

      await show(false);
      final faces = find.byType(AnimatedContainer);
      final first = tester.getRect(faces.first);
      expect(first.height, greaterThan(44));
      expect(tester.getRect(faces.last).top - first.bottom, closeTo(8, .01));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await show(true);
      expect(
        Focus.of(tester.element(find.text('Long label'))).hasFocus,
        isTrue,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(taps, 1);
    },
  );

  testWidgets('touch hold and cancel restore the Ascii frame and arrow', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      app(
        themeFor(a.ButtonStyleId.ascii),
        a.Button.primary(label: 'Go', onPressed: () => taps++),
      ),
    );
    await tester.pumpAndSettle();
    TerminalFrame frame() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.foregroundPainter)
        .whereType<TerminalFrame>()
        .single;
    final rest = frame();
    expect(rest.hover, isFalse);
    final touch = await tester.startGesture(tester.getCenter(find.text('Go')));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    expect(frame().hover, isTrue);
    expect(find.text('✓'), findsOneWidget);
    await touch.cancel();
    await tester.pumpAndSettle();
    expect(taps, 0);
    expect(frame().hover, isFalse);
    expect(frame().ink, rest.ink);
    expect(find.text('→'), findsOneWidget);
  });

  testWidgets(
    'reduced motion, disabled and truncated labels keep their behavior',
    (tester) async {
      final theme = themeFor(a.ButtonStyleId.neucomic, reduced: true);
      var taps = 0;
      await tester.pumpWidget(
        app(
          theme,
          a.Column(
            children: [
              a.Button(label: 'Move', onPressed: () => taps++),
              a.Button(
                label: 'Locked',
                disabled: true,
                onPressed: () => taps++,
              ),
              a.Button(
                label: 'Shorten',
                truncate: true,
                onPressed: () => taps++,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final rect = tester.getRect(find.text('MOVE'));
      final gesture = await tester.startGesture(rect.center);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('MOVE')), rect);
      await gesture.up();
      await tester.tap(find.text('LOCKED'));
      expect(
        tester.widget<Text>(find.text('Shorten')).overflow,
        TextOverflow.ellipsis,
      );
      expect(taps, 1);
    },
  );
}
