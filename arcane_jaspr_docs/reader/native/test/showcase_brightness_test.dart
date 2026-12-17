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

      String appearanceButton(bool dark) =>
          ascii ? (dark ? 'Light' : 'Dark') : (dark ? 'Use paper' : 'Use ink');

      void expectMode(bool dark) {
        final palette = (dark ? showcase.dark : showcase.light).tokens;
        final button = find.text(appearanceButton(dark));
        expect(button, findsOneWidget);
        final theme = Theme.of(tester.element(button));
        expect(theme.colorScheme.surface, Color(palette.card));
        expect(theme.colorScheme.onSurface, Color(palette.foreground));
        expect(find.text(ascii ? 'Still' : 'PAUSED'), findsOneWidget);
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
      await tap(appearanceButton(ascii));
      expectMode(!ascii);
      await show(ascii); // A same-mode rebuild preserves local adjustments.
      expectMode(!ascii);
      await tap(appearanceButton(!ascii));
      expectMode(ascii);
      await show(!ascii);
      expectMode(!ascii);
      expect(find.text('Clicked 1'), findsOneWidget);
      await tap(ascii ? 'Reset' : 'Reset example');
      expect(find.text('Clicked 0'), findsOneWidget);
    });
  }
}
