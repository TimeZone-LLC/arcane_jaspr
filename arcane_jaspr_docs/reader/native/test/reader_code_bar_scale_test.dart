import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reader_test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadReaderTestFonts);

  testWidgets('ASCII copy failure stays readable at 320px and 2x text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 720);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final style = originalStyles.firstWhere((s) => s.id == 'ascii');
    final services = a.PlatformServices()
      ..register(
        a.Operation.copy,
        (_) => const a.Result<void>.problem(a.ServiceStatus.failure),
      );
    await tester.pumpWidget(
      ArcaneApp(
        services: services,
        child: a.ArcaneThemeProvider(
          theme: style.theme,
          child: a.ArcaneScrollArea(
            height: 720,
            padding: const a.EdgeInsets.symmetric(horizontal: 13.6),
            child: showcaseDemo('separator', viewportWidth: 320),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Copy'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final failure = find.text('Copy failed');
    expect(failure, findsOneWidget);
    final bounds = tester.getRect(failure);
    final overflow = tester.takeException();
    await tester.pump(const Duration(seconds: 2));
    expect(overflow, isNull, reason: 'Copy failed label at $bounds');
    expect(bounds.right, lessThanOrEqualTo(320));
    expect(find.text('Copy'), findsOneWidget);
  });
}
