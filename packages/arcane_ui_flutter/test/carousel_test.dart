import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'focus and system motion settings stop travel without losing the card',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const f.Size(375, 780);
      addTearDown(tester.view.reset);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Screen(
            child: a.Collection(
              children: [
                a.ArcaneInfiniteCarousel(
                  children: [
                    for (var i = 0; i < 4; i++)
                      a.Button(label: 'Step $i', onPressed: () {}),
                  ],
                ),
                a.Button(label: 'After', onPressed: () {}),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      final first = find.text('Step 0');
      final focus = f.Focus.of(tester.element(first));
      focus.requestFocus();
      await tester.pump();
      await tester.pump();
      expect(focus.hasPrimaryFocus, isTrue);
      final resting = tester.getTopLeft(first);
      await tester.pump(const Duration(seconds: 16));
      expect(tester.getTopLeft(first), resting);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      f.Focus.of(tester.element(find.text('After'))).requestFocus();
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(tester.getTopLeft(first), resting);
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getTopLeft(first).dx, lessThan(resting.dx));
      await tester.pumpWidget(const f.SizedBox.shrink());
      await tester.pump(const Duration(seconds: 5));
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'infinite track scrolls between cards, pauses and keeps keyed content',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const f.Size(320, 640);
      addTearDown(tester.view.reset);
      final services = a.PlatformServices();
      Future<void> show({bool reduce = false, int count = 4}) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.Theme(
              data: a.ArcaneTheme.shadcn.preferences(reduceMotion: reduce),
              child: a.Screen(
                child: a.ArcaneInfiniteCarousel(
                  animationDuration: 8,
                  resumeDelay: 1,
                  children: [
                    for (var i = 0; i < count; i++)
                      a.Button(
                        key: a.ValueKey(i),
                        label: 'Card $i',
                        onPressed: () {},
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
      }

      await show();
      final first = find.text('Card 0');
      final original = tester.element(first);
      final x = tester.getTopLeft(first).dx;
      expect(find.bySemanticsLabel('Card 0'), findsOneWidget);
      expect(find.bySemanticsLabel('Card 1'), findsNothing);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.getTopLeft(first).dx, lessThan(x - 40));
      await tester.tap(find.text('Pause slides'));
      await tester.pump();
      final paused = tester.getTopLeft(first);
      await tester.pump(const Duration(seconds: 3));
      expect(tester.getTopLeft(first), paused);
      await tester.tap(find.bySemanticsLabel('Previous slide'));
      await tester.pump();
      expect(find.bySemanticsLabel('Card 3'), findsOneWidget);
      await tester.drag(find.text('Card 3'), const f.Offset(-230, 0));
      await tester.pump();
      expect(find.bySemanticsLabel('Card 0'), findsOneWidget);
      expect(tester.element(first), same(original));
      await show(reduce: true);
      expect(find.text('Play slides'), findsNothing);
      await tester.drag(first, const f.Offset(-220, 0));
      await tester.pump();
      expect(find.bySemanticsLabel('Card 1'), findsOneWidget);
      await show(count: 1);
      expect(find.bySemanticsLabel('Card 0'), findsOneWidget);
      expect(find.bySemanticsLabel('Next slide'), findsNothing);
      await show(count: 0);
      expect(first, findsNothing);
    },
  );
  testWidgets(
    'slides advance, pause, clamp on replacement and respect reduced motion',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const f.Size(320, 640);
      addTearDown(tester.view.reset);
      final services = a.PlatformServices();
      Future<void> pump({bool reduced = false, int count = 3}) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.Theme(
              data: a.ArcaneTheme.shadcn.preferences(reduceMotion: reduced),
              child: a.Screen(
                child: a.ArcaneHeroCarousel(
                  autoPlayInterval: 1000,
                  height: 90,
                  children: [for (var i = 0; i < count; i++) a.Text('Page $i')],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
      }

      await pump();
      expect(find.text('Page 0'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Page 1'), findsOneWidget);
      await tester.tap(find.text('Pause slides'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Page 1'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Previous slide'));
      await tester.pump();
      expect(find.text('Page 0'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Previous slide'));
      await tester.pump();
      expect(find.text('Page 2'), findsOneWidget);
      await pump(count: 1);
      expect(find.text('Page 0'), findsOneWidget);
      await pump(count: 0);
      expect(find.text('Page 0'), findsNothing);
      await pump(reduced: true);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Page 0'), findsOneWidget);
      expect(find.text('Pause slides'), findsNothing);
    },
  );
}
