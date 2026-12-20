import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('card labels use normal or explicitly requested letter spacing', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ArcaneApp(
        child: a.Theme(
          data: a.ArcaneTheme(
            'Terminal',
            columns: a.ArcaneTheme.grid,
            controls: a.ControlConfig(buttonStyle: a.ButtonStyleId.ascii),
          ),
          child: a.Card(
            variant: a.CardVariant.ghost,
            child: a.Column(
              children: [
                a.Text('Overview'),
                a.Text('Group', style: a.TextStyle(letterSpacing: .88)),
              ],
            ),
          ),
        ),
      ),
    );
    double tracking(String label) =>
        tester
            .renderObject<RenderParagraph>(find.text(label, findRichText: true))
            .text
            .style!
            .letterSpacing ??
        0;
    expect(tracking('Overview'), 0);
    expect(tracking('Group'), .88);
  });

  testWidgets('wrapped action labels fit their text unless stretched', (
    tester,
  ) async {
    var taps = 0;
    a.Widget action(String label, {bool fill = false, double? width}) =>
        a.Card.ghost(
          onTap: () => taps++,
          fillWidth: fill,
          padding: a.EdgeInsets.zero,
          child: a.Container(
            width: width,
            alignment: a.Alignment.center,
            constraints: const a.BoxConstraints(minHeight: 44),
            padding: const a.EdgeInsets.symmetric(horizontal: 12),
            child: a.Text(label, style: const a.TextStyle(fontSize: 14)),
          ),
        );
    await tester.pumpWidget(
      ArcaneApp(
        child: a.Center(
          child: a.SizedBox(
            width: 240,
            child: a.Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                action('One'),
                action('Two'),
                action('Fill', fill: true),
                action('Fixed', width: 160),
              ],
            ),
          ),
        ),
      ),
    );
    f.Rect rect(String label) => tester.getRect(
      find
          .ancestor(of: find.text(label), matching: find.byType(f.InkWell))
          .first,
    );
    final one = rect('One');
    final two = rect('Two');
    expect(one.height, 44);
    expect(one.width, tester.getSize(find.text('One')).width + 24);
    expect(two.top, one.top);
    expect(two.left, one.right + 12);
    expect(rect('Fill').top, one.bottom + 10);
    expect(rect('Fill').width, 240);
    expect(rect('Fixed').width, 160);
    await tester.tapAt(two.centerLeft + const f.Offset(2, 0));
    expect(taps, 1);
  });

  testWidgets('flat stylesheet cards reserve both edges of a custom border', (
    tester,
  ) async {
    const theme = a.ArcaneTheme(
      'Reader',
      columns: a.ArcaneTheme.grid,
      controls: a.ControlConfig(buttonStyle: a.ButtonStyleId.shadcn),
    );
    const content = a.SizedBox(width: 80, height: 28);
    const panel = a.Card(
      variant: a.CardVariant.flat,
      padding: a.EdgeInsets.zero,
      border: true,
      borderColor: a.Color(0xff808080),
      child: content,
    );
    await tester.pumpWidget(
      const ArcaneApp(
        child: a.Theme(
          data: theme,
          child: a.Center(child: panel),
        ),
      ),
    );
    final edge = panel.outlineWidth(theme);
    final card = find.byType(f.Material).last;
    expect(tester.getSize(card), f.Size(80 + 2 * edge, 28 + 2 * edge));
  });

  testWidgets(
    'empty state measures the action gap from the painted button and keeps its tap area',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final width in [375.0, 1440.0]) {
        tester.view.physicalSize = f.Size(width, 800);
        for (final style in a.ButtonStyleId.values) {
          final theme = a.ArcaneTheme(
            style.name,
            columns: a.ArcaneTheme.grid,
            controls: a.ControlConfig(buttonStyle: style),
            colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff059669)),
          );
          var taps = 0;
          await tester.pumpWidget(
            ArcaneApp(
              child: a.Theme(
                data: theme,
                child: a.Column(
                  children: [
                    a.ArcaneEmptyState.noResults(
                      description: 'Try again',
                      action: a.Button.primary(
                        label: 'Add',
                        onPressed: () => taps++,
                      ),
                    ),
                    const a.Text('Next'),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final reason = '${style.name} at $width';
          final button = find.byType(f.FilledButton);
          final target = tester.getRect(button);
          final face = tester.getRect(
            find.descendant(
              of: button,
              matching: find.byType(f.AnimatedContainer),
            ),
          );
          final (above, below) = switch (style) {
            a.ButtonStyleId.ascii => (0, 24),
            a.ButtonStyleId.neon => (0, 33), // Includes the card border.
            a.ButtonStyleId.win95 => (16, 32),
            a.ButtonStyleId.minimalism || a.ButtonStyleId.shadcn => (20, 24),
            _ => (28, 32),
          };
          final description = tester.getRect(find.text('Try again'));
          final next = tester.getRect(find.text('Next'));
          expect(
            face.top - description.bottom,
            closeTo(above, .01),
            reason: reason,
          );
          expect(next.top - face.bottom, closeTo(below, .01), reason: reason);
          expect(target.height, greaterThanOrEqualTo(48), reason: reason);
          await tester.tapAt(target.topCenter + const f.Offset(0, 1));
          await tester.tapAt(target.bottomCenter - const f.Offset(0, 1));
          expect(taps, 2, reason: reason);
        }
      }
    },
    variant: TargetPlatformVariant.only(f.TargetPlatform.macOS),
  );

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
