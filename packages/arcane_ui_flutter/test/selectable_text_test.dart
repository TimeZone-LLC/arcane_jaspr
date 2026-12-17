import 'dart:ui' show PointerDeviceKind;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Tab reaches an inline action and then leaves selectable text', (
    tester,
  ) async {
    final actions = <String>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Collection(
          children: [
            a.RichText(
              children: [
                const a.TextSpan('Revision one'),
                a.Button(label: 'Edit', onPressed: () => actions.add('Edit')),
              ],
            ),
            a.Button(
              label: 'Continue',
              onPressed: () => actions.add('Continue'),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
    }
    expect(actions, ['Edit', 'Continue']);
  });

  testWidgets('Tab skips static text and pointer selection still copies it', (
    tester,
  ) async {
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = call.arguments['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    var presses = 0;
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Collection(
          children: [
            const a.Text('Project notes'),
            const a.RichText(children: [a.TextSpan('Revision one')]),
            a.Button(label: 'Continue', onPressed: () => presses++),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(presses, 1);
    for (final (i, expected) in ['Project notes', 'Revision one'].indexed) {
      final text = find.byType(f.SelectionArea).at(i);
      final rect = tester.getRect(text);
      final drag = await tester.startGesture(
        rect.centerLeft + const f.Offset(1, 0),
        kind: PointerDeviceKind.mouse,
      );
      await drag.moveTo(rect.centerRight - const f.Offset(1, 0));
      await tester.pump();
      await drag.up();
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(copied, expected);
    }
  }, variant: const TargetPlatformVariant({f.TargetPlatform.linux}));
}
