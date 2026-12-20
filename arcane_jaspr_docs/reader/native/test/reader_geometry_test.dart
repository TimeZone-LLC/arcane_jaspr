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
  // Chromium positions in the original Introduction at 1x, in logical pixels.
  // Narrow Win95 uses the readable web reader column. Check the first
  // heading against the viewport, then measure from the first heading of
  // each group so initial font rounding does not mask a code spacing error.
  for (final (id, width, first, second, third, interval) in [
    ('ascii', 375, 359.66, 716.66, 1129.66, 1159.0),
    ('ascii', 1440, 280.92, 581.92, 910.92, 1073.0),
    ('minimalism', 375, 292.39, 557.39, 878.39, 1037.0),
    ('minimalism', 1440, 287.58, 524.58, 789.58, 1009.0),
    ('shadcn', 375, 292.39, 557.39, 878.39, 1037.0),
    ('shadcn', 1440, 287.58, 524.58, 789.58, 1009.0),
    // Courier New matches the desktop original at 895.77px and the
    // mobile reader at 1165.77px. Hack has a shorter inline baseline.
    ('win95', 375, 348.39, 736.39, hasCourierNew ? 1165.77 : 1162, 1354.0),
    ('win95', 1440, 294.39, 574.39, hasCourierNew ? 895.77 : 892, 1282.0),
    ('neon', 375, 285.17, 540.55, 847.52, 960.0),
    ('neon', 1440, 282.77, 512.55, 768.33, 934.41),
    ('neucomic', 375, 340.73, 660.39, 1035.08, 1078.09),
    ('neucomic', 1440, 393.7, 711.05, 1055.91, 1075.78),
    ('neubrutalism', 375, 343.53, 672.39, 1056.28, 1124.09),
    ('neubrutalism', 1440, 396.5, 725.44, 1081.89, 1151.77),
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
      final top = y('Primary Import');
      expect(top, closeTo(first, 1));
      expect(y('Advanced Imports') - top, closeTo(second - first, 1));
      // Bangers headings share body text with two possible family aliases.
      expect(
        y('Same UI in Plain Jaspr') - top,
        closeTo(third - first, id == 'neucomic' ? 2 : 1),
      );
      expect(
        y('Why The Arcane Version Exists') - y('Build With Arcane Jaspr'),
        closeTo(interval, 1),
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }
}
