import 'dart:convert';
import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:arcane_docs/app.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_docs_native/main.dart' show readerSlots;
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show ByteData, FontLoader;
import 'package:flutter_test/flutter_test.dart';

import 'reader_test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final systemFont = kIsWeb ? null : File('/System/Library/Fonts/SFNS.ttf');
  final measureSystemText = systemFont?.existsSync() ?? false;
  setUpAll(() async {
    await loadReaderTestFonts();
    if (!measureSystemText || systemFont == null) return;
    // Match the system font aliases used for the desktop screenshots.
    for (final family in ['.AppleSystemUIFont', 'Roboto', 'sans-serif']) {
      final loader = FontLoader(family)
        ..addFont(systemFont.readAsBytes().then(ByteData.sublistView));
      await loader.load();
    }
  });
  for (final (site, label, path, styles) in [
    ('Jaspr', 'ArcaneJaspr', '/jaspr/docs', originalStyles),
    ('Lexicon', 'Example Docs', '/lexicon/docs', lexiconStyles),
  ]) {
    Future<void> pumpReader(
      WidgetTester tester,
      OriginalStyle style, {
      required bool dark,
      Size viewport = const Size(1600, 900),
    }) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = viewport;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.defaultRouteNameTestValue = path;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      final services = a.PlatformServices()
        ..register(
          a.Operation.read,
          (_) => a.Result.success(
            jsonEncode({site: style.theme.name, 'dark': dark}),
          ),
        );
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          slots: readerSlots,
          child: const DocsApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final scale in [1.65, 2.0]) {
      testWidgets('$site ASCII phone marks fit at ${scale}x text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpReader(
          tester,
          styles.firstWhere((s) => s.id == 'ascii'),
          dark: false,
          viewport: const Size(393, 852),
        );
        Finder control(String name) => find
            .byWidgetPredicate(
              (w) => w is Semantics && w.properties.label == name,
              description: name,
            )
            .first;

        void fits(Finder glyph, Finder button, {double? slotWidth}) {
          final paragraph = tester.renderObject<RenderParagraph>(glyph);
          final bounds = tester.getRect(button).inflate(.1);
          expect(paragraph.didExceedMaxLines, isFalse);
          // The font's descent can extend below its line box. Measure
          // each character against the slot that actually clips it.
          for (var i = 0; i < paragraph.text.toPlainText().length; i++) {
            final box = paragraph
                .getBoxesForSelection(
                  TextSelection(baseOffset: i, extentOffset: i + 1),
                )
                .single
                .toRect()
                .shift(paragraph.localToGlobal(Offset.zero));
            if (slotWidth != null) {
              expect(box.width, lessThanOrEqualTo(slotWidth));
            }
            expect(
              bounds.contains(box.topLeft),
              isTrue,
              reason: '$box in $bounds',
            );
            expect(
              bounds.contains(box.bottomRight),
              isTrue,
              reason: '$box in $bounds',
            );
          }
        }

        final brand = find.descendant(
          of: control(label),
          matching: find.textContaining(RegExp(r'^[·+✦✧]$')),
        );
        fits(brand, control(label), slotWidth: 15);
        for (final (name, mark) in [
          ('Browse docs', '[≡]'),
          ('Close navigation', '[×]'),
        ]) {
          final button = control(name);
          final glyph = find.descendant(of: button, matching: find.text(mark));
          fits(glyph, button);
          if (name == 'Close navigation') {
            await tester.tap(control('Reader theme'));
            await tester.pumpAndSettle();
            final option = find.text('NeuBrutalism').last;
            final paragraph = tester.renderObject<RenderParagraph>(option);
            expect(
              paragraph
                  .getBoxesForSelection(
                    const TextSelection(baseOffset: 0, extentOffset: 12),
                  )
                  .map((box) => box.top)
                  .toSet(),
              hasLength(1),
            );
            await tester.binding.handlePopRoute();
            await tester.pumpAndSettle();
          }
          await tester.tap(button);
          await tester.pumpAndSettle();
        }
      });
    }

    for (final id in styles.map((s) => s.id).toSet()) {
      final style = styles.firstWhere((s) => s.id == id);
      for (final dark in [false, true]) {
        testWidgets('$site $id ${dark ? "dark" : "light"} desktop toolbar '
            'centers equal-height Docs, theme and mode controls', (
          tester,
        ) async {
          await pumpReader(tester, style, dark: dark);
          final css = dark ? style.dark : style.light;
          // Win95's 50px raised strip begins 5px below the window edge.
          final center = switch (id) {
            'win95' => 5 + 50 / 2,
            'neubrutalism' => (css.topbarHeight - 3) / 2,
            _ => (css.topbarHeight - 1) / 2,
          };
          for (final name in [
            'Docs',
            'Reader theme',
            dark ? 'Light mode' : 'Dark mode',
          ]) {
            final control = find.byWidgetPredicate(
              (w) => w is Semantics && w.properties.label == name,
              description: name,
            );
            final rect = tester.getRect(control.first);
            expect(rect.height, closeTo(css.searchHeight, .01), reason: name);
            expect(rect.center.dy, closeTo(center, .01), reason: name);
            if (name == 'Docs' &&
                measureSystemText &&
                css.bodyFont == 'sans-serif') {
              final label = find.descendant(
                of: control.first,
                matching: find.text('Docs'),
              );
              final paragraph = tester.renderObject<RenderParagraph>(label);
              expect(
                paragraph.didExceedMaxLines,
                isFalse,
                reason: 'Docs was ellipsized',
              );
            }
            if (id == 'ascii' && name.endsWith(' mode')) {
              final glyph = dark ? a.ArcaneIcon.sun() : a.ArcaneIcon.moon();
              expect(
                find.descendant(
                  of: control.first,
                  matching: find.text(glyph.character),
                ),
                findsOneWidget,
              );
            }
          }
          if (id == 'ascii' && site == 'Jaspr') {
            final pause = find.byWidgetPredicate(
              (w) => w is Semantics && w.properties.label == 'Pause motion',
            );
            expect(
              find.descendant(
                of: pause.first,
                matching: find.text(a.ArcaneIcon.pause().character),
              ),
              findsOneWidget,
            );
          }
        }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
      }
    }

    testWidgets('Dark NeuBrutalism keeps the $site link inside its logo', (
      tester,
    ) async {
      final style = styles.firstWhere((s) => s.id == 'neubrutalism');
      final css = style.dark;
      await pumpReader(tester, style, dark: true);
      final link = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.label == label &&
            w.properties.link == true,
        description: '$label home link',
      );
      final face = find.descendant(
        of: link,
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color == Color(css.active),
          description: '$label painted face',
        ),
      );
      final target = tester.getRect(link);
      expect(target, tester.getRect(face));
      expect(target.height, closeTo(css.searchHeight, .01));
      // The three-pixel bottom border sits below the toolbar content.
      expect(target.center.dy, closeTo((css.topbarHeight - 3) / 2, .01));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: target.centerRight + const Offset(6, 0));
      addTearDown(mouse.removePointer);
      await tester.pumpAndSettle();
      expect(tester.getRect(face), target);
      await mouse.moveTo(target.center);
      await tester.pumpAndSettle();
      // Only the painted face lifts on hover. The link stays put.
      expect(tester.getRect(link), target);
      expect(tester.getRect(face), target.shift(const Offset(-1, -1)));
      await mouse.moveTo(target.centerRight + const Offset(6, 0));
      await tester.pumpAndSettle();
      expect(tester.getRect(face), target);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }
}
