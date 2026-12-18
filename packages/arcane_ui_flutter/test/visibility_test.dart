import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter_test/flutter_test.dart';

a.ArcaneTheme _meterTheme(a.ButtonStyleId style) => a.ArcaneTheme(
  style.name,
  columns: a.ArcaneTheme.grid,
  colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
  controls: a.ControlConfig(buttonStyle: style),
);

void main() {
  testWidgets('a themed spinner requests a frame only when its glyph changes', (
    tester,
  ) async {
    await tester.pumpWidget(
      ArcaneApp(
        child: a.Theme(
          data: _meterTheme(a.ButtonStyleId.ascii),
          child: const a.Center(child: a.ArcaneSpinner()),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('⠋'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.text('⠋'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('⠙'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('⠼'), findsOneWidget);
    await tester.pumpWidget(const f.SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets(
    'avatar pulse keeps the badge opaque and respects reduced motion',
    (tester) async {
      Future<void> show(bool reduced) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: a.PlatformServices(),
            child: a.Theme(
              data: a.ArcaneTheme.ascii.preferences(reduceMotion: reduced),
              child: const a.ArcaneAvatarBadge.online(pulse: true),
            ),
          ),
        );
        await tester.pump();
      }

      await show(false);
      final status = find.bySemanticsLabel('Online');
      final scale = find.descendant(
        of: status,
        matching: find.byType(f.ScaleTransition),
      );
      expect(scale, findsOneWidget);
      final animation = tester.widget<f.ScaleTransition>(scale).scale;
      await tester.pump(const Duration(milliseconds: 500));
      expect(animation.value, inExclusiveRange(.8, 1));
      expect(
        find.descendant(of: status, matching: find.byType(f.FadeTransition)),
        findsNothing,
      );
      await show(true);
      await tester.pumpAndSettle();
      expect(status, findsOneWidget);
      expect(scale, findsNothing);
    },
  );

  testWidgets('a paused ancestor excludes hidden time from delayed samples', (
    tester,
  ) async {
    final samples = <double>[];
    final app = ArcaneApp(
      services: a.PlatformServices(),
      child: a.AsciiSignal(
        label: 'Sample',
        sample: (seconds) {
          samples.add(seconds);
          return .5;
        },
      ),
    );
    Future<void> mode(bool enabled) async {
      await tester.pumpWidget(f.TickerMode(enabled: enabled, child: app));
      await tester.pump();
    }

    await mode(true);
    await tester.pump(const Duration(milliseconds: 100));
    expect(samples, [0, .1]);
    await mode(false);
    await tester.pump(const Duration(seconds: 4));
    expect(samples, [0, .1]);
    await mode(true);
    expect(samples, [0, .1]);
    await tester.pump(const Duration(milliseconds: 100));
    expect(samples, [0, .1, .2]);
    await tester.pumpWidget(const f.SizedBox.shrink());
  });

  testWidgets('the physical view clips a scaled scene without a scroll view', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const f.Size(800, 600);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = ArcaneApp(
      services: a.PlatformServices(),
      child: const a.AsciiField(height: 60),
    );
    Future<bool> moving(double x) async {
      await tester.pumpWidget(
        f.Align(
          alignment: f.Alignment.topLeft,
          child: f.Transform.translate(
            offset: f.Offset(x, 0),
            child: f.Transform.scale(
              scale: .5,
              alignment: f.Alignment.topLeft,
              child: f.SizedBox(width: 200, height: 60, child: app),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      return tester.binding.hasScheduledFrame;
    }

    expect(await moving(399), isTrue);
    expect(await moving(400), isFalse);
    expect(await moving(-100), isFalse);
    expect(await moving(-99), isTrue);
    await tester.pumpWidget(const f.SizedBox.shrink());
  });

  for (final (name, child) in <(String, a.Widget)>[
    ('skeleton', const a.ArcaneSkeleton(width: 160, height: 20)),
    ('badge', const a.ArcaneAvatarBadge.online(pulse: true)),
    ('spinner', const a.ArcaneSpinner()),
    (
      'themed spinner',
      a.Theme(
        data: _meterTheme(a.ButtonStyleId.shadcn),
        child: const a.ArcaneSpinner(),
      ),
    ),
    ('progress', const a.ProgressBar(value: 0, indeterminate: true)),
  ]) {
    testWidgets('$name stops frames outside a scroll viewport', (tester) async {
      const marker = 'Below';
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.SingleChildScrollView(
            child: a.Column(
              children: [
                const a.SizedBox(height: 900),
                child,
                const a.Text(marker),
                const a.SizedBox(height: 700),
              ],
            ),
          ),
        ),
      );
      Future<void> check(bool moving) async {
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 20));
        }
        expect(tester.binding.hasScheduledFrame, moving);
      }

      await check(false);
      final scroll = f.Scrollable.of(tester.element(find.text(marker)));
      scroll.position.jumpTo(900);
      await check(true);
      scroll.position.jumpTo(0);
      await check(false);
      scroll.position.jumpTo(900);
      await check(true);
      await tester.pumpWidget(const f.SizedBox.shrink());
      await check(false);
    });
  }

  testWidgets('retained scene follows a local clip, transforms and offstage', (
    tester,
  ) async {
    final controller = a.AsciiFieldController();
    final app = ArcaneApp(
      services: a.PlatformServices(),
      child: a.AsciiField(controller: controller, height: 80),
    );
    Future<void> move(double dy, {bool hidden = false}) async {
      await tester.pumpWidget(
        f.Center(
          child: f.SizedBox(
            width: 240,
            height: 80,
            child: f.ClipRect(
              child: f.Transform.translate(
                offset: f.Offset(0, dy),
                child: f.Offstage(offstage: hidden, child: app),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
    }

    await move(100);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await move(70);
    expect(tester.binding.hasScheduledFrame, isTrue);
    expect(controller.capture(), isNotEmpty);
    await move(0, hidden: true);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await move(0);
    expect(tester.binding.hasScheduledFrame, isTrue);
    await move(-100);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await move(0);
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpWidget(const f.SizedBox.shrink());
    expect(controller.capture(), isEmpty);
  });
}
