import 'dart:ui' show GestureSettings;

import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reader_test_fonts.dart';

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
        ArcaneApp(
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
      await tester.tap(copy);
      await tester.pump();
      expect(copies, [source]);
      await tester.pumpWidget(const SizedBox.shrink());
    }, variant: TargetPlatformVariant.only(platform));
  }
}
