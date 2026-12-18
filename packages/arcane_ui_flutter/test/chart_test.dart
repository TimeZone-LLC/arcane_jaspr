import 'dart:ui' show FontFeature;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('only the chart value column uses the theme digit spacing', (
    tester,
  ) async {
    for (final id in [
      a.ButtonStyleId.shadcn,
      a.ButtonStyleId.minimalism,
      a.ButtonStyleId.neucomic,
      a.ButtonStyleId.neubrutalism,
      a.ButtonStyleId.win95,
    ]) {
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: a.ArcaneTheme(
              id.name,
              columns: a.ArcaneTheme.grid,
              controls: a.ControlConfig(buttonStyle: id),
              colors: a.Palette.fromSeed(
                const a.ThemeSeed(primary: 0xff059669),
              ),
            ),
            child: const a.ArcaneChart(
              points: [a.ArcaneChartPoint(label: 'Sample', value: 18)],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      bool tabular(String value) =>
          tester
              .widget<f.Text>(find.text(value))
              .style
              ?.fontFeatures
              ?.contains(const FontFeature.tabularFigures()) ??
          false;
      expect(tabular('Sample'), isFalse, reason: id.name);
      expect(tabular('18'), id != a.ButtonStyleId.shadcn, reason: id.name);
    }
  });

  testWidgets(
    'bounds change without replacing the editor or clipping a narrow parent',
    (tester) async {
      final services = a.PlatformServices();
      final edits = <String>[];
      Future<void> resize(double width) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.Column(
              crossAxisAlignment: a.CrossAxisAlignment.start,
              children: [
                a.SizedBox(
                  width: width,
                  child: a.TextArea(
                    id: 'notes',
                    label: 'Notes',
                    rows: 12,
                    minWidth: 210,
                    maxWidth: 300,
                    minHeight: 110,
                    maxHeight: 160,
                    onChanged: edits.add,
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await resize(480);
      final field = find.byType(f.TextField);
      expect(tester.getSize(field), const f.Size(300, 160));
      final controller = tester.widget<f.TextField>(field).controller!;
      await tester.enterText(field, 'Pending draft');
      await resize(180);
      expect(tester.getSize(field), const f.Size(180, 160));
      expect(tester.widget<f.TextField>(field).controller, same(controller));
      expect(controller.text, 'Pending draft');
      expect(edits, ['Pending draft']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('chart uses the chosen color on each proportional bar', (
    tester,
  ) async {
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: const a.ArcaneChart(
          color: a.Color(0xff2867bb),
          points: [
            a.ArcaneChartPoint(label: 'Past', value: -4),
            a.ArcaneChartPoint(label: 'Now', value: .25),
            a.ArcaneChartPoint(label: 'Next', value: .5),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final bars = tester.widgetList<f.LinearProgressIndicator>(
      find.byType(f.LinearProgressIndicator),
    );
    expect(bars.map((b) => b.value), [0, .5, 1]);
    expect(bars.map((b) => b.color), everyElement(const f.Color(0xff2867bb)));
    expect(tester.takeException(), isNull);
  });
}
