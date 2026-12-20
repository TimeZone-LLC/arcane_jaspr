import 'dart:ui' show PointerDeviceKind;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/rendering.dart'
    show RenderCustomPaint, RenderParagraph, debugOnProfilePaint;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'minimalism datum and final text fit 320 at double size in all themes',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const f.Size(320, 700);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final services = a.PlatformServices();
      for (final theme in a.ArcaneTheme.presets) {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.Theme(
              data: theme.preferences(reduceMotion: true),
              child: const a.ArcaneDirection(
                value: a.ArcaneDirectionValue.rtl,
                children: [
                  a.MinimalismDatum(
                    label: 'Delivery window',
                    value: 'October 2029',
                  ),
                  a.MinimalismReveal(
                    child: a.MinimalismText('Review ready', cursor: true),
                  ),
                  a.MinimalismOrbit(
                    children: [a.Text('Plan'), a.Text('Meet'), a.Text('Log')],
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('DELIVERY WINDOW'), findsOneWidget);
        expect(find.text('October 2029'), findsOneWidget);
        expect(find.text('Review ready'), findsOneWidget);
        expect(find.bySemanticsLabel('+'), findsNothing);
        expect(tester.takeException(), isNull);
      }
    },
  );
  testWidgets('drawing a datum rule leaves the article and labels painted', (
    tester,
  ) async {
    await tester.pumpWidget(
      ArcaneApp(
        child: a.SingleChildScrollView(
          child: a.LayoutBuilder(
            builder: (_, _) => const a.Column(
              children: [
                a.Text('Article'),
                a.MinimalismDatum(label: 'Motion', value: 'Orbit'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final previous = debugOnProfilePaint;
    var rules = 0;
    final paragraphs = <String>[];
    debugOnProfilePaint = (node) {
      if (node is RenderCustomPaint && node.size.height == 1) rules++;
      if (node is RenderParagraph) paragraphs.add(node.text.toPlainText());
    };
    try {
      for (var frame = 0; frame < 6; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    } finally {
      debugOnProfilePaint = previous;
    }
    expect(rules, 6);
    expect(paragraphs, isEmpty);
    await tester.pumpAndSettle();
  });

  testWidgets('revealing and decoding leave surrounding prose painted', (
    tester,
  ) async {
    await tester.pumpWidget(
      ArcaneApp(
        child: a.SingleChildScrollView(
          child: a.LayoutBuilder(
            builder: (_, _) => const a.Column(
              children: [
                a.Text('Static prose'),
                a.MinimalismReveal(child: a.Text('Show')),
                a.MinimalismText('Decode'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final before = tester.getCenter(find.text('Show'));
    final previous = debugOnProfilePaint;
    var repaints = 0;
    debugOnProfilePaint = (node) {
      if (node is RenderParagraph &&
          node.text.toPlainText() == 'Static prose') {
        repaints++;
      }
    };
    try {
      for (var frame = 0; frame < 6; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    } finally {
      debugOnProfilePaint = previous;
    }
    expect(tester.getCenter(find.text('Show')).dy, lessThan(before.dy));
    expect(repaints, 0);
    await tester.pumpAndSettle();
    expect(find.text('Decode'), findsOneWidget);
  });

  testWidgets('typewriter sleeps between letters and cursor blinks', (
    tester,
  ) async {
    final services = a.PlatformServices();
    Future<void> show(String label, int delay) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.Center(
            child: a.MinimalismText(
              label,
              motion: a.MinimalismTextMotion.typewriter,
              delay: Duration(milliseconds: delay),
              duration: const Duration(seconds: 1),
              cursor: true,
            ),
          ),
        ),
      );
      await tester.pump();
    }

    f.Text text() => tester.widget<f.Text>(find.byType(f.Text).first);
    await show('Old', 4000);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await show('ABC', 0);
    await tester.pump(const Duration(milliseconds: 20));
    final first = text();
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(milliseconds: 150));
    expect(text(), same(first));
    await tester.pump(const Duration(milliseconds: 400));
    expect(text(), isNot(same(first)));
    final second = text();
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(milliseconds: 460));
    final complete = text();
    expect(complete, isNot(same(second)));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(milliseconds: 180));
    expect(text(), same(complete));
    await tester.pump(const Duration(milliseconds: 120));
    expect(text(), isNot(same(complete)));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('ABC'), findsOneWidget);
    // The final build removes the rich cursor span and stops the ticker.
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('the last cursor blink preserves the wrapped specimen height', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ArcaneApp(
        child: a.Center(
          child: a.SizedBox(
            width: 65,
            child: a.Column(
              mainAxisSize: a.MainAxisSize.min,
              children: [
                a.MinimalismText(
                  'ABC',
                  style: a.TextStyle(fontSize: 20, height: 1),
                  motion: a.MinimalismTextMotion.typewriter,
                  duration: Duration(milliseconds: 300),
                  cursor: true,
                ),
                a.Text('Next'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final next = tester.getTopLeft(find.text('Next'));
    expect(tester.getSize(find.text('ABC_').last).height, 40);
    await tester.pump(const Duration(milliseconds: 350));
    final label = tester.widget<f.Text>(find.byType(f.Text).first);
    expect((label.textSpan! as f.TextSpan).children, hasLength(2));
    expect(tester.getTopLeft(find.text('Next')), next);
    await tester.pump(const Duration(milliseconds: 2400));
    expect(tester.getTopLeft(find.text('Next')), next);
    expect(find.bySemanticsLabel('ABC'), findsOneWidget);
    expect(find.bySemanticsLabel('ABC_'), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('decoded letters fade in with the stylesheet ease-out curve', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ArcaneApp(
        child: a.MinimalismText('A', duration: Duration(milliseconds: 200)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    final label = tester.widget<f.Text>(find.byType(f.Text).first);
    final letter = (label.textSpan! as f.TextSpan).children!.single;
    // At 80% of the animation, the fade from 60% to 100% is halfway through.
    expect(
      letter.style!.color!.a,
      closeTo(f.Curves.easeOut.transform(.5), .001),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('decoding reserves space and exposes only the complete label', (
    tester,
  ) async {
    const content = '👩‍🔬 e\u0301';
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: const a.Center(
          child: a.MinimalismText(content, delay: Duration(milliseconds: 100)),
        ),
      ),
    );
    await tester.pump();
    expect(find.bySemanticsLabel(content), findsOneWidget);
    final size = tester.getSize(find.byType(f.Text).first);
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('+'), findsOneWidget);
    expect(find.bySemanticsLabel(content), findsOneWidget);
    expect(find.bySemanticsLabel('+'), findsNothing);
    expect(tester.getSize(find.byType(f.Text).first), size);
    await tester.pumpAndSettle();
    expect(find.text(content), findsOneWidget);
  });
  testWidgets(
    'Tab completes a delayed reveal once and enables keyboard action',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Center(
            child: a.MinimalismReveal(
              delay: const Duration(seconds: 10),
              child: a.Button(label: 'Open', onPressed: () => taps++),
            ),
          ),
        ),
      );
      double opacity() => tester
          .widget<f.FadeTransition>(
            find
                .ancestor(
                  of: find.text('Open'),
                  matching: find.byType(f.FadeTransition),
                )
                .first,
          )
          .opacity
          .value;
      expect(opacity(), 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(opacity(), 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(taps, 1);
      f.FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(opacity(), 1);
    },
  );
  testWidgets('orbit and reveal retain their content between frames', (
    tester,
  ) async {
    var orbitBuilds = 0, revealBuilds = 0, taps = 0;
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Column(
          children: [
            a.SizedBox(
              width: 320,
              height: 320,
              child: a.MinimalismOrbit(
                duration: const Duration(seconds: 2),
                children: [
                  a.Builder(
                    builder: (_) {
                      orbitBuilds++;
                      return a.Button(label: 'Go', onPressed: () => taps++);
                    },
                  ),
                ],
              ),
            ),
            a.MinimalismReveal(
              child: a.Builder(
                builder: (_) {
                  revealBuilds++;
                  return const a.Text('Ready');
                },
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    final builds = (orbitBuilds, revealBuilds);
    final button = find.text('Go');
    final initial = tester.getCenter(button);
    final label = tester.getCenter(find.text('Ready'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect((orbitBuilds, revealBuilds), builds);
    // After 500ms the button has travelled a quarter turn, radius 320 * .32.
    final distance = (tester.getCenter(button) - initial).distance;
    expect(distance, closeTo(144.815, .01));
    expect(tester.getCenter(find.text('Ready')).dy, lessThan(label.dy));
    await tester.tap(button);
    expect(taps, 1);
  });
  testWidgets(
    'orbit freezes on mouse and keyboard focus and resumes without a time jump',
    (tester) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Center(
            child: a.SizedBox(
              width: 320,
              height: 320,
              child: a.MinimalismOrbit(
                duration: const Duration(seconds: 4),
                children: [a.Button(label: 'Go', onPressed: () {})],
              ),
            ),
          ),
        ),
      );
      final go = find.text('Go');
      f.Offset position() => tester.getCenter(go);
      await tester.pump();
      final origin = position();
      await tester.pump(const Duration(milliseconds: 500));
      expect(position(), isNot(origin));
      final pointer = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await pointer.addPointer(location: const f.Offset(1, 1));
      addTearDown(pointer.removePointer);
      await pointer.moveTo(position());
      await tester.pump();
      final stop = position();
      await tester.pump(const Duration(seconds: 2));
      expect(position(), stop);
      await pointer.moveTo(const f.Offset(1, 1));
      await tester.pump();
      await tester.pump();
      expect(position(), stop);
      await tester.pump(const Duration(milliseconds: 200));
      expect(position(), isNot(stop));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focused = position();
      await tester.pump(const Duration(seconds: 1));
      expect(position(), focused);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('offscreen reveal waits for the viewport then stays visible', (
    tester,
  ) async {
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: const a.SingleChildScrollView(
          child: a.Column(
            children: [
              a.SizedBox(height: 800),
              a.MinimalismReveal(child: a.Text('Finish')),
              a.SizedBox(height: 200),
            ],
          ),
        ),
      ),
    );
    final text = find.text('Finish');
    double opacity() => tester
        .widget<f.FadeTransition>(
          find
              .ancestor(of: text, matching: find.byType(f.FadeTransition))
              .first,
        )
        .opacity
        .value;
    await tester.pump(const Duration(seconds: 2));
    expect(opacity(), 0);
    await tester.ensureVisible(text);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(opacity(), 1);
    await tester.drag(find.byType(f.Scrollable).first, const f.Offset(0, 700));
    await tester.pumpAndSettle();
    await tester.ensureVisible(text);
    await tester.pump();
    expect(opacity(), 1);
  });
}
