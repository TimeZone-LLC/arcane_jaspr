import 'dart:convert';

import 'package:arcane_docs/app.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reader_test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadReaderTestFonts);
  for (final (id, width, dark) in [
    ('neubrutalism', 320, false),
    ('neubrutalism', 375, true),
    ('neubrutalism', 1440, true),
    ('ascii', 320, false),
    ('minimalism', 375, false),
    ('neon', 375, true),
    ('shadcn', 375, false),
  ]) {
    testWidgets('Lexicon breadcrumb $id at ${width}px', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width.toDouble(), 900);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.defaultRouteNameTestValue =
          '/lexicon/guide/advanced/keyboard-shortcuts';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      final style = lexiconStyles.firstWhere((s) => s.id == id);
      final css = dark ? style.dark : style.light;
      final services = a.PlatformServices()
        ..register(
          a.Operation.read,
          (_) => a.Result.success(
            jsonEncode({'Lexicon': style.theme.name, 'dark': dark}),
          ),
        );
      await tester.pumpWidget(
        ArcaneApp(services: services, child: const DocsApp()),
      );
      await tester.pumpAndSettle();
      final trail = find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Breadcrumb',
      );
      Finder label(String name) =>
          find.descendant(of: trail, matching: find.text(name));
      TextStyle paint(Finder finder) => tester.widget<Text>(finder).style!;
      final bold = id == 'neubrutalism';
      final ascii = id == 'ascii';
      for (final name in ['Home', 'Guide', 'Advanced']) {
        final link = paint(label(name));
        expect(link.fontWeight, bold ? FontWeight.w700 : FontWeight.w400);
        expect(
          link.decoration,
          bold ? TextDecoration.underline : TextDecoration.none,
        );
        expect(
          link.color,
          Color(
            bold
                ? css.body
                : ascii
                ? css.link
                : css.tokens.mutedForeground,
          ),
        );
      }
      final separators = label(ascii ? '/' : '›');
      expect(separators, findsNWidgets(3));
      expect(paint(separators.last).fontWeight, FontWeight.w400);
      expect(paint(separators.last).color, Color(css.tokens.mutedForeground));
      final current = label('Keyboard and Interaction Shortcuts');
      expect(
        paint(current).fontWeight,
        ascii ? FontWeight.w700 : FontWeight.w400,
      );
      expect(
        paint(current).color,
        Color(ascii ? css.tokens.secondaryForeground : css.tokens.foreground),
      );
      final box = tester.getRect(current);
      expect(box.right, lessThanOrEqualTo(width));
      expect(box.top, tester.getTopLeft(separators.last).dy);
      if (bold && width == 1440) {
        // Original desktop content starts at 363px. The article supplies
        // its own padding and must not inherit the scroll demo's frame.
        expect(tester.getTopLeft(label('Home')).dx, closeTo(363, 1));
      }
      if (bold) {
        final rows = width < 400 ? 1 : 0;
        expect(
          box.top - tester.getTopLeft(label('Home')).dy,
          closeTo(23.8 * rows, 1),
        );
      }
    });
  }
}
