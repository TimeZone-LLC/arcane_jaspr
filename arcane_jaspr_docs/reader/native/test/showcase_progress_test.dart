import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (id, inset) in [('win95', 24.0), ('neubrutalism', 44.0)]) {
    testWidgets('$id progress keeps its vertical inset across updates', (
      tester,
    ) async {
      final style = originalStyles.firstWhere((s) => s.id == id);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 900);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.ArcaneThemeProvider(
            theme: style.theme,
            reduceMotion: true,
            child: a.SingleChildScrollView(
              child: showcaseDemo('progress', viewportWidth: 1440),
            ),
          ),
        ),
      );
      await tester.pump();
      for (var step = 0; step <= 3; step++) {
        final action = find.text(
          step < 3 ? 'Advance progress' : 'Restart progress',
        );
        expect(action, findsOneWidget);
        final insets = tester.widgetList<Padding>(
          find.ancestor(of: action, matching: find.byType(Padding)),
        );
        expect(
          insets.map((p) => p.padding),
          contains(EdgeInsets.symmetric(vertical: inset)),
        );
        await tester.tap(action);
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(find.text('Advance progress'), findsOneWidget);
    });
  }
}
