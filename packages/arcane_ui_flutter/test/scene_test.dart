import 'dart:typed_data';
import 'dart:ui' show FrameTiming, ImageByteFormat, PointerDeviceKind;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/scene.dart'
    show NativeFrame, NativeScene, SceneSampling;
import 'package:flutter/material.dart' as f;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';

class _PaintCount extends a.AsciiFieldController {
  int paints = 0;
  late a.AsciiGrid grid;
  @override
  void attach(a.AsciiGrid grid) {
    super.attach(grid);
    this.grid = grid;
    paints++;
  }
}

FrameTiming _timing(int buildUs, int rasterUs, {int frame = -1}) => FrameTiming(
  frameNumber: frame,
  vsyncStart: 0,
  buildStart: 0,
  buildFinish: buildUs,
  rasterStart: buildUs,
  rasterFinish: buildUs + rasterUs,
  rasterFinishWallTime: buildUs + rasterUs,
);

void main() {
  for (final effect in [a.AsciiEffect.nebula, a.AsciiEffect.terrain]) {
    testWidgets(
      'mobile ${effect.name} batches atlas growth without dropping cells or frames',
      (tester) async {
        const size = f.Size(360, 420);
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = size * 3;
        addTearDown(tester.view.reset);
        final controller = _PaintCount();
        await tester.pumpWidget(
          f.MediaQuery.fromView(
            view: tester.view,
            child: NativeScene(
              a.AsciiField(
                effect: effect,
                controller: controller,
                child: const a.SizedBox(),
                height: size.height,
              ),
              (enabled: true, intensity: 1),
            ),
          ),
        );
        final painter = tester
            .widget<f.CustomPaint>(find.byType(f.CustomPaint))
            .painter!;
        final atlases = Set<Object>.identity();
        final distinct = <String>{};
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          final canvas = TestRecordingCanvas();
          painter.paint(canvas, size);
          final draw = canvas.invocations
              .singleWhere(
                (call) => call.invocation.memberName == #drawRawAtlas,
              )
              .invocation
              .positionalArguments;
          atlases.add(draw.first as Object);
          final cells = controller.capture();
          distinct.add(cells);
          expect(
            (draw[1] as Float32List).length ~/ 4,
            cells.codeUnits.where((code) => code != 32 && code != 10).length,
          );
        }
        // Directly count image identities instead of timing a busy CI host.
        expect(atlases.length, inInclusiveRange(1, 2));
        expect(distinct.length, greaterThan(55));
        await tester.pumpWidget(const f.SizedBox.shrink());
      },
      variant: const TargetPlatformVariant({
        f.TargetPlatform.android,
        f.TargetPlatform.iOS,
      }),
    );
  }
  testWidgets('empty scenes idle until density returns', (tester) async {
    final controller = _PaintCount();
    Future<void> show(double density) async {
      await tester.pumpWidget(
        f.MediaQuery.fromView(
          view: tester.view,
          child: NativeScene(
            a.AsciiField(
              controller: controller,
              density: density,
              fitGrid: true,
            ),
            (enabled: true, intensity: 1),
          ),
        ),
      );
      await tester.pump();
    }

    await show(1);
    expect(controller.capture().trim(), isNotEmpty);
    await show(0);
    final idle = controller.paints;
    expect(controller.capture().trim(), isEmpty);
    final finger = await tester.startGesture(const f.Offset(160, 120));
    await tester.pump(const Duration(milliseconds: 100));
    await finger.up();
    await tester.pump(const Duration(milliseconds: 100));
    expect(controller.paints, idle);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await show(1);
    final active = controller.paints;
    expect(controller.capture().trim(), isNotEmpty);
    await tester.pump(const Duration(milliseconds: 50));
    expect(controller.paints, active + 1);
    await tester.pumpWidget(const f.SizedBox.shrink());
  });

  for (final hz in [60, 90, 120]) {
    testWidgets('fitted scene sleeps between 20 Hz samples at $hz Hz', (
      tester,
    ) async {
      tester.view.display.refreshRate = hz.toDouble();
      addTearDown(tester.view.display.resetRefreshRate);
      final controller = _PaintCount();
      await tester.pumpWidget(
        f.MediaQuery.fromView(
          view: tester.view,
          child: NativeScene(
            a.AsciiField(controller: controller, fitGrid: true, speed: .1),
            (enabled: true, intensity: .1),
          ),
        ),
      );
      await tester.pump();
      final start = controller.paints;
      final refresh = Duration(microseconds: (1000000 / hz).round());
      for (var i = 0; i < hz; i++) {
        await tester.pump(refresh);
        expect(tester.binding.hasScheduledFrame, isFalse);
      }
      expect(controller.paints - start, 20);
      // Even at minimum speed and intensity, the phase tracks visible time.
      final (cols, rows) = a.AsciiField.backdropGrid(800, 600, 1);
      final expected = a.AsciiGrid(cols, rows, seed: 451);
      expected.layers(a.AsciiEffect.nebula, .1);
      expect(controller.capture(), expected.text);

      final before = controller.paints;
      final finger = await tester.startGesture(const f.Offset(360, 120));
      await tester.pump();
      expect(controller.paints, before + 1);
      await finger.cancel();
      await tester.pump();
      expect(controller.paints, before + 2);
      await tester.pumpWidget(const f.SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  }

  testWidgets(
    'fitted grids keep the original 3500-cell limit under frame pressure',
    (tester) async {
      tester.view.display.refreshRate = 120;
      addTearDown(tester.view.display.resetRefreshRate);
      for (final (size, canShrink) in const [
        (f.Size(375, 448), false), // Mobile hero.
        (f.Size(420, 500), false), // 70 × 50.
        (f.Size(426, 500), true), // 71 × 50.
      ]) {
        final controller = _PaintCount();
        await tester.pumpWidget(
          f.MediaQuery.fromView(
            view: tester.view,
            child: f.Center(
              child: f.SizedBox.fromSize(
                size: size,
                child: NativeScene(
                  a.AsciiField(
                    controller: controller,
                    fitGrid: true,
                    child: size.height == 448 ? const a.SizedBox() : null,
                  ),
                  (enabled: true, intensity: 1),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        final full = controller.grid;
        final cells = a.AsciiField.backdropGrid(size.width, size.height, 1);
        expect((full.width, full.height), cells);
        var frame = tester.platformDispatcher.frameData.frameNumber;
        Future<void> report(int count, int rasterUs) async {
          tester.platformDispatcher.onReportTimings!([
            for (var i = 0; i < count; i++)
              _timing(1000, rasterUs, frame: ++frame),
          ]);
          final paints = controller.paints;
          await tester.pump(const Duration(milliseconds: 50));
          expect(controller.paints, paints + 1);
        }

        // Slow frames arrive while the scene is asleep between samples.
        await report(4, 12000);
        final lighter = controller.grid;
        await report(1, 12000);
        if (canShrink) {
          expect(lighter.width, lessThan(full.width));
          expect(controller.grid.width, lessThan(lighter.width));
        } else {
          expect(lighter, same(full));
          expect(controller.grid, same(full));
        }
        await report(90, 1000);
        expect((controller.grid.width, controller.grid.height), cells);
        if (!canShrink) expect(controller.grid, same(full));
        await tester.pumpWidget(const f.SizedBox.shrink());
      }
    },
  );

  testWidgets(
    'scrolling over a fitted scene keeps the sample clock in charge',
    (tester) async {
      tester.view.display.refreshRate = 120;
      addTearDown(tester.view.display.resetRefreshRate);
      final controller = _PaintCount();
      await tester.pumpWidget(
        f.MaterialApp(
          home: f.SingleChildScrollView(
            child: f.Column(
              children: [
                NativeScene(
                  a.AsciiField(
                    controller: controller,
                    fitGrid: true,
                    height: 448,
                    child: const a.SizedBox(),
                  ),
                  (enabled: true, intensity: 1),
                ),
                const f.SizedBox(height: 900),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      const frame = Duration(microseconds: 8333);
      final finger = await tester.startGesture(const f.Offset(72, 380));
      await tester.pump(frame);
      final touch = controller.paints;
      await finger.moveBy(const f.Offset(40, 0));
      await tester.pump(frame);
      expect(controller.paints, touch + 1, reason: 'direct brush input');
      await finger.moveBy(const f.Offset(0, -40));
      await tester.pump(frame);
      await finger.moveBy(const f.Offset(0, -20));
      await tester.pump(frame);
      final scroll = f.Scrollable.of(tester.element(find.byType(NativeScene)));
      expect(scroll.position.pixels, isPositive);
      final before = controller.paints;
      for (var i = 0; i < 36; i++) {
        await finger.moveBy(const f.Offset(0, -4));
        await tester.pump(frame);
      }
      // At 120 Hz the drag delivers 36 moves but the 20 Hz scene needs
      // only six new samples in 300 ms.
      expect(controller.paints - before, 6);
      await finger.up();
      await tester.pumpWidget(const f.SizedBox.shrink());
    },
    variant: const TargetPlatformVariant({
      f.TargetPlatform.android,
      f.TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'static scenes retain pixels across label changes and ignore disabled brushes',
    (tester) async {
      final services = a.PlatformServices();
      final first = _PaintCount();
      final second = _PaintCount();
      Future<void> render(
        String label,
        _PaintCount controller, {
        double strength = 0,
        int seed = 42,
      }) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.AsciiField(
              controller: controller,
              speed: 0,
              strength: strength,
              seed: seed,
              label: label,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await render('First', first);
      final count = first.paints;
      final grid = first.capture();
      expect(count, greaterThan(0));
      expect(grid.trim(), isNotEmpty);
      await render('Renamed', first);
      expect(find.bySemanticsLabel('Renamed'), findsOneWidget);
      expect(first.paints, count);
      final pointer = await tester.startGesture(const f.Offset(360, 100));
      await tester.pump();
      expect(first.paints, count);
      await render('Renamed', first, strength: 1);
      expect(first.capture(), isNot(grid));
      await pointer.cancel();
      await tester.pump();
      expect(first.capture(), grid);
      await render('Renamed', second, strength: 1);
      expect(first.capture(), isEmpty);
      expect(second.capture(), grid);
      await render('Renamed', second, strength: 1, seed: 5);
      expect(second.capture(), isNot(grid));
    },
  );

  testWidgets('the brush follows the pointer over text and live controls', (
    tester,
  ) async {
    final controller = a.AsciiFieldController();
    var taps = 0;
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Center(
          child: a.SizedBox(
            width: 360,
            child: a.AsciiField(
              controller: controller,
              label: 'Night sky',
              speed: 0,
              child: a.Column(
                mainAxisSize: a.MainAxisSize.min,
                children: [
                  const a.Text('A universe made of characters.'),
                  const a.SizedBox(height: 60),
                  a.AsciiButton(
                    appearance: a.AsciiAction.compactHero,
                    label: 'Components',
                    onPressed: () => taps++,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Night sky'), findsOneWidget);
    expect(find.bySemanticsLabel('Components'), findsOneWidget);
    final heading = tester.getCenter(
      find.text('A universe made of characters.'),
    );
    final button = tester.getCenter(find.text('Components'));
    final resting = controller.capture();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer();
    await mouse.moveTo(heading);
    await tester.pump();
    final overHeading = controller.capture();
    expect(overHeading, isNot(resting));
    await mouse.moveTo(button);
    await tester.pump();
    final overButton = controller.capture();
    expect(overButton, isNot(resting));
    expect(overButton, isNot(overHeading));
    await mouse.down(button);
    await mouse.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(controller.capture(), overButton);
    await mouse.moveTo(f.Offset.zero);
    await tester.pump();
    expect(controller.capture(), resting);
    await mouse.down(heading);
    await mouse.moveTo(f.Offset.zero);
    await mouse.up();
    await tester.pump();
    expect(controller.capture(), resting);
    await mouse.removePointer();

    final touch = await tester.startGesture(button);
    await tester.pump();
    expect(controller.capture(), overButton);
    await touch.moveTo(heading);
    await tester.pump();
    expect(controller.capture(), overHeading);
    await touch.cancel();
    await tester.pump();
    expect(controller.capture(), resting);
    expect(taps, 1);
    await tester.tapAt(button);
    await tester.pumpAndSettle();
    expect(taps, 2);
    expect(controller.capture(), resting);
  });

  testWidgets('a paused scene repaints when only fitGrid changes', (
    tester,
  ) async {
    final controller = a.AsciiFieldController();
    Future<String> render(bool fit) async {
      await tester.pumpWidget(
        f.MediaQuery.fromView(
          view: tester.view,
          child: f.Center(
            child: f.SizedBox(
              width: 360,
              height: 240,
              child: NativeScene(
                a.AsciiField(controller: controller, fitGrid: fit),
                (enabled: false, intensity: 1),
              ),
            ),
          ),
        ),
      );
      return controller.capture();
    }

    final initial = await render(false);
    expect(initial.split('\n'), hasLength(20));
    expect((await render(true)).split('\n'), hasLength(24));
    expect(await render(false), initial);
  });

  for (final reduced in [false, true]) {
    testWidgets(
      '${reduced ? 'reduced motion' : 'pause'} keeps only the standalone brush active',
      (tester) async {
        final controller = a.AsciiFieldController();
        for (final backdrop in [false, true]) {
          await tester.pumpWidget(
            f.MediaQuery(
              data: f.MediaQueryData(disableAnimations: reduced),
              child: NativeScene(
                a.AsciiField(
                  controller: controller,
                  fitGrid: true,
                  child: backdrop ? const a.SizedBox() : null,
                ),
                (enabled: reduced, intensity: 1),
              ),
            ),
          );
          final initial = controller.capture();
          expect(initial.trim(), isNotEmpty);
          final pointer = await tester.startGesture(const f.Offset(160, 150));
          await tester.pump();
          expect(
            controller.capture(),
            backdrop ? equals(initial) : isNot(initial),
          );
          await pointer.up();
          await tester.pump();
          expect(controller.capture(), initial);
        }
      },
    );
  }

  testWidgets('switching palettes repaints the same cells as a new field', (
    tester,
  ) async {
    final services = a.PlatformServices();
    final controller = a.AsciiFieldController();
    final key = f.GlobalKey();
    Future<Uint8List> sample(
      a.AsciiPalette palette, {
      bool fresh = false,
      int seed = 451,
    }) async {
      await tester.pumpWidget(
        f.RepaintBoundary(
          key: key,
          child: ArcaneApp(
            key: fresh ? f.UniqueKey() : null,
            services: services,
            child: a.Center(
              child: a.SizedBox(
                width: 240,
                child: a.AsciiField(
                  controller: controller,
                  speed: 0,
                  height: 120,
                  seed: seed,
                  palette: palette,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(key),
      );
      final image = boundary.toImageSync();
      try {
        final bytes = await tester.runAsync(
          () => image.toByteData(format: ImageByteFormat.rawRgba),
        );
        return bytes!.buffer.asUint8List();
      } finally {
        image.dispose();
      }
    }

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const f.Size(240, 120);
    addTearDown(tester.view.reset);
    final first = await sample(a.AsciiPalette.deepSpace);
    final grid = controller.capture();
    expect(grid.trim(), isNotEmpty);
    final switched = await sample(a.AsciiPalette.amberLight);
    expect(controller.capture(), grid);
    expect(switched, isNot(orderedEquals(first)));
    final fresh = await sample(a.AsciiPalette.amberLight, fresh: true);
    expect(switched, orderedEquals(fresh));

    // Changing the seed discovers new glyphs. Extending the atlas must
    // preserve existing texels even when prior textures are disposed.
    final grown = await sample(a.AsciiPalette.amberLight, seed: 104);
    expect(grown, isNot(orderedEquals(fresh)));
    final rebuilt = await sample(
      a.AsciiPalette.amberLight,
      seed: 104,
      fresh: true,
    );
    expect(grown, orderedEquals(rebuilt));

    // Moving the same field to a denser display changes its tile bounds.
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const f.Size(720, 360);
    final scaled = await sample(a.AsciiPalette.amberLight, seed: 104);
    final freshScaled = await sample(
      a.AsciiPalette.amberLight,
      seed: 104,
      fresh: true,
    );
    expect(scaled, orderedEquals(freshScaled));
  });

  testWidgets(
    'dotted ASCII frame mirrors its motif behind interactive content',
    (tester) async {
      const art = '⠙⠷⣄⡀';
      var pressed = false;
      await tester.pumpWidget(
        ArcaneApp(
          child: a.AsciiFrame(
            horizontalPadding: 0,
            style: a.AsciiFrameStyle.dotted,
            motif: art,
            child: a.Center(
              child: a.Button(label: 'Run', onPressed: () => pressed = true),
            ),
          ),
        ),
      );
      expect(find.text(art), findsNWidgets(2));
      final rotations = tester.widgetList<f.RotatedBox>(
        find.ancestor(of: find.text(art), matching: find.byType(f.RotatedBox)),
      );
      expect(
        rotations.map((turn) => turn.quarterTurns),
        unorderedEquals([0, 2]),
      );
      expect(find.text('╮'), findsOneWidget);
      expect(find.text('╯'), findsOneWidget);
      await tester.tap(find.text('Run'));
      expect(pressed, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('dotted rail steps once per second and sleeps out of view', (
    tester,
  ) async {
    Future<void> show({
      bool visible = true,
      bool enabled = true,
      bool reduced = false,
      double intensity = 1,
    }) async {
      await tester.pumpWidget(
        f.Directionality(
          textDirection: f.TextDirection.ltr,
          child: f.MediaQuery(
            data: f.MediaQueryData(disableAnimations: reduced),
            child: f.Transform.translate(
              offset: f.Offset(visible ? 0 : 1000, 0),
              child: NativeFrame(
                const a.AsciiFrame(
                  style: a.AsciiFrameStyle.dotted,
                  child: a.SizedBox(),
                ),
                a.ArcaneTheme.ascii,
                (enabled: enabled, intensity: intensity),
                const f.SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    double top() => tester.getTopLeft(find.text('✦')).dy;
    // Each corner takes one 16px line, and the star occupies another.
    const start = 16 + (600 - 32) * .28;
    const end = 600 - 32;
    const step = (end - start) / 16;
    await show();
    expect(top(), closeTo(start, .01));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(milliseconds: 999));
    expect(top(), closeTo(start, .01));
    await tester.pump(const Duration(milliseconds: 1));
    expect(top(), closeTo(start + step, .01));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(seconds: 15));
    expect(top(), closeTo(end, .01));
    await tester.pump(const Duration(milliseconds: 500));
    expect(top(), closeTo(end - step, .01));
    await tester.pump(const Duration(milliseconds: 500));
    expect(top(), closeTo(end - step, .01));

    await show(visible: false);
    await tester.pump(const Duration(seconds: 4));
    await show();
    expect(top(), closeTo(end - step, .01));
    await show(enabled: false);
    await tester.pump(const Duration(seconds: 2));
    expect(top(), closeTo(start, .01));
    await show(reduced: true);
    await tester.pump(const Duration(seconds: 2));
    expect(top(), closeTo(start, .01));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await show(intensity: .5);
    await tester.pump(const Duration(seconds: 1));
    expect(top(), closeTo(start, .01));
    await tester.pump(const Duration(seconds: 1));
    expect(top(), closeTo(start + step, .01));
    await tester.pumpWidget(const f.SizedBox.shrink());
  });

  testWidgets('ASCII corner frames use rounded 16px cells', (tester) async {
    await tester.pumpWidget(
      const ArcaneApp(
        child: a.AsciiFrame(
          style: a.AsciiFrameStyle.corners,
          child: a.SizedBox(width: 240, height: 120),
        ),
      ),
    );
    for (final glyph in ['╭', '╮', '╰', '╯']) {
      expect(tester.widget<f.Text>(find.text(glyph)).style!.fontSize, 16);
    }
  });

  testWidgets('frame motifs alternate only with motion enabled', (
    tester,
  ) async {
    const frame = a.AsciiFrame(
      motif: 'dot',
      alternateMotif: 'star',
      child: a.SizedBox(width: 240, height: 240),
    );
    await tester.pumpWidget(const ArcaneApp(child: frame));
    await tester.pump();
    final dot = tester.getCenter(find.text('dot'));
    final star = tester.getCenter(find.text('star'));
    expect(dot.dx, lessThan(star.dx));
    await tester.pump(const Duration(milliseconds: 2600));
    expect(tester.getCenter(find.text('dot')).dx, greaterThan(star.dx - 16));
    await tester.pumpWidget(
      const ArcaneApp(child: a.AsciiMotionScope(enabled: false, child: frame)),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('dot'), findsNWidgets(2));
    expect(find.text('star'), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('ASCII art and its frame use the same fixed-width face', (
    tester,
  ) async {
    const art = '⠄ ⣀█✦';
    const frame = a.AsciiFrame(child: a.AsciiArt(art));
    await tester.pumpWidget(const ArcaneApp(child: frame));
    for (final run in [art, ...frame.corners]) {
      final style = tester.widget<f.Text>(find.text(run)).style!;
      expect(style.fontFamily, 'ArcaneMono');
      expect(style.fontFamilyFallback?.last, 'monospace');
    }
  });

  testWidgets(
    'equivalent ASCII images retain their rich text across rebuilds',
    (tester) async {
      final source = a.AsciiRaster(
        2,
        1,
        Uint8List.fromList([255, 255, 255, 255, 32, 32, 32, 255]),
      );
      final services = a.PlatformServices();
      Future<f.Text> sample(
        String label, {
        bool invert = false,
        a.AsciiPalette palette = a.AsciiPalette.deepSpace,
      }) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.AsciiImage(
              source.convert(columns: 2, invert: invert),
              label: label,
              palette: palette,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel(label), findsOneWidget);
        return tester.widget<f.Text>(
          find.byWidgetPredicate((w) => w is f.Text && w.textSpan != null),
        );
      }

      final first = await sample('Initial');
      expect(await sample('Renamed'), same(first));
      final switched = await sample(
        'Orange',
        palette: a.AsciiPalette.amberLight,
      );
      expect(switched, isNot(same(first)));
      final inverted = await sample(
        'Inverted',
        invert: true,
        palette: a.AsciiPalette.amberLight,
      );
      expect(
        inverted.textSpan!.toPlainText(),
        isNot(switched.textSpan!.toPlainText()),
      );
    },
  );

  testWidgets('ASCII decode sleeps between steps and retimes a pending step', (
    tester,
  ) async {
    const label = 'A universe made of characters.';
    final services = a.PlatformServices();
    Future<void> show(double intensity) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.AsciiMotionScope(
            intensity: intensity,
            child: const a.AsciiText(label),
          ),
        ),
      );
      await tester.pump();
    }

    await show(.1);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(label), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);

    // 300 ms at 10% leaves 70 ms to the first character change.
    await show(1);
    await tester.pump(const Duration(milliseconds: 69));
    expect(find.text(label), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text(a.decodeAscii(label, 1)), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(milliseconds: 230));
    expect(find.text(a.decodeAscii(label, 3)), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 670));
    expect(find.text(label), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets(
    'clipped text starts revealing on entry and leaves no active ticker',
    (tester) async {
      const label = 'Visible after scrolling';
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: const a.SingleChildScrollView(
            child: a.Column(
              children: [
                a.SizedBox(height: 1200),
                a.AsciiText(label),
                a.SizedBox(height: 600),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(label), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
      final scroll = f.Scrollable.of(tester.element(find.text(label)));
      scroll.position.jumpTo(1200);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 240));
      expect(find.text(a.decodeAscii(label, 2)), findsOneWidget);
      expect(find.bySemanticsLabel(label), findsOneWidget);
      scroll.position.jumpTo(0);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(find.text(a.decodeAscii(label, 2)), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
      scroll.position.jumpTo(1200);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 760));
      await tester.pumpAndSettle();
      expect(find.text(label), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
    },
  );

  testWidgets('a signal requests a frame only when its next sample is due', (
    tester,
  ) async {
    final samples = <double>[];
    final services = a.PlatformServices();
    final signal = a.AsciiSignal(
      label: 'Measured signal',
      sample: (seconds) {
        samples.add(seconds);
        return .5;
      },
    );
    Future<void> render(bool reduce) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.Theme(
            data: a.ArcaneTheme.shadcn.preferences(reduceMotion: reduce),
            child: signal,
          ),
        ),
      );
      await tester.pump();
    }

    await render(false);
    expect(samples, [0]);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(milliseconds: 50));
    expect(samples, [0]);
    await tester.pump(const Duration(milliseconds: 50));
    expect(samples, [0, .1]);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await render(true);
    await tester.pump(const Duration(seconds: 1));
    expect(samples, [0, .1]);
    await render(false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(samples, [0, .1, .2]);
    await tester.pumpWidget(const f.SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    expect(samples, [0, .1, .2]);
  });

  for (final hz in [60.0, 90.0, 120.0]) {
    test('scene retains $hz Hz cadence when each phase fits the display', () {
      final budget = 1000000 / hz;
      for (final buildHeavy in [false, true]) {
        final sampling = SceneSampling();
        void report(double major, double minor) {
          final longer = (major * budget).round();
          final shorter = (minor * budget).round();
          final timing = buildHeavy
              ? _timing(longer, shorter)
              : _timing(shorter, longer);
          for (var i = 0; i < 30; i++) {
            sampling.observe(timing, refreshRate: hz);
          }
        }

        report(.78, .12);
        expect(sampling.scale, 1, reason: 'Every frame finishes early');
        // Flutter can pipeline build and raster. Reduce the grid for latency
        // without slowing playback when both stages finish within budget.
        report(.78, .45);
        expect(sampling.scale, 1.5);
        expect(sampling.compact, isFalse);
        report(1.1, .1);
        expect(sampling.compact, isTrue);
      }
    });
  }

  test('compact scenes avoid alternating 20 and 30 Hz near the limit', () {
    final sampling = SceneSampling();
    for (var i = 0; i < 8; i++) {
      sampling.observe(_timing(1000, 30000), refreshRate: 60);
    }
    expect(sampling.compact, isTrue);
    var time = Duration.zero;
    Duration sample(int rasterUs) {
      sampling.observe(_timing(1000, rasterUs), refreshRate: 60);
      final delay = sampling.delay(
        60,
        time,
        resumed: time == Duration.zero,
        frameAgeUs: 0,
      );
      // The timer wakes halfway between display refreshes.
      time += delay + const Duration(microseconds: 8333);
      return delay;
    }

    for (var i = 0; i < 10; i++) {
      expect(sample(27500), greaterThan(const Duration(milliseconds: 40)));
      expect(sample(28500), greaterThan(const Duration(milliseconds: 40)));
    }
    for (var i = 0; i < 12; i++) {
      sample(18000);
    }
    expect(sample(18000), lessThan(const Duration(milliseconds: 30)));
  });

  for (final hz in [90, 120]) {
    testWidgets('scene adapts to the $hz Hz display budget', (tester) async {
      tester.view.display.refreshRate = hz.toDouble();
      addTearDown(tester.view.display.resetRefreshRate);
      final controller = _PaintCount();
      await tester.pumpWidget(
        ArcaneApp(child: a.AsciiField(controller: controller, height: 240)),
      );
      await tester.pump();
      final interval = Duration(microseconds: (1000000 / hz).round());
      var frame = tester.platformDispatcher.frameData.frameNumber;
      void report(int count, int build, int raster) {
        tester.platformDispatcher.onReportTimings!([
          for (var i = 0; i < count; i++)
            FrameTiming(
              frameNumber: ++frame,
              vsyncStart: 0,
              buildStart: 0,
              buildFinish: build,
              rasterStart: build,
              rasterFinish: build + raster,
              rasterFinishWallTime: build + raster,
            ),
        ]);
      }

      int rows() => controller.capture().split('\n').length;
      final full = rows();
      final start = controller.paints;
      for (var i = 0; i < 5; i++) {
        await tester.pump(interval);
      }
      expect(controller.paints, start + 5);
      // Individual phases fit, but the pipeline misses the display deadline.
      final half = interval.inMicroseconds ~/ 2 + 1;
      report(4, half, half);
      await tester.pump(interval);
      final lighter = rows();
      expect(lighter, lessThan(full));
      expect(tester.binding.hasScheduledFrame, isTrue);

      // A 10 ms build and 2 ms raster can pipeline at 90 Hz.
      if (hz == 90) {
        report(5, 10000, 2000);
        await tester.pump(interval);
        expect(rows(), lighter);
        expect(tester.binding.hasScheduledFrame, isTrue);
      }

      // Sustained build overruns select the compact grid. Both durations
      // would fit the 60 Hz build budget.
      report(5, hz == 120 ? 9000 : 11500, 2000);
      await tester.pump(interval);
      expect(rows(), lessThan(lighter));
      expect(tester.binding.hasScheduledFrame, isFalse);
      final resting = controller.capture();
      final finger = await tester.startGesture(const f.Offset(360, 120));
      await tester.pump();
      expect(controller.capture(), isNot(resting));
      await finger.cancel();
      await tester.pump();
      expect(controller.capture(), resting);

      // A 6 ms raster is fast at 60 Hz, but lacks headroom here.
      report(90, 1000, 6000);
      await tester.pump(const Duration(milliseconds: 34));
      expect(rows(), lessThan(lighter));
      report(90, 1000, 2000);
      await tester.pump(const Duration(milliseconds: 34));
      expect(rows(), full);
      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pumpWidget(const f.SizedBox.shrink());
    });
  }

  test('late ticker dispatch does not add a refresh to compact scenes', () {
    // Model vsync, callback dispatch and the timer's millisecond precision.
    // At 60/120 Hz a compact scene should stay on its target cadence even
    // when Dart receives every callback more than half a refresh late.
    for (final hz in [60, 120]) {
      for (final overloaded in [false, true]) {
        final sampling = SceneSampling();
        for (int i = 0; i < (overloaded ? 9 : 5); i++) {
          sampling.observe(
            FrameTiming(
              vsyncStart: 0,
              buildStart: 0,
              buildFinish: 1000,
              rasterStart: 1000,
              rasterFinish: 51000,
              rasterFinishWallTime: 51000,
            ),
            refreshRate: hz.toDouble(),
          );
        }
        final frames = hz ~/ (overloaded ? 20 : 30);
        final refresh = 1000000 / hz;
        final age = (refresh * .75).round();
        for (var i = 0; i < 60; i++) {
          final at = Duration(microseconds: (i * frames * refresh).round());
          final delay = sampling.delay(
            hz.toDouble(),
            at,
            resumed: i == 0,
            frameAgeUs: age,
          );
          final wake = age + delay.inMilliseconds * 1000;
          expect((wake / refresh).ceil(), frames);
        }
        Duration resume(int age) => sampling.delay(
          hz.toDouble(),
          Duration.zero,
          resumed: true,
          frameAgeUs: age,
        );
        expect(resume(80000), Duration.zero);
        expect(resume(-1000), resume(0));
        expect(resume(100000000), resume(0));
      }
    }
  });

  test('compact scenes catch the next deadline after a missed refresh', () {
    for (final hz in [60, 90, 120]) {
      final sampling = SceneSampling();
      final refresh = 1000000 / hz;
      final period = (hz / 30 * refresh).round();
      sampling.delay(
        hz.toDouble(),
        Duration.zero,
        resumed: true,
        frameAgeUs: 0,
      );
      // A delayed callback leaves exactly one refresh to the original
      // deadline. The engine must be asked for that vsync before it passes.
      final late = (2 * period - refresh).round();
      final age = (refresh * .25).round();
      final wait = sampling.delay(
        hz.toDouble(),
        Duration(microseconds: late),
        resumed: false,
        frameAgeUs: age,
      );
      expect(wait.inMicroseconds + age, lessThan(refresh));
      expect(wait, greaterThan(Duration.zero));
    }
  });

  testWidgets('a late compact frame keeps phase without a catch-up burst', (
    tester,
  ) async {
    tester.view.display.refreshRate = 60;
    addTearDown(tester.view.display.resetRefreshRate);

    Future<String> sample({required bool late}) async {
      final controller = _PaintCount();
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.AsciiField(controller: controller, speed: 3),
        ),
      );
      await tester.pump();
      // Simulate a sustained raster backlog, selecting the 20 Hz cadence.
      tester.platformDispatcher.onReportTimings!([
        for (var n = 0; n < 9; n++)
          FrameTiming(
            frameNumber: tester.platformDispatcher.frameData.frameNumber + n,
            vsyncStart: 0,
            buildStart: 0,
            buildFinish: 1000,
            rasterStart: 1000,
            rasterFinish: 51000,
            rasterFinishWallTime: 51000,
          ),
      ]);
      await tester.pump(const Duration(milliseconds: 17));
      final initial = controller.paints;
      // A frame arrives one refresh late, then the next should still land
      // on the original deadline, after 100 ms of visible animation.
      await tester.pump(Duration(milliseconds: late ? 67 : 50));
      expect(controller.paints, initial + 1);
      await tester.pump(const Duration(milliseconds: 16));
      expect(controller.paints, initial + 1);
      await tester.pump(Duration(milliseconds: late ? 17 : 34));
      expect(controller.paints, initial + 2);
      final pixels = controller.capture();
      await tester.pumpWidget(const f.SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.hasScheduledFrame, isFalse);
      return pixels;
    }

    final regular = await sample(late: false);
    expect(regular.trim(), isNotEmpty);
    expect(await sample(late: true), regular);
  });

  testWidgets('slow scenes sleep between paints and recover full resolution', (
    tester,
  ) async {
    final controller = _PaintCount();
    tester.view.display.refreshRate = 60;
    addTearDown(tester.view.display.resetRefreshRate);
    var frame = 0;
    void report(int count, {required bool slow, int queueUs = 0}) {
      final cost = slow ? 18000 : 2500;
      final start = 1000 + queueUs;
      tester.platformDispatcher.onReportTimings!([
        for (var n = 0; n < count; n++)
          FrameTiming(
            frameNumber: ++frame,
            vsyncStart: 0,
            buildStart: 0,
            buildFinish: 1000,
            rasterStart: start,
            rasterFinish: cost + start,
            rasterFinishWallTime: cost + start,
          ),
      ]);
    }

    Future<void> render({bool reduce = false}) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Theme(
            data: a.ArcaneTheme.shadcn.preferences(reduceMotion: reduce),
            child: a.AsciiField(controller: controller, height: 240),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 17));
    }

    int rows() => controller.capture().split('\n').length;
    await render();
    // Ignore timings predating visibility, just as the scene does.
    frame = tester.platformDispatcher.frameData.frameNumber;
    final original = rows();
    expect(original, greaterThan(10));
    // Spikes expire even if timings are delivered across several batches.
    report(3, slow: false, queueUs: 14000);
    report(30, slow: false);
    for (var i = 0; i < 3; i++) {
      report(1, slow: false, queueUs: 14000);
      report(6, slow: false);
    }
    await tester.pump(const Duration(milliseconds: 17));
    expect(rows(), original);
    report(1, slow: false, queueUs: 14000);
    await tester.pump(const Duration(milliseconds: 17));
    final lighter = rows();
    expect(lighter, lessThan(original));
    expect(tester.binding.hasScheduledFrame, isTrue);
    report(89, slow: false);
    await tester.pump(const Duration(milliseconds: 17));
    expect(rows(), lighter);
    report(1, slow: false);
    await tester.pump(const Duration(milliseconds: 17));
    expect(rows(), original);
    report(5, slow: true);
    await tester.pump(const Duration(milliseconds: 17));
    expect(rows(), lessThan(lighter));
    expect(tester.binding.hasScheduledFrame, isFalse);
    final compactPaints = controller.paints;
    await tester.pump(const Duration(milliseconds: 17));
    expect(controller.paints, compactPaints);
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller.paints, compactPaints + 1);
    report(4, slow: true, queueUs: 35000);
    await tester.pump(const Duration(milliseconds: 33));
    final overloadedPaints = controller.paints;
    await tester.pump(const Duration(milliseconds: 33));
    expect(controller.paints, overloadedPaints);
    await tester.pump(const Duration(milliseconds: 17));
    expect(controller.paints, overloadedPaints + 1);
    final resting = controller.capture();
    final finger = await tester.startGesture(const f.Offset(360, 120));
    await tester.pump();
    expect(controller.capture(), isNot(resting));
    await finger.cancel();
    await tester.pump();
    expect(controller.capture(), resting);
    report(90, slow: false);
    await tester.pump(const Duration(milliseconds: 50));
    expect(rows(), original);
    report(5, slow: true);
    await tester.pump(const Duration(milliseconds: 17));
    expect(rows(), lessThan(original));
    await render(reduce: true);
    expect(rows(), original);
    final still = controller.capture();
    await tester.pump(const Duration(seconds: 1));
    expect(controller.capture(), still);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await render();
    report(5, slow: true);
    await tester.pump(const Duration(milliseconds: 17));
    await tester.pumpWidget(const f.SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    expect(controller.capture(), isEmpty);
    expect(tester.takeException(), isNull);
  });
}
