import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/sidebar.dart' show Win95SelectionOutline;
import 'package:flutter/material.dart' as f;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Win95 sidebar dots follow the highlight on mode change', (
    tester,
  ) async {
    Win95SelectionOutline? previous;
    for (final dark in [false, true]) {
      final theme = a.ArcaneTheme(
        'win95',
        columns: a.ArcaneTheme.grid,
        controls: const a.ControlConfig(buttonStyle: a.ButtonStyleId.win95),
        colors: a.Palette.fromSeed(
          a.ThemeSeed(primary: 0xff000080, isDark: dark),
        ),
      );
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: const a.Center(
              child: a.ArcaneSidebar(
                showCollapseToggle: false,
                children: [a.ArcaneSidebarItem(label: 'Home', selected: true)],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final outline = tester
          .widgetList<f.CustomPaint>(find.byType(f.CustomPaint))
          .map((paint) => paint.foregroundPainter)
          .whereType<Win95SelectionOutline>()
          .single;
      expect(outline.color, f.Color(dark ? 0xff8e8e8e : 0xffffffff));
      if (previous != null) expect(outline.shouldRepaint(previous), isTrue);
      previous = outline;
    }
  });

  testWidgets(
    'Projects uses the 44px target through each viewport breakpoint',
    (tester) async {
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      for (final (style, breakpoint, desktop) in [
        (a.ButtonStyleId.ascii, 720.0, 32),
        (a.ButtonStyleId.neon, 900.0, 31),
        (a.ButtonStyleId.win95, 900.0, 22),
      ]) {
        tester.view.physicalSize = f.Size(breakpoint, 640) * 2;
        await tester.pumpWidget(
          ArcaneApp(
            child: a.Theme(
              data: a.ArcaneTheme(
                style.name,
                columns: a.ArcaneTheme.grid,
                controls: a.ControlConfig(buttonStyle: style),
                colors: a.Palette.fromSeed(
                  const a.ThemeSeed(primary: 0xff059669),
                ),
              ),
              child: const a.Center(
                child: a.ArcaneSidebar(
                  width: 240,
                  showCollapseToggle: false,
                  children: [
                    a.ArcaneSidebarItem(label: 'Projects', href: '/projects'),
                  ],
                ),
              ),
            ),
          ),
        );
        final link = find.widgetWithText(f.TextButton, 'Projects');
        await tester.pumpAndSettle();
        expect(tester.getSize(link).height, 44, reason: style.name);

        tester.view.physicalSize = f.Size(breakpoint + 1, 640) * 2;
        await tester.pumpAndSettle();
        expect(tester.getSize(link).height, desktop, reason: style.name);
      }
    },
  );

  testWidgets('sidebar uses the sheet density and keeps link actions', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const f.Size(1440, 900);
    addTearDown(tester.view.reset);
    for (final style in a.ButtonStyleId.values) {
      final theme = a.ArcaneTheme(
        style.name,
        columns: a.ArcaneTheme.grid,
        controls: a.ControlConfig(buttonStyle: style),
        colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff059669)),
      );
      Uri? target;
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: a.Center(
              child: a.ArcaneSidebar(
                key: a.ValueKey(style),
                width: 240,
                showCollapseToggle: false,
                onNavigate: (uri) => target = uri,
                header: const a.Text('Workspace'),
                footer: const a.Text('v2.9'),
                children: const [
                  a.ArcaneSidebarItem(label: 'Dashboard', selected: true),
                  a.ArcaneSidebarItem(label: 'Projects', href: '/projects'),
                  a.ArcaneSidebarItem(label: 'Settings', disabled: true),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final (height, stride) = switch (style) {
        a.ButtonStyleId.win95 => (22, 23),
        a.ButtonStyleId.neon => (31, 37),
        a.ButtonStyleId.neucomic => (44, 56),
        a.ButtonStyleId.neubrutalism => (45, 57),
        _ => (32, 40),
      };
      final first = find.widgetWithText(f.TextButton, 'Dashboard');
      final link = find.widgetWithText(f.TextButton, 'Projects');
      expect(
        tester.getSize(first).height,
        closeTo(height, 1),
        reason: style.name,
      );
      expect(
        tester.getTopLeft(link).dy - tester.getTopLeft(first).dy,
        closeTo(stride, 1),
        reason: style.name,
      );
      expect(
        tester
            .widget<f.TextButton>(find.widgetWithText(f.TextButton, 'Settings'))
            .onPressed,
        isNull,
      );
      if (style == a.ButtonStyleId.win95 || style == a.ButtonStyleId.neon) {
        final selection = find.byWidgetPredicate(
          (w) => style == a.ButtonStyleId.win95
              ? w is f.CustomPaint &&
                    w.foregroundPainter is Win95SelectionOutline
              : w is f.DecoratedBox &&
                    w.position == f.DecorationPosition.foreground &&
                    w.decoration is f.BoxDecoration &&
                    (w.decoration as f.BoxDecoration).border?.top.width == 1,
        );
        expect(find.descendant(of: first, matching: selection), findsOneWidget);
        expect(find.descendant(of: link, matching: selection), findsNothing);
      }
      if (style == a.ButtonStyleId.ascii) {
        expect(find.text('└▶'), findsOneWidget);
        expect(find.text('├─'), findsOneWidget);
        expect(find.text('└─'), findsOneWidget);
      }
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(target, Uri.parse('/projects'));
    }
  });
}
