import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const labels = ['Name', 'Role', 'Status'];
  const rows = [
    [a.Text('Alex'), a.Text('Admin'), a.Text('Active')],
    [a.Text('Sam'), a.Text('Editor'), a.Text('Pending')],
    [a.Text('Rae'), a.Text('Viewer'), a.Text('Active')],
  ];
  final data = a.DataTable<List<a.Text>>(
    items: rows,
    columns: [
      for (final (i, label) in labels.indexed)
        a.DataColumn(header: label, builder: (values) => values[i]),
    ],
  );
  for (final style in a.ButtonStyleId.values) {
    testWidgets(
      '${style.name} text tables preserve columns on compact screens',
      (tester) async {
        final theme = a.ArcaneTheme(
          style.name,
          columns: a.ArcaneTheme.grid,
          colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
          controls: a.ControlConfig(buttonStyle: style),
        );
        for (final grid in [
          data,
          const a.StaticTable(headers: labels, rows: rows),
        ]) {
          await tester.pumpWidget(
            ArcaneApp(
              child: a.Theme(
                data: theme,
                child: a.Center(child: a.SizedBox(width: 210, child: grid)),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Viewer'), findsOneWidget);
          expect(
            tester.getTopLeft(find.text('Alex')).dy,
            closeTo(tester.getTopLeft(find.text('Admin')).dy, .1),
          );
          expect(
            tester.getTopLeft(find.text('Pending')).dy,
            greaterThan(tester.getTopLeft(find.text('Admin')).dy),
          );
          expect(tester.getSize(find.byType(Table)).width, greaterThan(160));
          // Height of the original CSS grid, excluding the outer frame.
          // The two tables share typography but can have different insets.
          final expected = switch (style) {
            a.ButtonStyleId.ascii => grid == data ? 215.97 : 227.97,
            a.ButtonStyleId.neon => grid == data ? 196.38 : 208.38,
            a.ButtonStyleId.minimalism || a.ButtonStyleId.shadcn => 157.67,
            a.ButtonStyleId.neucomic => 197.91,
            a.ButtonStyleId.neubrutalism => grid == data ? 212.48 : 228.48,
            a.ButtonStyleId.win95 => null,
          };
          if (expected != null) {
            expect(
              tester.getSize(find.byType(Table)).height,
              closeTo(expected, .1),
            );
          }
          expect(tester.takeException(), isNull);
        }
      },
    );
  }
}
