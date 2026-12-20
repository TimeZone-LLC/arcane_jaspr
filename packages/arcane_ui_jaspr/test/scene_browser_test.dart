@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

class _Frames extends a.AsciiFieldController {
  final ready = Completer<void>();
  final samples = <String>[];
  @override
  void attach(a.AsciiGrid grid) {
    super.attach(grid);
    if (!ready.isCompleted) ready.complete();
    samples.add(grid.text);
  }
}

void main() {
  for (final (speed, intensity) in [(.1, .1), (2.0, 1.0)]) {
    testClient('ambient cadence at speed $speed and intensity $intensity', (
      tester,
    ) async {
      final frames = _Frames();
      tester.pumpComponent(
        ArcaneApp(
          child: a.AsciiMotionScope(
            intensity: intensity,
            child: a.AsciiField(
              effect: a.AsciiEffect.wave,
              speed: speed,
              controller: frames,
              fitGrid: true,
            ),
          ),
        ),
      );
      await frames.ready.future;
      // Allow initial resize and font notifications to finish.
      await Future<void>.delayed(const Duration(milliseconds: 150));
      frames.samples.clear();
      final watch = Stopwatch()..start();
      await Future<void>.delayed(const Duration(milliseconds: 600));
      // A busy test host can miss deadlines. A fast scene must never run at
      // display refresh rate and a slow scene must still visibly advance.
      expect(
        frames.samples.length,
        lessThanOrEqualTo(watch.elapsedMilliseconds ~/ 50 + 2),
      );
      expect(frames.samples.toSet().length, greaterThan(2));
    });
  }

  testClient('clipped scenes sleep until they become visible again', (
    tester,
  ) async {
    final frames = _Frames();
    tester.pumpComponent(
      ArcaneApp(child: a.AsciiField(controller: frames, fitGrid: true)),
    );
    await frames.ready.future;
    final scene =
        web.document.querySelector('pre[data-scene]')! as web.HTMLElement;
    expect(scene.hasAttribute('data-animating'), isTrue);
    scene.style.transform = 'translateY(200vh)';
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(scene.hasAttribute('data-animating'), isFalse);
    frames.samples.clear();
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(frames.samples, isEmpty);
    scene.style.transform = '';
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(scene.hasAttribute('data-animating'), isTrue);
    expect(frames.samples.length, greaterThan(1));
  });

  testClient('mouse hover survives release while touch clears on lift', (
    tester,
  ) async {
    final frames = _Frames();
    tester.pumpComponent(
      ArcaneApp(child: a.AsciiField(controller: frames, speed: 0)),
    );
    await frames.ready.future;
    final scene = web.document.querySelector('pre[data-scene]')!;
    final box = scene.getBoundingClientRect();
    final pointer = web.PointerEventInit(
      pointerType: 'mouse',
      clientX: (box.left + box.width / 2).round(),
      clientY: (box.top + box.height / 2).round(),
    );
    Future<String?> send(String event, {String kind = 'mouse'}) async {
      pointer.pointerType = kind;
      scene.dispatchEvent(web.PointerEvent(event, pointer));
      final next = Completer<void>();
      web.window.requestAnimationFrame(((num _) => next.complete()).toJS);
      await next.future;
      return scene.textContent;
    }

    final initial = scene.textContent;
    for (final exit in ['pointerleave', 'pointercancel']) {
      final brushed = await send('pointerdown');
      expect(brushed, isNot(initial));
      expect(await send('pointerup'), brushed);
      expect(await send(exit), initial);
    }
    expect(await send('pointerdown', kind: 'touch'), isNot(initial));
    expect(await send('pointerup', kind: 'touch'), initial);
  });

  testClient('paused backdrop ignores pointer input and stays asleep', (
    tester,
  ) async {
    final frames = _Frames();
    tester.pumpComponent(
      ArcaneApp(
        child: a.AsciiMotionScope(
          enabled: false,
          child: a.AsciiField(controller: frames, child: const a.SizedBox()),
        ),
      ),
    );
    await frames.ready.future;
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final scene = web.document.querySelector('pre[data-scene]')!;
    expect(scene.hasAttribute('data-animating'), isFalse);
    frames.samples.clear();
    scene.parentElement!.dispatchEvent(web.PointerEvent('pointermove'));
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(frames.samples, isEmpty);
  });
}
