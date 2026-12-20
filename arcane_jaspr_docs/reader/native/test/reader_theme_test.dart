import 'dart:ui' show SemanticsAction;

import 'package:arcane_docs/app.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_docs_native/main.dart' show readerSlots;
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final mono = FontLoader('ArcaneMono')
      ..addFont(rootBundle.load('fonts/ArcaneMono-400.ttf'));
    await mono.load();
  });

  Finder labeled(String label) => find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.label == label,
    description: label,
  );
  Finder control(String label) => labeled(label).first;

  testWidgets('Android Back dismisses one reader layer at a time', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.reset);
    final services = a.PlatformServices()
      ..register(a.Operation.read, (_) => const a.Result.success(null));
    await tester.pumpWidget(
      ArcaneApp(services: services, slots: readerSlots, child: const DocsApp()),
    );
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      await tester.tap(control(label));
      await tester.pumpAndSettle();
    }

    await tap('Browse docs');
    await tap('Palette');
    expect(labeled('Palettes'), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(labeled('Palettes'), findsNothing);
    expect(labeled('Close navigation'), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(labeled('Browse docs'), findsOneWidget);
    await tap('Browse docs');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(labeled('Browse docs'), findsOneWidget);
    // Escape and Back must both leave the root route at the bottom.
    expect(await tester.binding.handlePopRoute(), isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  for (final width in [375.0, 1440.0]) {
    testWidgets('Keyboard and screen reader access to menus at ${width}px', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 760);
      addTearDown(tester.view.reset);
      final services = a.PlatformServices()
        ..register(a.Operation.read, (_) => const a.Result.success(null))
        ..register(
          a.Operation.write,
          (_) => const a.Result<void>.success(null),
        );
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          slots: readerSlots,
          child: const DocsApp(),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> tap(String label) async {
        await tester.tap(control(label));
        await tester.pumpAndSettle();
      }

      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }

      void focused(String label) {
        final context = FocusManager.instance.primaryFocus?.context;
        expect(
          find.descendant(
            of: labeled(label),
            matching: find.byElementPredicate((e) => e == context),
          ),
          findsOneWidget,
          reason: 'Expected focus within $label',
        );
      }

      final article = find.semantics.byLabel('Article');
      expect(article, findsOne);
      if (width == 375) {
        await tap('Browse docs');
        focused('Close navigation');
        expect(find.semantics.byLabel('Home'), findsOne);
        expect(find.semantics.byLabel('Pages'), findsOne);
        expect(find.semantics.byLabel('Reader theme\nAscii'), findsOne);
        expect(article, findsNothing);
      }
      await tap('Reader theme');
      final popup = tester.widget<MenuAnchor>(
        find.ancestor(
          of: control('Stylesheets'),
          matching: find.byType(MenuAnchor),
        ),
      );
      final edge = popup.style!.side!.resolve({})!;
      expect(edge.width, greaterThanOrEqualTo(1));
      expect(edge.color, isNot(popup.style!.backgroundColor!.resolve({})));
      final names = originalStyles.map((s) => s.name).toSet().toList();
      focused(names.first);
      for (final name in names) {
        final option = find.semantics.byLabel(name);
        expect(option, findsOne);
        final data = option.evaluate().single.getSemanticsData();
        expect(data.hasAction(SemanticsAction.tap), isTrue, reason: name);
      }
      expect(article, findsNothing);
      expect(find.semantics.byLabel('Documentation navigation'), findsNothing);
      await press(LogicalKeyboardKey.arrowUp);
      focused(names.last);
      await press(LogicalKeyboardKey.arrowDown);
      focused(names.first);
      await press(LogicalKeyboardKey.tab);
      focused(names[1]);
      await press(LogicalKeyboardKey.escape);
      focused('Reader theme');
      await press(LogicalKeyboardKey.enter);
      focused(names.first);
      await press(LogicalKeyboardKey.arrowDown);
      await press(LogicalKeyboardKey.enter);
      focused('Reader theme');
      await press(LogicalKeyboardKey.enter);
      focused(names[1]);
      await press(LogicalKeyboardKey.escape);
      await tap('Palette');
      focused('Palettes');
      tester.semantics.performAction(
        find.semantics.byAction(SemanticsAction.dismiss),
        SemanticsAction.dismiss,
      );
      await tester.pumpAndSettle();
      focused('Palette');
      if (width == 375) {
        expect(article, findsNothing);
        await press(LogicalKeyboardKey.escape);
        focused('Browse docs');
      }
      expect(article, findsOne);
    });
  }

  testWidgets('system bars follow the restored and selected reader mode', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 860);
    tester.view.padding = const FakeViewPadding(top: 32, bottom: 24);
    addTearDown(tester.view.reset);
    final services = a.PlatformServices()
      ..register(
        a.Operation.read,
        (_) => const a.Result.success('{"dark":true}'),
      )
      ..register(a.Operation.write, (_) => const a.Result<void>.success(null));
    await tester.pumpWidget(
      ArcaneApp(services: services, child: const DocsApp()),
    );
    await tester.pumpAndSettle();

    void expectBars(Brightness background, Brightness icons) {
      final bars = SystemChrome.latestStyle!;
      expect(bars.statusBarBrightness, background);
      expect(bars.statusBarIconBrightness, icons);
      expect(bars.systemNavigationBarIconBrightness, icons);
      expect(
        ThemeData.estimateBrightnessForColor(bars.statusBarColor!),
        background,
      );
      expect(bars.systemNavigationBarColor, bars.statusBarColor);
    }

    expectBars(Brightness.dark, Brightness.light);
    for (final label in ['Light mode', 'Dark mode']) {
      final toggle = find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == label,
      );
      await tester.tap(toggle.first);
      await tester.pumpAndSettle();
      if (label == 'Light mode') {
        expectBars(Brightness.light, Brightness.dark);
      } else {
        expectBars(Brightness.dark, Brightness.light);
      }
    }
  });

  for (final width in [320.0, 900.0, 1160.0, 1440.0]) {
    testWidgets('Reader stylesheet menu at ${width}px', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 760);
      addTearDown(tester.view.reset);
      String? preference;
      final services = a.PlatformServices()
        ..register(a.Operation.read, (_) => const a.Result.success(null))
        ..register(a.Operation.write, (data) {
          preference = data.value;
          return const a.Result<void>.success(null);
        });
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          slots: readerSlots,
          child: const DocsApp(),
        ),
      );
      await tester.pumpAndSettle();
      if (width == 320) {
        await tester.tap(find.text('[≡]'));
        await tester.pumpAndSettle();
      }
      final styles = <String, OriginalStyle>{};
      for (final s in originalStyles) {
        styles.putIfAbsent(s.id, () => s);
      }
      expect(styles, hasLength(7));
      expect(originalStyles, hasLength(33));
      expect(lexiconStyles, hasLength(21));
      for (final (trigger, menu) in [
        ('Reader theme', 'Stylesheets'),
        ('Palette', 'Palettes'),
      ]) {
        await tester.tap(control(trigger));
        await tester.pumpAndSettle();
        expect(labeled(menu), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(labeled(menu), findsNothing);
        expect(preference, isNull);
      }
      for (final s in styles.values) {
        await tester.tap(control('Reader theme'));
        await tester.pumpAndSettle();
        final panel = control('Stylesheets');
        final popup = tester.getRect(panel);
        final trigger = tester.getRect(control('Reader theme'));
        expect(popup.width, greaterThanOrEqualTo(trigger.width - .5));
        expect(popup.right, lessThanOrEqualTo(width));
        if (trigger.left + popup.width <= width - 8) {
          expect(popup.left, closeTo(trigger.left, .5));
        }
        Finder entry(String name) =>
            find.descendant(of: panel, matching: find.text(name));
        final start = tester.getTopLeft(entry(styles.values.first.name)).dx;
        for (final style in styles.values) {
          expect(
            tester.getTopLeft(entry(style.name)).dx,
            closeTo(start, .5),
            reason: 'Menu labels must share the same indicator gutter',
          );
        }
        final option = entry(s.name);
        await tester.ensureVisible(option);
        await tester.pumpAndSettle();
        await tester.tap(option);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: s.name);
        if (s == styles.values.first) {
          // Activating a selected radio dismisses it without a new write.
          expect(preference, isNull);
        } else {
          expect(preference, contains(s.theme.name));
        }
        final styleBox = tester.getRect(control('Reader theme'));
        final paletteBox = tester.getRect(control('Palette'));
        expect(
          paletteBox.left - styleBox.right >= 3 ||
              paletteBox.top - styleBox.bottom >= 8,
          isTrue,
          reason: '${s.name} pickers at $width: $styleBox and $paletteBox',
        );
        expect(paletteBox.right, lessThanOrEqualTo(width));
        if (s.id == 'ascii') {
          for (final name in ['Reader theme', 'Palette']) {
            final label = find
                .descendant(of: control(name), matching: find.byType(RichText))
                .first;
            final paragraph = tester.renderObject<RenderParagraph>(label);
            expect(
              paragraph.didExceedMaxLines,
              isFalse,
              reason: '$name at $width',
            );
          }
        }
      }
    });
  }
}
