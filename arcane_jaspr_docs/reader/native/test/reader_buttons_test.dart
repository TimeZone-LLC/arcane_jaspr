import 'dart:ui' show PointerDeviceKind;

import 'package:arcane_docs/demos.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:flutter_test/flutter_test.dart';

import 'reader_test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late bool localFonts;
  setUpAll(() async {
    await loadReaderTestFonts();
    final assets = await AssetManifest.loadFromAssetBundle(rootBundle);
    localFonts = assets.listAssets().contains(
      'fonts/local/Akzidenz-GroteskPro-500.ttf',
    );
  });

  // Painted dimensions from the original button page in Chromium. Each
  // stylesheet has its own line height, font and padding. See button_styles.cjs.
  for (final (id, widths, heights) in [
    ('ascii', [149.30, 140.23, 113.66], [52, 44, 52]),
    ('minimalism', [107.97, 107.97, 91.53], [36, 36, 36]),
    ('win95', [91.31, 101.5, 75.31], [30, 30, 30]),
    ('neon', [87.73, 97.42, 75.30], [40, 40, 40]),
    ('shadcn', [93.11, 101.89, 80.08], [36, 36, 36]),
    ('neucomic', [115.09, 128.36, 100.45], [43.55, 42, 42]),
    ('neubrutalism', [124.61, 137.61, 109.58], [57.19, 57.19, 57.19]),
  ]) {
    for (final dark in [false, true]) {
      testWidgets(
        '$id ${dark ? "dark" : "light"} button faces, hold and wrap',
        (tester) async {
          final style = originalStyles.firstWhere((s) => s.id == id);
          final classic = id == 'win95';
          final expected = classic && dark ? [94.0, 102.14, 78.11] : widths;
          final exactFont =
              localFonts ||
              id == 'ascii' ||
              id == 'minimalism' ||
              id == 'neubrutalism' ||
              (classic && !dark);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await mouse.addPointer(location: Offset.zero);
          addTearDown(mouse.removePointer);
          for (final mobile in [false, true]) {
            tester.view.physicalSize = Size(mobile ? 375 : 1440, 900);
            await tester.pumpWidget(
              ArcaneApp(
                child: a.ArcaneThemeProvider(
                  theme: style.themeFor(dark),
                  brightness: dark ? a.Brightness.dark : a.Brightness.light,
                  child: a.Center(
                    child: a.SizedBox(
                      // Force one action per row without wrapping the label.
                      width: mobile ? 165 : 600,
                      child: componentDemo('button')!,
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            Rect? previous;
            for (final (i, label) in [
              'Clicked 0',
              'Secondary',
              'Outline',
            ].indexed) {
              final text = find.text(
                id == 'neucomic' ? label.toUpperCase() : label,
              );
              final button = find.ancestor(
                of: text,
                matching: find.byType(FilledButton),
              );
              final face = find
                  .ancestor(of: text, matching: find.byType(AnimatedContainer))
                  .first;
              final target = tester.getRect(button);
              final bounds = tester.getRect(face);
              expect(target.height, greaterThanOrEqualTo(44));
              if (exactFont) expect(bounds.width, closeTo(expected[i], 1));
              expect(
                bounds.height,
                closeTo(classic && mobile ? 44 : heights[i], .1),
              );
              if (previous != null) {
                final gap = mobile
                    ? bounds.top - previous.bottom
                    : bounds.left - previous.right;
                expect(gap, closeTo(8, .1), reason: '$label, mobile=$mobile');
              }
              previous = bounds;
              if (mobile) continue;
              await mouse.moveTo(target.center);
              await tester.pumpAndSettle();
              await mouse.down(target.center);
              await tester.pump(const Duration(milliseconds: 800));
              await tester.pumpAndSettle();
              final shift = id == 'neubrutalism'
                  ? const Offset(2, 2)
                  : id == 'neucomic' && i == 0
                  ? const Offset(3, 3)
                  : Offset.zero;
              expect(tester.getRect(face), bounds.shift(shift));
              expect(tester.getRect(button), target);
              await mouse.moveTo(Offset.zero);
              await mouse.up();
              await tester.pumpAndSettle();
              expect(tester.getRect(face), bounds);
              expect(find.textContaining('selected.'), findsNothing);
            }
          }
        },
        variant: TargetPlatformVariant.only(TargetPlatform.macOS),
      );
    }
  }
}
