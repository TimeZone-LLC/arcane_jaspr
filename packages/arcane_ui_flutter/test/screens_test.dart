import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'screen reflows without replacing the focused editor or covering actions',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const f.Size(320, 640);
      addTearDown(tester.view.reset);
      final events = <String>[];
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Screen(
            sidebar: a.Logo(
              title: 'Notes',
              href: '/notes',
              onNavigate: (uri) => events.add(uri.path),
            ),
            header: const a.Text('Editor'),
            footer: a.Button(
              label: 'Close',
              onPressed: () => events.add('close'),
            ),
            fab: a.Fab(
              icon: a.ArcaneIcon.plus(),
              label: 'Create',
              onPressed: () => events.add('add'),
            ),
            foreground: const a.SizedBox.shrink(),
            child: const a.TextInput(label: 'Draft'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final field = find.byType(f.EditableText);
      await tester.enterText(field, 'Private draft');
      final editor = tester.widget<f.EditableText>(field);
      for (final width in [1024, 375, 768]) {
        tester.view.physicalSize = f.Size(width.toDouble(), 640);
        await tester.pumpAndSettle();
        final updated = tester.widget<f.EditableText>(field);
        expect(updated.controller, same(editor.controller));
        expect(updated.controller.text, 'Private draft');
        expect(updated.focusNode.hasFocus, isTrue);
        expect(tester.takeException(), isNull);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(events, ['add']);
      await tester.tap(find.text('Close'));
      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();
      expect(events, ['add', 'close', '/notes']);
    },
  );

  testWidgets('long header and footer leave a bounded expanding body', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: const a.SliverScreen(
          header: a.SizedBox(height: 1000),
          footer: a.SizedBox(height: 1000),
          sliver: a.Column(children: [a.Expanded(child: a.Text('Body'))]),
        ),
      ),
    );
    for (final size in [const f.Size(1024, 600), const f.Size(320, 480)]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Body'), findsOneWidget);
    }
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Body'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Body')).dy, lessThan(480));
  });
}
