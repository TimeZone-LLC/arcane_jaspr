import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:arcane_native/main.dart' as host;
import 'package:arcane_app/app.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_test/arcane_ui_test.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart' as f;
import 'package:integration_test/integration_test.dart';

// The engine also draws frames for unrelated controls. Count each grid
// submitted by the scene painter without copying its text during the run.
class _SceneProbe extends AsciiFieldController {
  int paints = 0;
  int smallest = 160 * 56;
  int largest = 0;

  @override
  void attach(AsciiGrid grid) {
    super.attach(grid);
    paints++;
    final cells = grid.width * grid.height;
    if (cells < smallest) smallest = cells;
    if (cells > largest) largest = cells;
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (Platform.isIOS) {
    // XCTest can request accessibility after testWidgets records its initial
    // handle count. Keep semantics on for the whole suite so the platform
    // request is present before Flutter checks for leaked handles.
    setUpAll(() {
      binding.platformDispatcher.semanticsEnabledTestValue = true;
    });
    tearDownAll(binding.platformDispatcher.clearSemanticsEnabledTestValue);
  }
  testWidgets('round trips plugin storage and exercises the scene ticker', (
    tester,
  ) async {
    final services = host.showcaseServices();
    final device = await services.call(Operation.device, null);
    expect(device.value, isNotEmpty, reason: device.error.toString());
    final online = await services.call(Operation.online, null);
    expect(online.value, isA<bool>(), reason: online.error.toString());
    expect(
      services.supports(feedbackPulse),
      Platform.isIOS || Platform.isAndroid,
    );
    if (services.supports(feedbackPulse)) {
      final feedback = await services.call(feedbackPulse, null);
      expect(feedback.ok, isTrue, reason: feedback.error.toString());
    }
    if (Platform.isIOS && !await host.cameraAvailable()) {
      final capture = await services.call(Operation.camera, null);
      expect(capture.status, ServiceStatus.unavailable);
    }
    final id = 'arcane-integration-${DateTime.now().microsecondsSinceEpoch}';
    if (Platform.isAndroid || Platform.isIOS) {
      final key = 'arcane.integration.$id';
      final write = await services.call(Operation.secureWrite, (
        key: key,
        value: id,
      ));
      expect(write.ok, isTrue, reason: write.error.toString());
      try {
        final read = await services.call(Operation.secureRead, key);
        expect(read.value, id, reason: read.error.toString());
      } finally {
        final removed = await services.call(Operation.secureDelete, key);
        expect(removed.ok, isTrue, reason: removed.error.toString());
      }
      final cleared = await services.call(Operation.secureRead, key);
      expect(cleared.ok, isTrue, reason: cleared.error.toString());
      expect(cleared.value, isNull);
    }
    final prefs = await services.call(Operation.write, (
      key: id,
      value: 'saved',
    ));
    expect(prefs.ok, isTrue, reason: prefs.error.toString());
    expect((await services.call(Operation.read, id)).value, 'saved');
    final file = SharedFile.memory('$id.bin', Uint8List.fromList([4, 5, 6]));
    final result = await services.call(Operation.save, file);
    expect(result.ok, isTrue, reason: result.error.toString());
    final copy = await services.call(Operation.load, file.name);
    expect(await copy.value!.bytes(), [4, 5, 6]);
    final sample = Uint8List.fromList([7, 8, 9, 10]);
    final cameraFile = SharedFile(
      file.name,
      sample.length,
      () => Stream<Uint8List>.fromIterable([
        Uint8List.sublistView(sample, 0, 2),
        Uint8List.sublistView(sample, 2),
      ]),
    );
    final saved = await services.call(Operation.save, cameraFile);
    expect(saved.ok, isTrue, reason: saved.error.toString());
    final incomplete = SharedFile(
      file.name,
      10,
      () => Stream<Uint8List>.value(sample),
    );
    expect(
      (await services.call(Operation.save, incomplete)).status,
      ServiceStatus.failure,
    );
    final reloaded = await services.call(Operation.load, file.name);
    expect(await reloaded.value!.bytes(), orderedEquals(sample));
    final probe = _SceneProbe();
    await tester.pumpWidget(
      ArcaneApp(
        services: services,
        child: Showcase(sceneController: probe),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add session'));
    await tester.tap(find.text('Add session'));
    await tester.pumpAndSettle();
    expect(find.text('1 completed'), findsOneWidget);
    await tester.ensureVisible(find.text('Gallery'));
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    final first = find.text('Record 1');
    await tester.ensureVisible(first);
    await tester.pumpAndSettle();
    final records = f.Scrollable.of(tester.element(first)).position;
    final scroll = await measure(
      binding,
      () => records.animateTo(
        5200,
        duration: const Duration(seconds: 2),
        curve: f.Curves.linear,
      ),
    );
    expect(find.text('Record 101'), findsOneWidget);
    expect(first, findsNothing);
    final search = find.byWidgetPredicate(
      (w) => w is f.TextField && w.decoration?.labelText == 'Find a record',
    );
    await tester.ensureVisible(search);
    await tester.pumpAndSettle();
    // Register before focus so Android's IME cannot race injected edits or
    // resize the command overlay during input. android_keyboard.py covers
    // the real IME. Profile engines also require a registered client ID.
    if ((Platform.isAndroid || !kDebugMode) &&
        !tester.testTextInput.isRegistered) {
      tester.testTextInput.register();
      addTearDown(tester.testTextInput.unregister);
    }
    await tester.enterText(search, '9876');
    await tester.pumpAndSettle();
    expect(tester.widget<f.TextField>(search).controller!.text, '9876');
    expect(records.pixels, 0);
    expect(find.text('Record 9876'), findsOneWidget);
    f.FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    Future<void> press(String label) async {
      // Disclosure summaries ignore pointer events. Target their button.
      final control =
          label == 'Allocation breakdown' || label == 'Review history'
          ? find.widgetWithText(f.TextButton, label)
          : find.text(label);
      await tester.ensureVisible(control);
      await tester.pumpAndSettle();
      await tester.tap(control);
      await tester.pumpAndSettle();
    }

    Future<void> fill(String label, String value) async {
      final field = find.byWidgetPredicate(
        (w) => w is f.TextField && w.decoration?.labelText == label,
      );
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
      await tester.pumpAndSettle();
      expect(
        tester.widget<f.TextField>(field).controller!.text,
        value,
        reason: 'Expected the edit to reach $label before dismissing it',
      );
      f.FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
    }

    await press('Find a command');
    await fill('Search commands', 'summary');
    expect(find.text('Show navigation'), findsNothing);
    await press('View project details');
    expect(find.text('Project details'), findsOneWidget);
    await press('Close');
    await press('Allocation breakdown');
    await press('Edit allocation note');
    await fill('Allocation note', 'Leave room for testing');
    await press('Done');
    expect(find.text('Leave room for testing'), findsOneWidget);
    await press('Clear feedback');
    await fill('Type CLEAR to continue.', 'CLEAR');
    await press('Confirm');
    expect(find.text('Leave room for testing'), findsNothing);
    await press('Allocation breakdown');
    await press('Review history');
    expect(find.text('Session archive'), findsOneWidget);
    await press('Review history');
    expect(find.text('Session archive'), findsNothing);
    await press('Jump to page');
    await press('Current gallery');
    expect(find.text('Workspace pages'), findsNothing);
    await press('Open menu');
    await press('Show drawer');
    await press('Queue items');
    await press('Collapse sidebar');
    expect(find.byTooltip('Component gallery'), findsOneWidget);
    await tester.tap(find.byTooltip('Expand sidebar'));
    await tester.pumpAndSettle();
    await press('Component gallery');
    expect(find.text('Collapse sidebar'), findsNothing);
    await press('Preview reminder');
    expect(find.text('Enter a reminder title'), findsOneWidget);
    await press('09:30 AM');
    await press('Set time');
    expect(find.text('09:30 AM'), findsOneWidget);
    await press('Check title');
    expect(find.text('Enter a review name'), findsOneWidget);
    await press('Use project name');
    expect(find.text('Title accepted'), findsOneWidget);
    final title = find.descendant(
      of: find
          .ancestor(of: find.text('Review name'), matching: find.byType(f.Flex))
          .first,
      matching: find.byType(f.TextField),
    );
    final draft = tester.widget<f.TextField>(title).controller!;
    expect(draft.text, isNotEmpty);
    await press('Lock title');
    expect(tester.widget<f.TextField>(title).enabled, isFalse);
    await press('Lock title');
    expect(tester.widget<f.TextField>(title).enabled, isTrue);
    expect(tester.widget<f.TextField>(title).controller, same(draft));
    await press('Dismiss');
    expect(find.text('Use project name'), findsNothing);
    expect(find.text('Title accepted'), findsOneWidget);
    await press('success');
    expect(find.text('Selected success'), findsOneWidget);
    await press('Dismiss');
    expect(find.text('Selected success'), findsNothing);
    await press('Open menu');
    await press('Review cadence');
    await press('Every 4 weeks');
    expect(find.text('Every four weeks'), findsOneWidget);
    expect(find.text('Review cadence'), findsNothing);
    await press('Open menu');
    await press('Keep schedule pinned');
    await press('Open menu');
    final pin = tester.widget<f.CheckboxMenuButton>(
      find.byType(f.CheckboxMenuButton),
    );
    expect(pin.value, isTrue);
    await press('Keep schedule pinned');
    final review = find.text('Review #1');
    await tester.ensureVisible(review);
    await tester.pumpAndSettle();
    await tester.longPress(review);
    await tester.pumpAndSettle();
    expect(find.text('View record'), findsOneWidget);
    await press('Find related records');
    expect(find.text('Open record 10'), findsOneWidget);
    expect(tester.widget<f.TextField>(search).controller!.text, '1');
    await tester.ensureVisible(search);
    await tester.pumpAndSettle();
    // The earlier search was explicitly unfocused. Tap the field again
    // before sending input to the same EditableTextState.
    await tester.tap(search);
    await tester.pumpAndSettle();
    await tester.enterText(search, '987');
    await tester.pumpAndSettle();
    expect(tester.widget<f.TextField>(search).controller!.text, '987');
    await tester.enterText(search, '9876');
    await tester.pumpAndSettle();
    expect(tester.widget<f.TextField>(search).controller!.text, '9876');
    f.FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.text('Open record 9876'), findsOneWidget);
    await press('Open record 9876');
    await press('Chart');
    expect(find.text('Viewing record 9876'), findsOneWidget);
    expect(find.text('Mon  4'), findsOneWidget);
    await tester.ensureVisible(find.text('Ascii'));
    await tester.tap(find.text('Ascii'));
    await tester.pump();
    await tester.ensureVisible(find.text('Ascii playground'));
    final initial = probe.capture();
    final paintsBefore = probe.paints;
    late final int paints, minCells, maxCells;
    late final String finalGrid;
    final scene = await measure(binding, () async {
      probe.smallest = 160 * 56;
      probe.largest = 0;
      await Future<void>.delayed(const Duration(seconds: 4));
      paints = probe.paints - paintsBefore;
      minCells = probe.smallest;
      maxCells = probe.largest;
      finalGrid = probe.capture();
    });
    expect(
      paints,
      greaterThan(1),
      reason: 'Check scene visibility and reduced motion before profiling',
    );
    expect(finalGrid, isNotEmpty);
    expect(finalGrid, isNot(initial));
    expect(maxCells, lessThanOrEqualTo(160 * 56));
    scene.addAll({
      'paints': paints,
      'minCells': minCells,
      'maxCells': maxCells,
    });
    expect(find.text('Ascii playground'), findsOneWidget);
    final reference = await measureReference(binding, tester);
    binding.reportData = {
      if (Platform.isLinux) ...{
        'linuxRenderer': Platform.environment['ARCANE_LINUX_RENDERER'],
        'mesaSoftwareDetected':
            Platform.environment['ARCANE_MESA_SOFTWARE'] == '1',
      },
      'scroll': scroll,
      'scene': scene,
      'reference': reference,
    };
    f.debugPrint('Frame timings ${binding.reportData}');
  });
}

// Keep the same window and engine, but remove the entire showcase. This
// gives slow raster timings context without changing either app exercise.
Future<Map<String, int>> measureReference(
  IntegrationTestWidgetsFlutterBinding binding,
  WidgetTester tester,
) async {
  final size = tester.view.physicalSize;
  final motion = f.AnimationController(
    vsync: tester,
    duration: const Duration(seconds: 2),
  );
  final painter = _ReferencePainter(motion);
  try {
    await tester.pumpWidget(
      f.SizedBox.expand(child: f.CustomPaint(painter: painter)),
    );
    await tester.pumpAndSettle();
    painter.paints = 0;
    final result = await measure(binding, () async {
      await motion.forward();
    });
    expect(
      tester.view.physicalSize,
      size,
      reason: 'Window resized during reference',
    );
    expect(painter.paints, greaterThan(1));
    expect(painter.moved, isTrue);
    return {
      ...result,
      'paints': painter.paints,
      'widthPx': size.width.round(),
      'heightPx': size.height.round(),
    };
  } finally {
    motion.dispose();
    await tester.pumpWidget(const f.SizedBox.shrink());
  }
}

class _ReferencePainter extends f.CustomPainter {
  _ReferencePainter(this.motion) : super(repaint: motion);

  final f.Animation<double> motion;
  int paints = 0;
  bool moved = false;

  @override
  void paint(f.Canvas canvas, f.Size size) {
    canvas.drawColor(const f.Color(0xff202830), f.BlendMode.src);
    final x = (size.width - 24) * motion.value;
    canvas.drawRect(
      f.Rect.fromLTWH(x, size.height / 2 - 12, 24, 24),
      f.Paint()..color = const f.Color(0xffffffff),
    );
    paints++;
    if (motion.value > 0 && motion.value < 1 && x > 0) moved = true;
  }

  @override
  bool shouldRepaint(_ReferencePainter oldDelegate) =>
      motion != oldDelegate.motion;
}

Future<Map<String, int>> measure(
  IntegrationTestWidgetsFlutterBinding binding,
  Future<void> Function() exercise,
) async {
  final frames = <FrameTiming>[];
  final clock = Stopwatch();
  late int before, last;
  void record(List<FrameTiming> values) => frames.addAll(values);
  binding.addTimingsCallback(record);
  try {
    final previous = binding.framePolicy;
    binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
    try {
      // Let the platform drive the ticker. Pumping fixed delays distorts timing.
      before = binding.platformDispatcher.frameData.frameNumber;
      clock.start();
      await exercise();
      clock.stop();
      last = binding.platformDispatcher.frameData.frameNumber;
      // Profile mode batches frame reports for up to a second.
      await Future<void>.delayed(const Duration(milliseconds: 1050));
    } finally {
      binding.framePolicy = previous;
    }
  } finally {
    binding.removeTimingsCallback(record);
  }
  return frameStatistics(
    frames.map(
      (f) => (
        number: f.frameNumber,
        vsyncUs: f.timestampInMicroseconds(FramePhase.vsyncStart),
        buildUs: f.buildDuration.inMicroseconds,
        rasterUs: f.rasterDuration.inMicroseconds,
        totalUs: f.totalSpan.inMicroseconds,
      ),
    ),
    afterFrame: before,
    throughFrame: last,
    elapsedUs: clock.elapsedMicroseconds,
  );
}
