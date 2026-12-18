import 'dart:ui' show ImageByteFormat, PointerDeviceKind;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Android drawer and page scroll without Material stretch or glow',
    (tester) async {
      for (final theme in a.ArcaneTheme.presets) {
        final actions = <String>[];
        await tester.pumpWidget(
          ArcaneApp(
            child: a.Theme(
              data: theme,
              child: a.Column(
                children: [
                  const a.ArcaneScrollArea(
                    height: 200,
                    child: a.SizedBox(height: 1200),
                  ),
                  a.ArcaneDrawer.left(
                    isOpen: true,
                    showCloseButton: false,
                    child: a.Collection(
                      children: [
                        a.Button(
                          label: 'Open',
                          onPressed: () => actions.add('open'),
                        ),
                        const a.SizedBox(height: 1200),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final button = find.text('Open');
        final scroll = Scrollable.of(tester.element(button)).position;
        expect(scroll.maxScrollExtent, isPositive);
        expect(
          find.byType(StretchingOverscrollIndicator),
          findsNothing,
          reason: theme.name,
        );
        expect(
          find.byType(GlowingOverscrollIndicator),
          findsNothing,
          reason: theme.name,
        );
        expect(Focus.of(tester.element(button)).hasFocus, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(actions, ['open']);
        await tester.drag(button, const Offset(0, -120));
        await tester.pumpAndSettle();
        expect(scroll.pixels, isPositive);
        expect(actions, ['open']);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  for (final reduced in [false, true]) {
    testWidgets('Custom ghost card feedback (reduced motion: $reduced)', (
      tester,
    ) async {
      int taps = 0;
      int builds = 0;
      a.Widget face(String label) => a.Container(
        width: 180,
        height: 48,
        alignment: a.Alignment.centerLeft,
        child: a.Text(label),
      );
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: a.ArcaneTheme.neuComic.preferences(reduceMotion: reduced),
            child: a.Center(
              child: a.Card(
                variant: a.CardVariant.ghost,
                padding: a.EdgeInsets.zero,
                border: false,
                onTap: () => taps++,
                restingOffset: 2,
                feedbackOffset: -4,
                feedbackChild: () {
                  builds++;
                  return face('Active');
                },
                child: face('Rest'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(builds, 0);
      final target = find.byType(InkWell);
      final bounds = tester.getRect(target);
      final rest = tester.getTopLeft(find.text('Rest'));
      final delta = reduced ? Offset.zero : const Offset(-6, -6);
      Future<void> expectActive() async {
        await tester.pumpAndSettle();
        expect(find.text('Rest'), findsNothing);
        expect(tester.getTopLeft(find.text('Active')), rest + delta);
        expect(tester.getRect(target), bounds);
      }

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(bounds.center);
      await expectActive();
      await mouse.down(bounds.center);
      await expectActive();
      await mouse.up();
      await expectActive();
      await mouse.removePointer();
      await tester.pumpAndSettle();
      expect(find.text('Rest'), findsOneWidget);
      final finger = await tester.startGesture(bounds.center);
      await expectActive();
      await finger.cancel();
      await tester.pumpAndSettle();
      expect(find.text('Rest'), findsOneWidget);
      expect(taps, 1);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final paint = find
          .descendant(of: target, matching: find.byType(CustomPaint))
          .first;
      expect(tester.widget<CustomPaint>(paint).foregroundPainter, isNotNull);
      expect(find.text('Rest'), findsOneWidget);
    });
  }

  for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
    for (final reduced in [false, true]) {
      testWidgets(
        'NeuComic ${kind.name} navigation hold preserves primary feedback '
        '(reduced motion: $reduced)',
        (tester) async {
          final taps = <String>[];
          await tester.pumpWidget(
            ArcaneApp(
              child: a.Theme(
                data: a.ArcaneTheme.neuComic.preferences(reduceMotion: reduced),
                child: a.Column(
                  children: [
                    a.Card(
                      variant: a.CardVariant.ghost,
                      padding: a.EdgeInsets.zero,
                      border: false,
                      onTap: () => taps.add('Documentation'),
                      child: const a.Container(
                        width: 180,
                        height: 48,
                        alignment: a.Alignment.center,
                        child: a.Text('Documentation'),
                      ),
                    ),
                    a.Button(
                      label: 'Primary',
                      variant: a.ButtonVariant.primary,
                      onPressed: () => taps.add('Primary'),
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          for (final label in ['Documentation', 'Primary']) {
            final text = find.text(label);
            final target = find
                .ancestor(of: text, matching: find.byType(InkWell))
                .first;
            final bounds = tester.getRect(target);
            final rest = tester.getRect(text);
            final delta = reduced
                ? Offset.zero
                : label == 'Documentation'
                ? const Offset(2, 2)
                : const Offset(3, 3);
            // Both release and cancellation must restore the resting position.
            for (final cancel in [false, true]) {
              final pointer = await tester.startGesture(
                bounds.center,
                kind: kind,
              );
              await tester.pumpAndSettle();
              expect(tester.getRect(text), rest.shift(delta));
              await tester.pump(const Duration(seconds: 1));
              expect(tester.getRect(text), rest.shift(delta));
              expect(tester.getRect(target), bounds);
              expect(taps, isEmpty);
              if (cancel) {
                await pointer.cancel();
              } else {
                await pointer.up();
              }
              await pointer.removePointer();
              await tester.pumpAndSettle();
              expect(tester.getRect(text), rest);
              expect(taps, cancel ? isEmpty : [label]);
              taps.clear();
            }
          }
        },
      );
    }
  }

  for (final theme in [a.ArcaneTheme.neubrutalism, a.ArcaneTheme.neuComic]) {
    testWidgets('${theme.name} toolbar hover leaves its gutter unpainted', (
      tester,
    ) async {
      const key = Key('toolbar');
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ArcaneApp(
            child: a.Theme(
              data: theme,
              child: a.Center(
                child: a.Card(
                  variant: a.CardVariant.ghost,
                  border: false,
                  borderRadius: 0,
                  padding: a.EdgeInsets.zero,
                  onTap: () {},
                  child: const a.Container(
                    width: 280,
                    height: 68,
                    alignment: a.Alignment.centerLeft,
                    child: a.Container(
                      width: 180,
                      height: 40,
                      color: a.Color(0xffffd23f),
                      alignment: a.Alignment.center,
                      child: a.Text('ArcaneJaspr'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final title = find.text('ArcaneJaspr');
      final target = find
          .ancestor(of: title, matching: find.byType(InkWell))
          .first;
      final bounds = tester.getRect(target);
      final rest = tester.getRect(title);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(key),
      );
      // Sample from the edge toward the middle of the transparent area.
      Future<List<int>> gutter() async {
        await tester.pumpAndSettle();
        return (await tester.runAsync(() async {
          final image = await boundary.toImage();
          try {
            final bytes = (await image.toByteData(
              format: ImageByteFormat.rawRgba,
            ))!;
            final end =
                bounds.center.dy.floor() * image.width + bounds.right.floor();
            return [
              for (var x = 1; x <= 12; x++) bytes.getUint32((end - x) * 4),
            ];
          } finally {
            image.dispose();
          }
        }))!;
      }

      final idle = await gutter();
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(bounds.center);
      expect(await gutter(), idle);
      expect(tester.getRect(title), rest.shift(const Offset(-1, -1)));
      await mouse.down(bounds.center);
      expect(await gutter(), idle);
      expect(tester.getRect(title), rest.shift(const Offset(2, 2)));
      expect(tester.getRect(target), bounds);
      await mouse.up();
      await mouse.removePointer();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      expect(
        await gutter(),
        isNot(idle),
        reason: 'keyboard focus stays visible',
      );
    });
  }

  for (final theme in a.ArcaneTheme.presets) {
    testWidgets(
      '${theme.name} controls paint hover, hold and focus without ink',
      (tester) async {
        const key = Key('controls');
        final log = <String>[];
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(280, 220);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: ArcaneApp(
              child: a.Theme(
                data: theme,
                child: a.Column(
                  children: [
                    a.Button(label: 'Press', onPressed: () => log.add('Press')),
                    a.Card(
                      variant: a.CardVariant.ghost,
                      padding: a.EdgeInsets.zero,
                      onTap: () => log.add('Card'),
                      child: const a.Container(
                        width: 112,
                        height: 48,
                        alignment: a.Alignment.center,
                        color: a.Color(0xff987654),
                        child: a.Text('Card'),
                      ),
                    ),
                    const a.Button(label: 'Disabled', disabled: true),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(key),
        );
        Future<Uint8List> pixels() async {
          await tester.pumpAndSettle();
          return (await tester.runAsync(() async {
            final image = await boundary.toImage();
            try {
              final bytes = await image.toByteData(
                format: ImageByteFormat.rawRgba,
              );
              return Uint8List.sublistView(bytes!);
            } finally {
              image.dispose();
            }
          }))!;
        }

        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: const Offset(260, 210));
        for (final label in ['Press', 'Card']) {
          final control = find
              .ancestor(of: find.text(label), matching: find.byType(InkWell))
              .first;
          final ink = tester.widget<InkWell>(control);
          expect(ink.splashFactory, NoSplash.splashFactory);
          expect(ink.enableFeedback, isFalse);
          expect(ink.onLongPress, isNull);
          expect(
            ink.overlayColor!.resolve({WidgetState.pressed}),
            Colors.transparent,
          );
          final bounds = tester.getRect(control);
          final idle = await pixels();
          await mouse.moveTo(bounds.center);
          final hover = await pixels();
          expect(listEquals(hover, idle), isFalse, reason: '$label hover');
          await mouse.down(bounds.center);
          await tester.pump(const Duration(milliseconds: 150));
          final held = await pixels();
          expect(listEquals(held, hover), isFalse, reason: '$label press');
          if (label == 'Card') {
            // Sample the opaque background between the edge and text.
            final at =
                (bounds.center.dy.floor() * 280 + bounds.left.floor() + 12) * 4;
            final opacity = switch (theme.surfaceStyle) {
              a.SurfaceStyle.outlined => .9,
              a.SurfaceStyle.glow => .88,
              _ => null,
            };
            for (var channel = 0; channel < 3; channel++) {
              final value = idle[at + channel];
              if (theme.surfaceStyle == a.SurfaceStyle.plain) {
                expect(held[at + channel], closeTo(value * .92, 1));
              } else if (opacity != null) {
                final background = idle[at + channel - 16 * 4];
                expect(
                  held[at + channel],
                  closeTo(value * opacity + background * (1 - opacity), 2),
                );
              }
            }
          }
          await tester.pump(const Duration(seconds: 1));
          expect(
            listEquals(await pixels(), held),
            isTrue,
            reason: '$label hold',
          );
          expect(tester.getRect(control), bounds);
          expect(log, isEmpty);
          await mouse.up();
          await tester.pumpAndSettle();
          expect(log.removeLast(), label);
          await mouse.moveTo(const Offset(260, 210));
          await tester.pumpAndSettle();
        }
        await mouse.removePointer();
        final rest = await pixels();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        expect(
          listEquals(await pixels(), rest),
          isFalse,
          reason: 'keyboard focus',
        );
      },
    );
  }

  testWidgets(
    'holding a tooltip button keeps its tap and explicit holds still fire',
    (tester) async {
      final log = <String>[];
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Column(
            children: [
              a.Tooltip(
                message: 'Extra information',
                child: a.Button(label: 'Open', onPressed: () => log.add('tap')),
              ),
              a.OnGesture.longPress(
                action: () => log.add('hold'),
                child: const a.Text('Hold'),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final touch = await tester.startGesture(
        tester.getCenter(find.text('Open')),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Extra information'), findsNothing);
      expect(log, isEmpty);
      await touch.up();
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Hold'));
      expect(log, ['tap', 'hold']);
    },
  );
}
