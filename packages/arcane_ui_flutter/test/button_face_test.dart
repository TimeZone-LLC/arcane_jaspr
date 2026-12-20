import 'dart:ui' show PointerDeviceKind;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/button_face.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Seeded palettes assign identical foregrounds to both playback states.
// Use the distinct inks from the light Ascii stylesheet here.
class _PlaybackRoles extends Fake implements a.ThemePalette {
  @override
  final bool isDark = false;
  @override
  final int background = 0xfff7f5ef,
      card = 0xfff7f5ef,
      foreground = 0xff182031,
      mutedForeground = 0xff595e68,
      primary = 0xff006b80,
      primaryForeground = 0xffffffff,
      secondary = 0xfff7f5ef,
      secondaryForeground = 0xff6941b8,
      ring = 0xff006b80,
      border = 0xff595e68,
      success = 0xff147545,
      destructive = 0xffb91c1c,
      destructiveForeground = 0xffffffff;
}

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
    'NeuBrutalism actions yield inner padding before wrapping a label',
    (tester) async {
      final theme = themeFor(a.ButtonStyleId.neubrutalism);
      final face = theme.buttonFace(a.ButtonVariant.primary, a.ButtonSize.md)!;
      var taps = 0;
      final button = a.Button.primary(
        label: 'Create item',
        onPressed: () => taps++,
      );
      final label = find.text('Create item');
      final target = find.byType(FilledButton);
      await tester.pumpWidget(app(theme, button));
      final natural = tester.getSize(target);
      final text = tester.getSize(label);
      expect(
        natural.width,
        text.width + 2 * (face.paddingX + face.borderWidth),
      );
      expect(natural.height, face.height);

      // The 375px empty-state example is just under 4px short of a full face.
      final width = natural.width - 4;
      await tester.pumpWidget(
        app(theme, a.SizedBox(width: width, child: button)),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(target), Size(width, face.height));
      expect(tester.getSize(label), text);
      expect(tester.getCenter(label).dx, tester.getCenter(target).dx);
      await tester.tap(target);
      expect(taps, 1);

      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tester.getSize(target).height, greaterThan(face.height));
      expect(
        tester.getRect(target).contains(tester.getRect(label).bottomRight),
        isTrue,
      );
    },
  );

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

  testWidgets('group gutters and toolbar padding include the tap target', (
    tester,
  ) async {
    final theme = themeFor(a.ButtonStyleId.shadcn);
    final taps = <String>[];
    final actions = [
      a.Button.secondary(label: 'Back', onPressed: () => taps.add('Back')),
      a.Button.primary(label: 'Next', onPressed: () => taps.add('Next')),
    ];
    await tester.pumpWidget(
      app(
        theme,
        a.Column(
          mainAxisSize: a.MainAxisSize.min,
          children: [
            const a.Text('Group'),
            a.ButtonGroup(children: actions),
            const a.Gutter.medium(),
            const a.Text('Toolbar'),
            a.ArcaneToolbar(children: actions),
            const a.Gutter.medium(),
            const a.Text('Panel'),
            a.ButtonPanel(children: actions),
            const a.Text('After'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    // A 36px face shares its extra touch space with the 16px gutter,
    // the toolbar's 4px vertical padding or the panel's 8px padding.
    for (final (before, after, height) in [
      ('Group', 'Toolbar', 36 + 16),
      ('Toolbar', 'Panel', 36 + 8 + 16),
      ('Panel', 'After', 36 + 16),
    ]) {
      final start = tester.getBottomLeft(find.text(before)).dy;
      final end = tester.getTopLeft(find.text(after)).dy;
      expect(end - start, closeTo(height, .01), reason: before);
    }
    final buttons = find.byType(FilledButton);
    expect(buttons, findsNWidgets(6));
    for (var i = 0; i < 6; i++) {
      final target = tester.getRect(buttons.at(i));
      expect(target.height, greaterThanOrEqualTo(theme.targetSize));
      await tester.tapAt(target.topCenter + const Offset(0, 1));
    }
    expect(taps, ['Back', 'Next', 'Back', 'Next', 'Back', 'Next']);
  });

  testWidgets('stacked actions share the outer padding across wrapped rows', (
    tester,
  ) async {
    final theme = themeFor(a.ButtonStyleId.neucomic);
    var taps = 0;
    await tester.pumpWidget(
      app(
        theme,
        a.SizedBox(
          width: 140,
          child: a.Column(
            mainAxisSize: a.MainAxisSize.min,
            children: [
              const a.Text('Above'),
              a.Padding(
                padding: const a.EdgeInsets.symmetric(vertical: 16),
                child: a.Column(
                  mainAxisSize: a.MainAxisSize.min,
                  children: [
                    a.Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        a.Button.primary(label: 'One', onPressed: () => taps++),
                        a.Button.secondary(
                          label: 'Two',
                          onPressed: () => taps++,
                        ),
                        a.Button.outline(label: 'End', onPressed: () => taps++),
                      ],
                    ),
                  ],
                ),
              ),
              const a.Text('Below'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final buttons = find.byType(FilledButton);
    final faces = find.descendant(
      of: buttons,
      matching: find.byType(AnimatedContainer),
    );
    var y = tester.getBottomLeft(find.text('Above')).dy + 16;
    for (var i = 0; i < 3; i++) {
      final target = tester.getRect(buttons.at(i));
      final face = tester.getRect(faces.at(i));
      expect(face.top, closeTo(y, .01));
      expect(target.height, greaterThanOrEqualTo(theme.targetSize));
      await tester.tapAt(target.topCenter + const Offset(0, 1));
      y = face.bottom + 8;
    }
    expect(tester.getTopLeft(find.text('Below')).dy, closeTo(y + 8, .01));
    expect(taps, 3);
  });

  testWidgets(
    'a final action can share both the column gap and bottom padding',
    (tester) async {
      final theme = themeFor(a.ButtonStyleId.win95);
      var taps = 0;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final width in [800.0, 375.0]) {
        tester.view.physicalSize = Size(width, 600);
        await tester.pumpWidget(
          app(
            theme,
            a.Column(
              mainAxisSize: a.MainAxisSize.min,
              children: [
                a.Padding(
                  padding: const a.EdgeInsets.only(bottom: 16),
                  child: a.ArcaneBox(
                    maxWidth: 320,
                    child: a.Collection(
                      gap: 8,
                      children: [
                        const a.Text('Progress'),
                        a.Button.secondary(
                          label: 'Advance',
                          onPressed: () => taps++,
                        ),
                      ],
                    ),
                  ),
                ),
                const a.Text('Below'),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        final target = tester.getRect(find.byType(FilledButton));
        final face = tester.getRect(
          find.descendant(
            of: find.byType(FilledButton),
            matching: find.byType(AnimatedContainer),
          ),
        );
        expect(
          face.top - tester.getBottomLeft(find.text('Progress')).dy,
          closeTo(8, .01),
        );
        expect(
          tester.getTopLeft(find.text('Below')).dy - face.bottom,
          closeTo(16, .01),
        );
        expect(target.height, greaterThanOrEqualTo(theme.targetSize));
        await tester.tapAt(target.bottomCenter - const Offset(0, 1));
      }
      expect(taps, 2);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets('progress action uses only the final gap for touch padding', (
    tester,
  ) async {
    final theme = themeFor(a.ButtonStyleId.shadcn);
    var taps = 0;
    Future<void> show(double gap, {bool loading = false}) async {
      await tester.pumpWidget(
        app(
          theme,
          a.Collection(
            gap: gap,
            children: [
              const a.Text('Progress'),
              const a.Wrap(
                children: [
                  a.ArcaneCircularProgress(
                    value: .4,
                    size: 72,
                    label: 'Completed',
                  ),
                ],
              ),
              a.Button.secondary(
                label: 'Advance progress',
                loading: loading,
                onPressed: () => taps++,
              ),
            ],
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }

    final meter = find.bySemanticsLabel('Completed');
    for (final gap in [8.0, 4.0, 16.0]) {
      await show(gap);
      final circle = tester.getRect(meter);
      final target = tester.getRect(find.byType(FilledButton));
      final face = tester.getRect(
        find.descendant(
          of: find.byType(FilledButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(
        circle.top - tester.getBottomLeft(find.text('Progress')).dy,
        closeTo(gap, .01),
      );
      expect(face.top - circle.bottom, closeTo(gap, .01));
      expect(face.height, closeTo(36, .01));
      expect(target.top, greaterThanOrEqualTo(circle.bottom));
      expect(target.height, greaterThanOrEqualTo(theme.targetSize));
      await tester.tapAt(target.topCenter + const Offset(0, 1));
    }
    expect(taps, 3);
    final element = tester.element(meter);
    await show(16, loading: true);
    expect(tester.element(meter), same(element));
  });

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

  testWidgets('adding a wrapped action preserves keyboard focus', (
    tester,
  ) async {
    final theme = themeFor(a.ButtonStyleId.shadcn);
    var taps = 0;
    Future<void> show(bool expanded) async {
      await tester.pumpWidget(
        app(
          theme,
          a.Container(
            padding: const a.EdgeInsets.all(8),
            child: a.Wrap(
              runSpacing: 8,
              children: [
                a.Button.primary(label: 'Save', onPressed: () => taps++),
                if (expanded)
                  a.Button.secondary(label: 'Cancel', onPressed: () {}),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(false);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final save = find.text('Save');
    expect(Focus.of(tester.element(save)).hasFocus, isTrue);
    await show(true);
    expect(find.text('Cancel'), findsOneWidget);
    expect(Focus.of(tester.element(save)).hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('appending a button preserves the second input draft and focus', (
    tester,
  ) async {
    final theme = themeFor(a.ButtonStyleId.shadcn);
    Future<void> show(bool canSave) async {
      await tester.pumpWidget(
        app(
          theme,
          a.SizedBox(
            width: 320,
            child: a.Column(
              mainAxisSize: a.MainAxisSize.min,
              spacing: 8,
              children: [
                const a.TextInput(label: 'Title'),
                const a.TextInput(label: 'Notes'),
                if (canSave) a.Button.primary(label: 'Save', onPressed: () {}),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(false);
    final notes = find.byType(EditableText).at(1);
    await tester.enterText(notes, 'Draft notes');
    await tester.pump();
    final before = tester.widget<EditableText>(notes);
    expect(before.focusNode.hasFocus, isTrue);
    await show(true);
    expect(find.text('Save'), findsOneWidget);
    final after = tester.widget<EditableText>(notes);
    expect(after.controller, same(before.controller));
    expect(after.controller.text, 'Draft notes');
    expect(after.focusNode.hasFocus, isTrue);
  });

  testWidgets('Ascii playback keeps paused brackets and label ink at rest', (
    tester,
  ) async {
    final colors = a.Palette.fromThemePalette(_PlaybackRoles());
    final theme = a.ArcaneTheme(
      'Ascii',
      columns: const a.Adaptive(compact: 1),
      colors: colors,
      controls: const a.ControlConfig(buttonStyle: a.ButtonStyleId.ascii),
    );
    final target = find.byType(FilledButton);
    for (final (label, paused, disabled) in [
      ('Pause', false, false),
      ('Play', true, false),
      ('Still', true, true),
      ('Pause', false, false),
    ]) {
      await tester.pumpWidget(
        app(
          theme,
          a.AsciiButton(
            appearance: a.AsciiAction.compactInstrument,
            label: label,
            motionPaused: paused,
            disabled: disabled,
            variant: a.ButtonVariant.ghost,
            onPressed: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final glyph in paused ? ['[', ']'] : ['‹', '›']) {
        expect(
          tester.widget<Text>(find.text(glyph)).style!.color,
          Color(paused ? colors.accent : colors.muted),
        );
      }
      final ink = disabled
          ? colors.muted
          : paused
          ? colors.roles!.secondaryForeground
          : colors.roles!.foreground;
      expect(
        DefaultTextStyle.of(tester.element(find.text(label))).style.color,
        Color(ink),
      );
      expect(
        tester.getSemantics(target),
        isSemantics(label: label, hasTapAction: !disabled),
      );
    }
  });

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
