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
    Future<void> pumpDesktop(
      WidgetTester tester,
      OriginalStyle style, {
      required bool dark,
    }) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1600, 900);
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

    for (final id in styles.map((s) => s.id).toSet()) {
      final style = styles.firstWhere((s) => s.id == id);
      for (final dark in [false, true]) {
        testWidgets('$site $id ${dark ? "dark" : "light"} desktop toolbar '
            'centers equal-height Docs, theme and mode controls', (
          tester,
        ) async {
          await pumpDesktop(tester, style, dark: dark);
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
      await pumpDesktop(tester, style, dark: true);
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
