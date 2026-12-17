import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('card insets and intrinsic carousel widths follow each sheet', (
    tester,
  ) async {
    for (final style in a.ButtonStyleId.values) {
      final theme = a.ArcaneTheme(
        style.name,
        columns: a.ArcaneTheme.grid,
        bodySize: style == a.ButtonStyleId.win95 ? 24 : 16,
        controls: a.ControlConfig(buttonStyle: style),
        colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff059669)),
      );
      var created = false;
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: a.Collection(
              key: a.ValueKey(style),
              children: [
                const a.Center(
                  child: a.Card.elevated(
                    children: [
                      a.Text.heading3('Project'),
                      a.Text.body('Card value'),
                    ],
                  ),
                ),
                const a.CardCarousel(
                  gap: 12,
                  children: [
                    a.Card(child: a.Text('Slide A')),
                    a.Card(child: a.Text('Slide B')),
                  ],
                ),
                a.Center(
                  child: a.ArcaneEmptyState.noResults(
                    description: 'Try again',
                    action: a.Button.primary(
                      label: 'Create',
                      onPressed: () => created = true,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final inset = switch (style) {
        a.ButtonStyleId.win95 => 16.0,
        a.ButtonStyleId.ascii => 25.6,
        a.ButtonStyleId.neon => 21.0,
        a.ButtonStyleId.neucomic || a.ButtonStyleId.neubrutalism => 35.0,
        _ => 25.0,
      };
      final heading = find.text('Project');
      final card = find
          .ancestor(of: heading, matching: find.byType(f.Material))
          .first;
      expect(
        tester.getSize(card).height,
        closeTo(2 * inset + 51, 1),
        reason: style.name,
      );
      final aSlide = tester.getRect(find.text('Slide A'));
      final bSlide = tester.getRect(find.text('Slide B'));
      expect(
        bSlide.left - aSlide.right,
        closeTo(2 * inset + 12, 1),
        reason: style.name,
      );
      expect(
        tester.widget<f.Text>(find.text('No results found')).style!.fontSize,
        switch (style) {
          a.ButtonStyleId.neubrutalism => 20,
          a.ButtonStyleId.ascii ||
          a.ButtonStyleId.win95 ||
          a.ButtonStyleId.neon => 18.72,
          _ => 18,
        },
      );
      await tester.tap(find.byType(f.FilledButton));
      await tester.pumpAndSettle();
      expect(created, isTrue, reason: style.name);
    }
  });
}
