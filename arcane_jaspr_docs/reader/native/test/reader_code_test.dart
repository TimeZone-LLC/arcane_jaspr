import 'dart:ui' show GestureSettings, ImageByteFormat;

import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';

import 'reader_test_fonts.dart';

const _screen = Key('article');

Future<int> _ink(WidgetTester tester, Rect sample) async {
  final screen = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_screen),
  );
  const scale = 3.0;
  return (await tester.runAsync(() async {
    final image = await screen.toImage(pixelRatio: scale);
    try {
      final pixels = (await image.toByteData(format: ImageByteFormat.rawRgba))!;
      final left = (sample.left * scale).ceil();
      final top = (sample.top * scale).ceil();
      var ink = 0;
      for (var y = top; y < sample.bottom * scale; y++) {
        for (var x = left; x < sample.right * scale; x++) {
          // Green import strings have a low red channel on the light page.
          if (pixels.getUint8(4 * (y * image.width + x)) < 128) ink++;
        }
      }
      return ink;
    } finally {
      image.dispose();
    }
  }))!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadReaderTestFonts);

  for (final (route, theme, margin) in [
    ('jaspr/docs', 'shadcn', 20.0),
    ('jaspr/docs', 'ascii', 13.6),
    ('lexicon/guide/basics/installation', 'neubrutalism', 16.0),
    ('lexicon/guide/basics/installation', 'ascii', 13.6),
  ]) {
    final platform = theme == 'ascii'
        ? TargetPlatform.iOS
        : TargetPlatform.android;
    testWidgets('$route $theme uses full code width and keeps Copy in reach', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      // Android reports an 8dp touch slop. Flutter's default test value of
      // 18dp lets SelectionArea claim the drag before the horizontal viewport.
      if (platform == TargetPlatform.android) {
        tester.view.gestureSettings = const GestureSettings(
          physicalTouchSlop: 8,
        );
      }
      tester.view.physicalSize = const Size(375, 900);
      addTearDown(tester.view.reset);

      final page = book.pages.singleWhere((p) => p.id == route);
      final lexicon = route.startsWith('lexicon/');
      final style = (lexicon ? lexiconStyles : originalStyles).firstWhere(
        (s) => s.id == theme,
      );
      final copies = <String>[];
      final services = a.PlatformServices()
        ..register(a.Operation.copy, (value) {
          copies.add(value);
          return const a.Result<void>.success(null);
        });
      await tester.pumpWidget(
        RepaintBoundary(
          key: _screen,
          child: ArcaneApp(
            services: services,
            child: a.ArcaneThemeProvider(
              theme: style.themeFor(false),
              brightness: a.Brightness.light,
              child: a.ArcaneScrollArea(
                height: 900,
                padding: a.EdgeInsets.symmetric(horizontal: margin),
                child: Article(page: page, open: (_) {}, viewportWidth: 375),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final listing = find
          .textContaining(
            lexicon
                ? 'dependency_overrides:'
                : "import 'package:arcane_jaspr/arcane_jaspr.dart';",
            findRichText: true,
          )
          .first;
      final copy = find
          .byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == 'Copy code',
          )
          .first;
      await Scrollable.ensureVisible(tester.element(copy), alignment: .5);
      await tester.pumpAndSettle();
      final scroll = Scrollable.of(
        tester.element(listing),
        axis: Axis.horizontal,
      );
      final viewport = find.byWidget(scroll.widget);
      final bounds = tester.getRect(viewport);
      final edge = margin + style.light.codeBorderWidth;
      expect(bounds.left, closeTo(edge, .1));
      expect(bounds.right, closeTo(375 - edge, .1));
      final before = tester.getRect(copy);
      final inset = switch (theme) {
        'ascii' => lexicon ? 12 : 24,
        'neubrutalism' => 11,
        _ => 20,
      };
      expect(before.right, closeTo(375 - margin - inset, .1));
      expect(before.height, theme == 'ascii' ? 44 : 40);
      final source = tester.widget<RichText>(listing).text.toPlainText();

      expect(scroll.position.maxScrollExtent, greaterThan(0));
      if (theme == 'ascii' && !lexicon) {
        // Copy overlaps the first line. Its backing must leave the glyphs
        // intact even at the bottom edge of the 44px touch target.
        final sample = Rect.fromLTWH(
          before.left + 4,
          before.bottom - 7,
          before.width - 8,
          18,
        );
        final underCopy = await _ink(tester, sample);
        // Shift by a whole number of pixels to preserve antialiasing.
        final offset = before.width.ceilToDouble();
        scroll.position.jumpTo(offset);
        await tester.pumpAndSettle();
        final clear = await _ink(tester, sample.shift(Offset(-offset, 0)));
        expect(clear, greaterThan(0));
        expect(
          underCopy,
          closeTo(clear, clear * .02),
          reason: 'Copy obscures the first import',
        );
        scroll.position.jumpTo(0);
        await tester.pumpAndSettle();
      }
      await tester.timedDragFrom(
        bounds.center,
        const Offset(-500, 0),
        const Duration(milliseconds: 500),
      );
      await tester.pumpAndSettle();
      expect(
        scroll.position.pixels,
        closeTo(scroll.position.maxScrollExtent, .1),
      );
      expect(tester.getRect(copy), before);
      if (theme == 'ascii') {
        // Scrolling a long listing must leave both right hooks on the frame.
        for (final (start, end) in [('╭─', '╮'), ('╰─', '╯')]) {
          final rule = tester.getRect(
            find.textContaining(RegExp('^$start')).first,
          );
          final hook = tester.getRect(find.text(end).first);
          expect(rule.left, closeTo(margin, .1));
          expect(hook.left, closeTo(rule.right, .1));
          expect(hook.right, closeTo(375 - margin, .1));
          expect(hook.center.dy, closeTo(rule.center.dy, .1));
          expect(hook.width, greaterThan(0));
        }
        await tester.tapAt(before.bottomCenter - const Offset(0, 2));
      } else {
        await tester.tap(copy);
      }
      await tester.pump();
      expect(copies, [source]);
      await tester.pumpWidget(const SizedBox.shrink());
    }, variant: TargetPlatformVariant.only(platform));
  }
}
