import 'package:arcane_docs_native/main.dart' as host;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> readButtonPage(WidgetTester tester) async {
  host.main();
  await tester.pumpAndSettle();
  expect(find.text('Arcane Docs'), findsWidgets);
  expect(find.text('Introduction'), findsWidgets);

  final menu = find.bySemanticsLabel('Browse docs');
  if (menu.evaluate().isNotEmpty) {
    await tester.tap(menu);
    await tester.pumpAndSettle();
  }

  final search = find.byWidgetPredicate(
    (widget) =>
        widget is TextField && widget.decoration?.hintText == 'Search docs',
    description: 'Search docs field',
  );
  await tester.enterText(search, 'button');
  await tester.pumpAndSettle();
  await tester.tap(find.text('Button').hitTestable().first);
  await tester.pumpAndSettle();
  expect(find.text('Button'), findsWidgets);
  final bookmark = find.text('Bookmark page');
  await tester.ensureVisible(bookmark);
  await tester.tap(bookmark);
  await tester.pumpAndSettle();
  expect(find.text('Remove bookmark'), findsOneWidget);
}
