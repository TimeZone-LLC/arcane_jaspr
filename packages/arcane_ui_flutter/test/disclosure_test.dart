import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('changing the disclosure branch preserves the editable child', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const f.Size(320, 640);
    addTearDown(tester.view.reset);
    final services = a.PlatformServices();
    Future<void> render(bool lines) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.ArcaneDisclosure(
            summary: const a.Text('Notes'),
            open: true,
            showTreeLines: lines,
            child: a.TextInput(label: 'Draft', onChanged: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await render(true);
    final editor = find.byType(f.EditableText);
    final controller = tester.widget<f.EditableText>(editor).controller;
    final start = tester.getTopLeft(editor).dx;
    await tester.enterText(editor, 'Keep me');
    await render(false);
    expect(start - tester.getTopLeft(editor).dx, closeTo(24, 0.01));
    expect(tester.widget<f.EditableText>(editor).controller, same(controller));
    expect(controller.text, 'Keep me');
    await tester.tap(find.widgetWithText(f.TextButton, 'Notes'));
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
