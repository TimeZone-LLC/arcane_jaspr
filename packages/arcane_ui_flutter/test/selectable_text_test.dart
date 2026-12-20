import 'dart:ui' show PointerDeviceKind;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CSS line height splits leading evenly for titles and prose', (
    tester,
  ) async {
    const title = a.TextStyle(fontSize: 72, height: .94);
    const body = a.TextStyle(fontSize: 16, height: 1.72);
    await tester.pumpWidget(
      const ArcaneApp(
        child: a.Column(
          children: [
            a.Text('Title', style: title),
            a.RichText(
              style: body,
              children: [a.Text('Body', style: body)],
            ),
          ],
        ),
      ),
    );
    for (final label in ['Title', 'Body']) {
      final finder = find.byWidgetPredicate(
        (w) => w is f.RichText && w.text.toPlainText() == label,
      );
      final text = tester.widget<f.RichText>(finder);
      final run = text.text.getSpanForPosition(const f.TextPosition(offset: 0));
      expect(run!.style!.leadingDistribution, f.TextLeadingDistribution.even);
    }
  });

  testWidgets('plain code and its line numbers keep the same fractional grid', (
    tester,
  ) async {
    const style = a.TextStyle(
      fontSize: 13,
      height: 1.65,
      fontFamily: 'Courier New',
    );
    const count = 30;
    final source = List.generate(
      count,
      (i) => i == 2 ? '' : 'item($i);',
    ).join('\n');
    final numbers = List.generate(count, (i) => '${i + 1}').join('\n');
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final scale in [1.0, 1.25, 2.0]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpWidget(
        ArcaneApp(
          child: a.SingleChildScrollView(
            child: a.SingleChildScrollView(
              scrollDirection: a.Axis.horizontal,
              child: a.Row(
                children: [
                  a.Text(
                    numbers,
                    style: style,
                    whiteSpace: a.WhiteSpace.pre,
                    selectable: false,
                  ),
                  a.Text(
                    source,
                    role: a.TextRole.code,
                    style: style,
                    whiteSpace: a.WhiteSpace.pre,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final value in [numbers, source]) {
        final run = find.text(value, findRichText: true);
        expect(run, findsOneWidget);
        expect(
          tester.getSize(run).height,
          closeTo(count * 13 * 1.65 * scale, .51),
        );
        expect(
          find.ancestor(of: run, matching: find.byType(f.SelectionArea)),
          value == source ? findsOneWidget : findsNothing,
        );
      }
    }
  });

  testWidgets(
    'fractional code advances preserve source and follow text scaling',
    (tester) async {
      const style = a.TextStyle(
        fontFamily: 'monospace',
        fontSize: 13,
        height: 27.52 / 13,
      );
      const source = 'void main() {\n\n  print("ok");\n}';
      const code = a.RichText(
        style: style,
        children: [
          a.Text('void ', role: a.TextRole.code, style: style),
          a.Text(
            'main() {\n\n  print("ok");\n}',
            role: a.TextRole.code,
            style: style,
          ),
        ],
      );
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final scale in [1.0, 1.25, 2.0]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pumpWidget(
          const ArcaneApp(
            child: a.Center(
              child: a.SingleChildScrollView(
                scrollDirection: a.Axis.horizontal,
                child: code,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final run = find.text(source, findRichText: true);
        expect(run, findsOneWidget);
        expect(tester.getSize(run).height, closeTo(4 * scale * 27.52, .5));
        expect(
          find.ancestor(of: run, matching: find.byType(f.SelectionArea)),
          findsOneWidget,
        );
      }
    },
  );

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
