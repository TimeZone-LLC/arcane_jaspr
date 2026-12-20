import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/menu.dart' show NativeMenu;
import 'package:arcane_ui_flutter/src/button_face.dart' show TerminalFrame;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('field label overrides leave editor and menu heights intact', (
    tester,
  ) async {
    const metrics = (size: 15.0, lineHeight: 24.0, gap: 7.5);
    final theme = a.ArcaneTheme(
      'shadcn',
      columns: a.ArcaneTheme.grid,
      colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
      controls: const a.ControlConfig(buttonStyle: a.ButtonStyleId.shadcn),
    );
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Theme(
          data: theme,
          child: a.Collection(
            children: [
              const a.TextInput(label: 'Email', labelMetrics: metrics),
              a.ArcaneSelect.strings(
                label: 'Plan',
                labelMetrics: metrics,
                options: const ['Basic', 'Pro'],
                value: 'Basic',
              ),
            ],
          ),
        ),
      ),
    );
    for (final (label, control) in [
      ('Email', find.byType(TextField)),
      ('Plan', find.byType(NativeMenu)),
    ]) {
      final title = find.text(label);
      final style = tester.widget<Text>(title).style!;
      expect(style.fontSize, metrics.size);
      expect(style.height, metrics.lineHeight / metrics.size);
      expect(
        tester.getTopLeft(control).dy - tester.getBottomLeft(title).dy,
        closeTo(metrics.gap, .1),
      );
      expect(tester.getSize(control).height, closeTo(36, .1));
    }
  });

  testWidgets('ASCII scene fields keep full labels and skip disabled choices', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final theme = a.ArcaneTheme(
      'ascii',
      columns: a.ArcaneTheme.grid,
      colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
      controls: const a.ControlConfig(buttonStyle: a.ButtonStyleId.ascii),
    );
    final changes = <String>[];
    await tester.pumpWidget(
      ArcaneApp(
        child: a.Theme(
          data: theme,
          child: a.Center(
            child: a.SizedBox(
              width: 240,
              child: a.AsciiSceneSelect(
                compact: true,
                ariaLabel: 'Scene',
                value: 'fog',
                onChanged: changes.add,
                options: const [
                  a.ArcaneSelectOption(label: '01  Sky', value: 'sky'),
                  a.ArcaneSelectOption(label: '02  Fog', value: 'fog'),
                  a.ArcaneSelectOption(
                    label: '03  Sea',
                    value: 'sea',
                    disabled: true,
                  ),
                  a.ArcaneSelectOption(label: '04  Ice', value: 'ice'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final field = find.byType(NativeMenu);
    expect(find.text('Fog'), findsOneWidget);
    expect(tester.getSemantics(field).label, 'Scene\n02  Fog');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(find.byType(MenuItemButton), findsNWidgets(4));
    expect(Focus.of(tester.element(find.text('02  Fog'))).hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(Focus.of(tester.element(find.text('04  Ice'))).hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(changes, ['ice']);
    expect(find.byType(MenuItemButton), findsNothing);
    expect(Focus.of(tester.element(find.text('Fog'))).hasFocus, isTrue);
  });

  testWidgets('ASCII date keeps separate ink-free open and clear targets', (
    tester,
  ) async {
    final changes = <DateTime?>[];
    final theme = a.ArcaneTheme(
      'ascii',
      columns: a.ArcaneTheme.grid,
      colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
      controls: const a.ControlConfig(buttonStyle: a.ButtonStyleId.ascii),
    );
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Theme(
          data: theme,
          child: a.Center(
            child: a.SizedBox(
              width: 320,
              child: a.ArcaneDatePicker(
                label: 'Start date',
                value: DateTime(2026, 4, 24),
                onChanged: changes.add,
              ),
            ),
          ),
        ),
      ),
    );
    final open = find.ancestor(
      of: find.text('['),
      matching: find.byType(InkWell),
    );
    final clear = find.bySemanticsLabel('Clear date');
    expect(tester.getSize(open).height, 44);
    expect(tester.getSize(clear).width, 36);
    expect(tester.widget<InkWell>(open).splashFactory, NoSplash.splashFactory);
    await tester.tap(clear);
    await tester.pump();
    expect(changes, [null]);
  });

  for (final id in a.ButtonStyleId.values) {
    testWidgets(
      '${id.name} fields keep fixed labels, focus, rows and selection',
      (tester) async {
        final services = a.PlatformServices();
        final changes = <String>[];
        final theme = a.ArcaneTheme(
          id.name,
          columns: a.ArcaneTheme.grid,
          colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
          controls: a.ControlConfig(buttonStyle: id),
        );
        final input = theme.fieldFace(a.ButtonSize.md)!;
        final area = theme.fieldFace(a.ButtonSize.md, multiline: true)!;
        final menu = theme.fieldFace(a.ButtonSize.md, select: true)!;
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.Theme(
              data: theme,
              child: a.Center(
                child: a.SizedBox(
                  width: 260,
                  child: a.Collection(
                    children: [
                      a.TextInput(label: 'Email', onChanged: changes.add),
                      const a.TextArea(label: 'Message', rows: 4),
                      a.ArcaneSelect.strings(
                        label: 'Plan',
                        value: 'Pro',
                        options: const ['Pro', 'Starter'],
                        onChanged: changes.add,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final editor = find.byType(TextField).first;
        final multiline = find.byType(TextField).last;
        final select = find.byType(NativeMenu);
        TerminalFrame editorFrame() => tester
            .widgetList<CustomPaint>(
              find.ancestor(of: editor, matching: find.byType(CustomPaint)),
            )
            .map((paint) => paint.foregroundPainter)
            .whereType<TerminalFrame>()
            .single;
        if (input.ascii) {
          expect(editorFrame().ornament, '─┬');
          expect(editorFrame().dashed, isTrue);
          expect(editorFrame().ink, Color(input.hint));
          expect(find.text('⌄'), findsOneWidget);
          expect(find.text(']'), findsOneWidget);
          expect(find.bySemanticsLabel('⌄'), findsNothing);
        }
        final field = tester.widget<TextField>(editor);
        expect(field.decoration!.labelText, isNull);
        expect(field.style!.fontFamily, input.font);
        expect(field.style!.fontSize, input.fontSize);
        expect(tester.getSize(editor).height, closeTo(input.height, 1));
        expect(
          tester.getSize(multiline).height,
          closeTo(
            4 * area.lineHeight + 2 * (area.paddingY + area.borderWidth),
            2,
          ),
        );
        expect(tester.getSize(select).height, closeTo(menu.height, 1));
        final label = find.text(input.comic ? 'EMAIL' : 'Email');
        final title = tester.getRect(label);
        if (input.comic) {
          final style = tester.widget<Text>(label).style!;
          expect(style.fontSize, 12);
          expect(style.fontWeight, FontWeight.w800);
          expect(style.letterSpacing, .66);
          expect(find.text('MESSAGE'), findsOneWidget);
        }
        expect(
          tester.getTopLeft(editor).dy - title.bottom,
          closeTo(input.labelGap, .1),
        );
        await tester.tap(label);
        await tester.pumpAndSettle();
        expect(field.focusNode!.hasFocus, isTrue);
        if (input.ascii) {
          expect(editorFrame().ornament, '═╤');
          expect(editorFrame().ink, Color(input.palette.secondaryForeground));
        }
        await tester.enterText(editor, 'Ada');
        await tester.pumpAndSettle();
        expect(tester.getRect(label), title);
        expect(tester.getSemantics(editor).label, 'Email');
        await tester.enterText(multiline, 'A\nB');
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(multiline).controller!.text, 'A\nB');
        await tester.tap(select);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Starter').hitTestable().last);
        await tester.pumpAndSettle();
        expect(changes, ['Ada', 'Starter']);
        expect(tester.takeException(), isNull);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.macOS,
      }),
    );
  }
}
