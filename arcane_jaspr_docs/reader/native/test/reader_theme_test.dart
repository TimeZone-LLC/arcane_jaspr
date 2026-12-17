import 'package:arcane_docs/app.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final width in [320.0, 900.0, 1160.0, 1440.0]) {
    testWidgets('Reader stylesheet menu at ${width}px', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 760);
      addTearDown(tester.view.reset);
      String? preference;
      final services = a.PlatformServices()
        ..register(a.Operation.read, (_) => const a.Result.success(null))
        ..register(a.Operation.write, (data) {
          preference = data.value;
          return const a.Result<void>.success(null);
        });
      await tester.pumpWidget(
        ArcaneApp(services: services, child: const DocsApp()),
      );
      await tester.pumpAndSettle();
      if (width == 320) {
        await tester.tap(find.text('[≡]'));
        await tester.pumpAndSettle();
      }
      final styles = <String, OriginalStyle>{};
      for (final s in originalStyles) {
        styles.putIfAbsent(s.id, () => s);
      }
      expect(styles, hasLength(7));
      expect(originalStyles, hasLength(33));
      expect(lexiconStyles, hasLength(21));
      for (final s in styles.values) {
        await tester.tap(
          find
              .byWidgetPredicate(
                (w) => w is Semantics && w.properties.label == 'Reader theme',
              )
              .first,
        );
        await tester.pumpAndSettle();
        final option = find.text(s.name).last;
        await tester.ensureVisible(option);
        await tester.pumpAndSettle();
        await tester.tap(option);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: s.name);
        expect(preference, contains(s.theme.name));
      }
    });
  }
}
