import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/sidebar.dart' show Win95SelectionOutline;
import 'package:flutter/material.dart' as f;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('sidebar uses the sheet density and keeps link actions', (
    tester,
  ) async {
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
