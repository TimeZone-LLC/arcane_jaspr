import 'package:arcane_docs_native/main.dart' as host;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> readButtonPage(WidgetTester tester) async {
  host.main();
  await tester.pumpAndSettle();
  expect(find.text('ARCANEJASPR'), findsWidgets);
  expect(find.text('Introduction'), findsWidgets);

  final menu = find.text('[≡]');
  if (menu.evaluate().isNotEmpty) {
    await tester.tap(menu);
    await tester.pumpAndSettle();
  }

  final search = find.byWidgetPredicate(
    (widget) =>
        widget is TextField && widget.decoration?.hintText == 'Search docs...',
    description: 'Search docs field',
  );
  expect(
    search,
    findsOneWidget,
    reason: tester
        .widgetList<Text>(find.byType(Text))
        .take(25)
        .map((t) => t.data)
        .join("|"),
  );
  await tester.enterText(search, 'button');
  await tester.pumpAndSettle();
  await tester.tap(find.text('Button').hitTestable().first);
  await tester.pumpAndSettle();
  expect(find.text('Button'), findsWidgets);
  final counter = find.text('Clicked 0');
  await tester.ensureVisible(counter);
  await tester.pumpAndSettle();
  final hold = await tester.startGesture(tester.getCenter(counter));
  await tester.pump(const Duration(milliseconds: 800));
  final button = find.ancestor(
    of: counter,
    matching: find.byType(FilledButton),
  );
  expect(find.descendant(of: button, matching: find.text('✓')), findsOneWidget);
  expect(find.text('Clicked 1'), findsNothing);
  await hold.cancel();
  await tester.pumpAndSettle();
  expect(find.descendant(of: button, matching: find.text('→')), findsOneWidget);
  await tester.tap(counter);
  await tester.pumpAndSettle();
  expect(find.text('Clicked 1'), findsOneWidget);
}
