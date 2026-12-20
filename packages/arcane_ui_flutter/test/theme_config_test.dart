import 'dart:ui' show ImageByteFormat;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/menu.dart' show NativeMenu;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final theme = a.ArcaneTheme(
  'Sample',
  columns: const a.Adaptive(compact: 1),
  colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff2563eb)),
  controls: const a.ControlConfig(
    heightMd: 56,
    heightLg: 64,
    paddingX: 19,
    fontSize: 18,
    labelGap: 13,
  ),
  motion: const a.MotionConfig(
    fast: a.MotionTiming(Duration(milliseconds: 90), a.Easing.easeIn),
    slow: a.MotionTiming(Duration(milliseconds: 400), a.Easing.linear),
  ),
);

Widget app(a.Widget child, {bool reduced = false}) => ArcaneApp(
  services: a.PlatformServices(),
  child: a.Theme(
    data: theme.preferences(reduceMotion: reduced),
    child: child,
  ),
);

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'bounce keeps panel opacity valid and preserves scale, reduced=$reduced',
      (tester) async {
        const bouncing = a.ArcaneTheme(
          'Bounce',
          columns: a.Adaptive(compact: 1),
          motion: a.MotionConfig(
            slow: a.MotionTiming(Duration(milliseconds: 400), a.Easing.bounce),
          ),
        );
        await tester.pumpWidget(
          ArcaneApp(
            services: a.PlatformServices(),
            child: a.Theme(
              data: bouncing.preferences(reduceMotion: reduced),
              child: const a.ArcaneCommand(groups: [], isOpen: true),
            ),
          ),
        );
        await tester.pump();
        final input = find.byType(EditableText);
        final overlay = find.ancestor(
          of: input,
          matching: find.byWidgetPredicate(
            (w) => w is Opacity && w.alwaysIncludeSemantics,
          ),
        );
        double scale() {
          final transforms = tester.widgetList<Transform>(
            find.ancestor(of: input, matching: find.byType(Transform)),
          );
          return transforms
              .map((t) => t.transform.entry(0, 0))
              .firstWhere((v) => v != 1, orElse: () => 1);
        }

        await tester.pump(const Duration(milliseconds: 80));
        expect(tester.widget<Opacity>(overlay).opacity, reduced ? 1 : 0);
        expect(scale(), reduced ? equals(1) : lessThan(.96));
        await tester.pump(const Duration(milliseconds: 240));
        expect(tester.widget<Opacity>(overlay).opacity, 1);
        expect(scale(), reduced ? equals(1) : greaterThan(1));
        expect(tester.widget<EditableText>(input).focusNode.hasFocus, isTrue);
        await tester.pumpAndSettle();
        expect(scale(), 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('automatic margins split bounded space without extra flex gaps', (
    tester,
  ) async {
    const target = a.ArcaneBox(
      width: 60,
      height: 30,
      margin: a.MarginPreset.auto,
      child: a.SizedBox.expand(),
    );
    final services = a.PlatformServices();
    Future<Rect> show(a.Widget child) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.Center(
            child: a.SizedBox(width: 300, height: 100, child: child),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final box = find.byWidgetPredicate(
        (w) =>
            w is Container && w.decoration is BoxDecoration && w.margin != null,
      );
      final decoration = find
          .descendant(of: box, matching: find.byType(DecoratedBox))
          .first;
      return tester
          .getRect(decoration)
          .shift(-tester.getCenter(find.byType(Scaffold).first));
    }

    expect(await show(target), const Rect.fromLTWH(-30, -15, 60, 30));
    final row = await show(
      const a.Row(
        spacing: 10,
        children: [a.SizedBox(width: 40), target, a.SizedBox(width: 20)],
      ),
    );
    expect(row, const Rect.fromLTWH(-20, -15, 60, 30));
    final column = await show(
      const a.Column(children: [a.SizedBox(height: 20), target]),
    );
    expect(column, const Rect.fromLTWH(-30, -5, 60, 30));
  });

  testWidgets(
    'dashed rounded boxes paint a full perimeter with evenly spaced gaps',
    (tester) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ArcaneApp(
            services: a.PlatformServices(),
            child: const a.Center(
              child: a.ArcaneBox(
                width: 160,
                height: 80,
                background: a.Background.white,
                border: a.BorderPreset.dashedStandard,
                borderRadius: a.Radius.md,
                child: a.SizedBox.shrink(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final pixels = await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ImageByteFormat.rawRgba);
        image.dispose();
        return data!.buffer.asUint8List();
      });
      final center = boundary.size.center(Offset.zero);
      bool ink(int x, int y) =>
          pixels![((y + center.dy.toInt()) * boundary.size.width.toInt() +
                  x +
                  center.dx.toInt()) *
              4] <
          254;
      for (final side in [
        for (final y in [-40, 39]) [for (var x = -66; x < 66; x++) ink(x, y)],
        for (final x in [-80, 79]) [for (var y = -26; y < 26; y++) ink(x, y)],
      ]) {
        expect(
          side.where((b) => b).length / side.length,
          inInclusiveRange(.3, .8),
        );
        expect(
          [
            for (var i = 1; i < side.length; i++)
              if (side[i] != side[i - 1]) i,
          ].length,
          greaterThan(8),
        );
      }
      expect(ink(0, 0), isFalse);
    },
  );

  testWidgets(
    'platform appearance follows brightness and accessibility updates',
    (tester) async {
      final dispatcher = tester.platformDispatcher;
      addTearDown(dispatcher.clearPlatformBrightnessTestValue);
      addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
      dispatcher.platformBrightnessTestValue = Brightness.light;
      late a.SystemAppearance appearance;
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Builder(
            builder: (c) {
              appearance = c.systemAppearance;
              return a.Text(appearance.brightness.name);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(appearance, a.defaultAppearance);
      dispatcher.platformBrightnessTestValue = Brightness.dark;
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(
            highContrast: true,
            disableAnimations: true,
          );
      await tester.pumpAndSettle();
      expect(appearance, (
        brightness: a.Brightness.dark,
        highContrast: true,
        reduceMotion: true,
      ));
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      dispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(appearance, a.defaultAppearance);
    },
  );
  testWidgets('short buttons respect a larger minimum target in both axes', (
    tester,
  ) async {
    const large = a.ArcaneTheme(
      'Large targets',
      columns: a.Adaptive(compact: 1),
      targetSize: 64,
      controls: a.ControlConfig(paddingX: 2),
    );
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Theme(
          data: large,
          child: a.Center(
            child: a.Button(
              label: 'X',
              size: a.ButtonSize.sm,
              onPressed: () {},
            ),
          ),
        ),
      ),
    );
    final size = tester.getSize(find.byType(FilledButton));
    expect(size.width, greaterThanOrEqualTo(64));
    expect(size.height, greaterThanOrEqualTo(64));
  });

  testWidgets(
    'keyboard focus paints a contrasting ring without moving the button',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(240, 100);
      addTearDown(tester.view.reset);
      const key = ValueKey('focus paint');
      final target = find.byType(FilledButton).first;
      final services = a.PlatformServices();
      Future<List<List<int>>> sample(Rect box) async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(key),
        );
        final image = boundary.toImageSync();
        final pixels = await tester.runAsync(
          () => image.toByteData(format: ImageByteFormat.rawRgba),
        );
        final width = image.width;
        image.dispose();
        int color(int x, int y) =>
            0xff000000 | (pixels!.getUint32((y * width + x) * 4) >> 8);
        final x = box.center.dx.floor(), y = box.center.dy.floor();
        return [
          for (final (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)])
            [
              for (int i = 0; i < 12; i++)
                color(
                  dx == 0
                      ? x
                      : dx > 0
                      ? box.left.floor() + i
                      : box.right.ceil() - 1 - i,
                  dy == 0
                      ? y
                      : dy > 0
                      ? box.top.floor() + i
                      : box.bottom.ceil() - 1 - i,
                ),
            ],
        ];
      }

      for (final preset in [
        ...a.ArcaneTheme.presets,
        theme,
        for (final scheme in a.AsciiScheme.values) ...[
          scheme.theme,
          scheme.theme.preferences(dark: true),
        ],
      ]) {
        for (final variant in [
          a.ButtonVariant.primary,
          a.ButtonVariant.outline,
        ]) {
          final name =
              '${preset.name} / ${preset.colors.background.toRadixString(16)} / ${variant.name}';
          await tester.pumpWidget(
            RepaintBoundary(
              key: key,
              child: ArcaneApp(
                services: services,
                child: a.Theme(
                  data: preset,
                  child: a.Center(
                    child: a.Row(
                      children: [
                        a.Button(
                          label: 'A',
                          variant: variant,
                          onPressed: () {},
                        ),
                        a.Button(label: 'B', onPressed: () {}),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final first = Focus.of(tester.element(find.text('A')));
          first.requestFocus();
          await tester.pumpAndSettle();
          final box = tester.getRect(target);
          final focused = await sample(box);
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          expect(first.hasFocus, isFalse, reason: name);
          expect(tester.getRect(target), box, reason: name);
          final normal = await sample(box);
          for (var edge = 0; edge < 4; edge++) {
            final changed = [
              for (var i = 0; i < 12; i++)
                if (a.contrastRatio(focused[edge][i], normal[edge][i]) >= 3) i,
            ];
            expect(
              changed.length,
              greaterThanOrEqualTo(2),
              reason: '$name edge $edge',
            );
          }
        }
      }
    },
  );
  testWidgets(
    'custom dimensions preserve editable controls, labels and semantic fills',
    (tester) async {
      await tester.pumpWidget(
        app(
          a.Collection(
            children: [
              a.Button(
                label: 'Apply',
                variant: a.ButtonVariant.success,
                onPressed: () {},
              ),
              const a.ArcaneFormField(
                children: [a.ArcaneFieldLabel('Name'), a.TextInput()],
              ),
              a.ArcaneSelect(
                label: 'Team',
                value: 'one',
                size: a.ComponentSize.lg,
                options: const [
                  a.ArcaneSelectOption(label: 'One', value: 'one'),
                ],
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.byType(FilledButton);
      final field = find.byType(TextField);
      final style = tester.widget<FilledButton>(button).style!;
      expect(tester.getSize(button).height, greaterThanOrEqualTo(56));
      expect(
        style.backgroundColor!.resolve({}),
        Color(theme.colors.roles!.success),
      );
      expect(style.textStyle!.resolve({})!.fontSize, 18);
      expect(tester.widget<TextField>(field).style!.fontSize, 18);
      expect(tester.getSize(field).height, greaterThanOrEqualTo(56));
      expect(
        tester.getTopLeft(field).dy -
            tester.getBottomLeft(find.text('Name')).dy,
        13,
      );
      final select = find.ancestor(
        of: find.byType(NativeMenu),
        matching: find.byType(InputDecorator),
      );
      expect(tester.getSize(select).height, greaterThanOrEqualTo(64));
      expect(
        tester
            .widget<InputDecorator>(select)
            .decoration
            .contentPadding!
            .horizontal,
        38,
      );
      await tester.enterText(field, 'Ava');
      expect(find.text('Ava'), findsOneWidget);
      expect(find.bySemanticsLabel('Name'), findsWidgets);
    },
  );
  testWidgets(
    'press and release use separate durations without resizing the target',
    (tester) async {
      final control = a.Button(label: 'Press', onPressed: () {});
      await tester.pumpWidget(app(control));
      final target = find.byType(FilledButton);
      final size = tester.getSize(target);
      final scale = find.descendant(
        of: target,
        matching: find.byType(AnimatedScale),
      );
      final hold = await tester.startGesture(tester.getCenter(target));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump();
      expect(tester.widget<AnimatedScale>(scale).scale, .98);
      expect(
        tester.widget<AnimatedScale>(scale).duration,
        theme.motion!.fast.duration,
      );
      expect(tester.widget<AnimatedScale>(scale).curve, Curves.easeIn);
      expect(tester.getSize(target), size);
      await hold.up();
      await tester.pumpAndSettle();
      expect(
        tester.widget<AnimatedScale>(scale).duration,
        theme.motion!.base.duration,
      );
      await tester.pumpWidget(app(control, reduced: true));
      await tester.pumpAndSettle();
      expect(scale, findsNothing);
    },
  );
  for (final mode in ['animated', 'disabled', 'reduced', 'system']) {
    testWidgets('command entrance $mode gives focus to search immediately', (
      tester,
    ) async {
      if (mode == 'system') {
        tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
      }
      await tester.pumpWidget(
        app(
          a.ArcaneCommand(
            groups: const [],
            isOpen: true,
            animate: mode != 'disabled',
          ),
          reduced: mode == 'reduced',
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      final search = find.byType(EditableText);
      expect(tester.widget<EditableText>(search).focusNode.hasFocus, isTrue);
      final overlay = find.ancestor(
        of: search,
        matching: find.byWidgetPredicate(
          (w) => w is Opacity && w.alwaysIncludeSemantics,
        ),
      );
      expect(
        tester.widget<Opacity>(overlay).opacity,
        mode == 'animated' ? 0.5 : 1,
      );
      await tester.pumpAndSettle();
      expect(tester.widget<Opacity>(overlay).opacity, 1);
    });
  }
}
