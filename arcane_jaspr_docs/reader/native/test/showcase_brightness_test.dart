import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_docs/theme_demos.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final id in ['minimalism', 'ascii']) {
    testWidgets('$id follows reader brightness without resetting the demo', (
      tester,
    ) async {
      final ascii = id == 'ascii';
      final reader = originalStyles.firstWhere(
        (s) => s.id == 'ascii' && s.palette == 'amber',
      );
      final showcase = ascii
          ? reader
          : originalStyles.firstWhere((s) => s.id == id);
      final demo = themeDemo('jaspr/$id')!;
      final services = a.PlatformServices();

      Future<void> show(bool dark) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.ArcaneThemeProvider(
              theme: reader.themeFor(dark),
              brightness: dark ? a.Brightness.dark : a.Brightness.light,
              reduceMotion: true,
              child: a.ArcaneScrollArea(height: 600, child: demo),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      void expectMode(bool dark) {
        final palette = (dark ? showcase.dark : showcase.light).tokens;
        final theme = Theme.of(tester.element(find.text('Reset')));
        expect(theme.colorScheme.surface, Color(palette.card));
        expect(theme.colorScheme.onSurface, Color(palette.foreground));
        if (ascii) {
          final tile = find.widgetWithText(SwitchListTile, 'Dark');
          expect(tester.widget<SwitchListTile>(tile).value, dark);
        } else {
          expect(find.text(dark ? 'Use paper' : 'Use ink'), findsOneWidget);
        }
      }

      Future<void> tap(String label) async {
        final target = find.text(label);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      // Start in the opposite mode to each showcase's former fixed default.
      await show(!ascii);
      expectMode(!ascii);
      await tap('Clicked 0');
      await show(ascii);
      expectMode(ascii);
      await tap(ascii ? 'Dark' : 'Use ink');
      expectMode(!ascii);
      await show(ascii); // A same-mode rebuild preserves local adjustments.
      expectMode(!ascii);
      await tap(ascii ? 'Dark' : 'Use paper');
      expectMode(ascii);
      await show(!ascii);
      expectMode(!ascii);
      expect(find.text('Clicked 1'), findsOneWidget);
    });
  }
}
