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
      Finder labeled(String label) => find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == label,
      );
      Finder control(String label) => labeled(label).first;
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
        final option = find.text(s.name).last;
        await tester.ensureVisible(option);
        await tester.pumpAndSettle();
        await tester.tap(option);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: s.name);
        expect(preference, contains(s.theme.name));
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
