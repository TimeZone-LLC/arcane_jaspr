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

  testWidgets('ASCII checkbox selection survives resizing the preview', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 900);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue =
        '/jaspr/docs/components/checkbox';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final ascii = originalStyles.firstWhere((s) => s.id == 'ascii');
    final services = a.PlatformServices()
      ..register(
        a.Operation.read,
        (_) => a.Result.success(jsonEncode({'Jaspr': ascii.theme.name})),
      );
    await tester.pumpWidget(
      ArcaneApp(services: services, child: const DocsApp()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final row = find.widgetWithText(CheckboxListTile, 'Compact control');
    final motifs = find.textContaining('⠙⠷⣄');
    expect(motifs, findsNothing);
    expect(tester.widget<CheckboxListTile>(row).value, isFalse);
    await tester.tap(row);
    await tester.pump();
    expect(tester.widget<CheckboxListTile>(row).value, isTrue);
    for (final width in [1440.0, 375.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(motifs, width == 1440 ? findsWidgets : findsNothing);
      expect(
        tester.widget<CheckboxListTile>(row).value,
        isTrue,
        reason: 'Selection after resize to $width',
      );
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
