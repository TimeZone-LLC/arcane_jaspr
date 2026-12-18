import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_docs/theme_demos.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reader_test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadReaderTestFonts);
  testWidgets('Lexicon motion scales and stacks within its own column', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 1100);
    addTearDown(tester.view.reset);
    final style = lexiconStyles.firstWhere((s) => s.id == 'minimalism');
    final services = a.PlatformServices();
    final demo = themeDemo('lexicon/features/ascii-motion')!;
    for (final width in [320.0, 607.0, 608.0, 1000.0]) {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.ArcaneThemeProvider(
            theme: style.theme,
            reduceMotion: true,
            child: a.Center(
              child: a.SizedBox(
                width: width,
                child: a.SingleChildScrollView(child: demo),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final title = find.text('Space for the words.');
      final heading = tester.getRect(title);
      final orbit = tester.getRect(find.byType(Flow));
      final caption = find.text('Paper / ink / motion');
      final font = DefaultTextStyle.of(tester.element(caption)).style;
      expect(font.fontSize, 12);
      expect(font.fontFamily, style.theme.fonts!.mono);
      expect(
        tester.widget<Text>(title).style!.fontSize,
        (width * .07).clamp(40, 68),
      );
      // Widget tests substitute a square test font for system-ui.
      // Verify the wrapping measure independently of that face's glyphs.
      expect(heading.width, closeTo((width * .07).clamp(40, 68) * 4.5, .01));
      // Ghost buttons supply their typography through DefaultTextStyle.
      // Hack is the bundled face from the original button's mono stack.
      final replay = find.text('Replay entrance');
      final buttonFont = DefaultTextStyle.of(tester.element(replay)).style
          .merge(tester.widget<Text>(replay).style);
      expect(buttonFont.fontFamily, 'Hack');
      expect(buttonFont.fontSize, 14);
      expect(buttonFont.fontWeight, FontWeight.w500);
      expect(buttonFont.letterSpacing, -.21);
      expect(buttonFont.height, closeTo(20 / 14, .001));
      expect(orbit.width, orbit.height);
      if (width < 608) {
        expect(orbit.top, greaterThan(heading.bottom));
        expect(orbit.width, width.clamp(0, 368));
      } else {
        expect(orbit.left, greaterThan(heading.right));
        expect(orbit.width, ((width - 32) / 2).clamp(0, 368));
      }
      expect(find.text('Motion paused'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
