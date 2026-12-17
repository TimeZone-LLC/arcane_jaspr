import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'row actions, selection, inline actions and sorting stay independent',
    (tester) async {
      final events = <String>[];
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.DataTable<String>(
            items: const ['Beta', 'Alpha'],
            selectable: true,
            rowLabel: (item) => item,
            onRowTap: (item) => events.add('open $item'),
            columns: [
              a.DataColumn(
                header: 'Task',
                sortable: true,
                builder: (item) => a.Text(item),
              ),
              a.DataColumn(
                header: 'Edit',
                builder: (item) => a.Button(
                  label: 'Edit $item',
                  onPressed: () => events.add('edit $item'),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Select Beta'), findsOneWidget);
      expect(find.bySemanticsLabel('Open Beta'), findsOneWidget);
      final checks = find.byType(f.Checkbox);
      List<bool?> values() =>
          tester.widgetList<f.Checkbox>(checks).map((c) => c.value).toList();
      expect(values(), [false, false, false]);
      await tester.tap(checks.at(1));
      await tester.pumpAndSettle();
      expect(values(), [null, true, false]);
      await tester.tap(find.text('Task ↕'));
      await tester.pumpAndSettle();
      expect(values(), [null, false, true]);
      expect(
        tester.getTopLeft(find.text('Alpha')).dy,
        lessThan(tester.getTopLeft(find.text('Beta')).dy),
      );
      await tester.tap(checks.first);
      await tester.pumpAndSettle();
      expect(values(), [true, true, true]);
      await tester.tap(find.text('Edit Alpha'));
      await tester.tap(find.text('Beta'));
      await tester.tap(find.text('Open').first);
      await tester.pumpAndSettle();
      expect(events, ['edit Alpha', 'open Beta', 'open Alpha']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('sticky heading stays above scrolling rows at double text size', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const f.Size(320, 840);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.DataTable<int>(
          items: List.generate(20, (i) => i),
          stickyHeader: true,
          maxHeight: 220,
          selectable: true,
          columns: [
            a.DataColumn(
              header: 'Session',
              sortable: true,
              builder: (i) => a.Text('Item $i'),
            ),
            a.DataColumn(
              header: 'Status',
              builder: (_) => const a.Text('On time'),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final title = find.text('Session ↕');
    final before = tester.getTopLeft(title);
    final first = tester.getTopLeft(find.text('Item 0'));
    await tester.drag(find.text('Item 1'), const f.Offset(0, -150));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(title), before);
    expect(tester.getTopLeft(find.text('Item 0')).dy, lessThan(first.dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'compact rows put labels above each value and disable read-only selection',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const f.Size(320, 840);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.DataTable<String>(
            items: const ['Alpha', 'Beta'],
            selectable: true,
            selectedItems: const {'Beta'},
            columns: [
              a.DataColumn(header: 'Name', builder: (item) => a.Text(item)),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final names = find.text('Name');
      expect(names, findsNWidgets(2));
      expect(
        tester.getTopLeft(names.first).dy,
        lessThan(tester.getTopLeft(find.text('Alpha')).dy),
      );
      expect(
        tester.getTopLeft(names.last).dy,
        lessThan(tester.getTopLeft(find.text('Beta')).dy),
      );
      final boxes = tester.widgetList<f.Checkbox>(find.byType(f.Checkbox));
      expect(boxes.map((c) => c.value), [null, false, true]);
      expect(boxes.every((c) => c.onChanged == null), isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
