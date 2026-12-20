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
  // Logical pixels in the Introduction. The last interval spans the second
  // long listing, measured from its own heading so the fallback fonts can
  // wrap the earlier paragraphs differently on a clean checkout.
  for (final (id, width, first, second, third, interval) in [
    ('ascii', 375, 359, 716, 1129, 1159),
    ('ascii', 1440, 281, 582, 911, 1073),
    ('minimalism', 375, 292, 557, 878, 1037),
    ('minimalism', 1440, 287, 524, 790, 1009),
    ('shadcn', 375, 292, 557, 878, 1037),
    ('shadcn', 1440, 287, 524, 790, 1009),
    // Courier New matches the desktop original at 895.77px and the
    // mobile reader at 1165.77px. Hack has a shorter inline baseline.
    ('win95', 375, 348, 736, hasCourierNew ? 1166 : 1162, 1354),
    ('win95', 1440, 294, 574, hasCourierNew ? 896 : 892, 1282),
    ('neon', 375, 286, 543, 851, 961),
    ('neon', 1440, 283, 514, 770, 935),
    ('neucomic', 375, 343, 665, 1043, 1080),
    ('neucomic', 1440, 395, 714, 1061, 1077),
    ('neubrutalism', 375, 346, 677, 1063, 1126),
    ('neubrutalism', 1440, 398, 728, 1085, 1152),
  ]) {
    testWidgets('$id section positions across code blocks at ${width}px', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width.toDouble(), 900);
      addTearDown(tester.view.reset);
      final style = originalStyles.firstWhere((s) => s.id == id);
      final services = a.PlatformServices()
        ..register(
          a.Operation.read,
          (_) => a.Result.success(
            jsonEncode({'Jaspr': style.theme.name, 'dark': false}),
          ),
        );
      await tester.pumpWidget(
        ArcaneApp(services: services, child: const DocsApp()),
      );
      await tester.pumpAndSettle();
      double y(String heading) => tester
          .getTopLeft(
            find.byWidgetPredicate(
              (w) =>
                  w is Text &&
                  (w.data ?? w.textSpan?.toPlainText()) == heading &&
                  (w.style?.fontSize ?? w.textSpan?.style?.fontSize ?? 0) >= 24,
              description: heading,
            ),
          )
          .dy;
      expect(y('Primary Import'), closeTo(first, 1));
      expect(y('Advanced Imports'), closeTo(second, 1));
      // Bangers headings share body text with two possible family aliases.
      expect(
        y('Same UI in Plain Jaspr'),
        closeTo(third, id == 'neucomic' ? 2 : 1),
      );
      expect(
        y('Why The Arcane Version Exists') - y('Build With Arcane Jaspr'),
        closeTo(interval, 1),
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }
}
