import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/sidebar.dart' show Win95SelectionOutline;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final style in a.ButtonStyleId.values) {
    testWidgets(
      '${style.name} calendar preserves date actions and navigation',
      (tester) async {
        final events = <DateTime>[];
        final theme = a.ArcaneTheme(
          style.name,
          columns: a.ArcaneTheme.grid,
          colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
          controls: a.ControlConfig(buttonStyle: style),
        );
        await tester.pumpWidget(
          ArcaneApp(
            services: a.PlatformServices(),
            child: a.Theme(
              data: theme,
              child: a.ArcaneCalendar(
                id: 'delivery',
                selected: DateTime(2026, 4, 24),
                disabledDates: (day) => day.day == 10,
                onSelect: events.add,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.bySemanticsIdentifier('delivery'), findsOneWidget);
        expect(find.text('April 2026'), findsOneWidget);
        final header = find.ancestor(
          of: find.text('SUN'),
          matching: find.byWidgetPredicate(
            (w) => w is Opacity && w.opacity == .7,
          ),
        );
        expect(header, findsOneWidget);
        if (style == a.ButtonStyleId.ascii) {
          final rules = find.text('┄' * 24);
          expect(rules, findsNWidgets(2));
          final center = tester.getCenter(find.text('[ Today ]'));
          for (final rule in [rules.first, rules.last]) {
            expect(tester.getCenter(rule).dy, closeTo(center.dy, .01));
          }
          final caption =
              tester.widget<Text>(find.text('[24]')).textSpan! as TextSpan;
          expect(caption.style!.color, Color(theme.colors.roles!.primary));
          final digits = caption.children![1] as TextSpan;
          expect(
            digits.style!.color,
            Color(theme.colors.roles!.secondaryForeground),
          );
        }
        final buttons = find.byType(TextButton);
        expect(buttons, findsNWidgets(45));
        final day = tester.widget<TextButton>(
          find.widgetWithText(TextButton, '15'),
        );
        final lineHeight = switch (style) {
          a.ButtonStyleId.win95 => 1.0,
          a.ButtonStyleId.neubrutalism => 1.7,
          a.ButtonStyleId.neucomic => 1.5,
          _ => 1.6,
        };
        expect(day.style!.textStyle!.resolve({})!.height, lineHeight);
        if (style == a.ButtonStyleId.win95) {
          final prev = tester.getRect(find.widgetWithText(TextButton, '‹'));
          final today = tester.getRect(
            find.widgetWithText(TextButton, 'Today'),
          );
          expect(today.top - prev.bottom, closeTo(4, .01));
          expect(today.width, closeTo(62.45, .01));
          expect(today.height, closeTo(20, .01));
          final first = tester.getRect(find.widgetWithText(TextButton, '12'));
          final last = tester.getRect(find.widgetWithText(TextButton, '18'));
          expect(last.right - first.left, closeTo(290.8125 - 14, .01));
          expect(first.height, closeTo(first.width, .01));
          final selected = find.widgetWithText(TextButton, '24');
          expect(
            find.descendant(
              of: selected,
              matching: find.byWidgetPredicate(
                (w) =>
                    w is CustomPaint &&
                    w.foregroundPainter is Win95SelectionOutline,
              ),
            ),
            findsOneWidget,
          );
        }
        for (final button in tester.widgetList<TextButton>(buttons)) {
          expect(button.style!.splashFactory, NoSplash.splashFactory);
          expect(
            button.style!.overlayColor!.resolve({WidgetState.pressed}),
            Colors.transparent,
          );
        }
        await tester.tap(find.text('10'));
        await tester.tap(find.text('15'));
        await tester.pumpAndSettle();
        expect(events, [DateTime(2026, 4, 15)]);
        await tester.tap(find.text('›'));
        await tester.pumpAndSettle();
        expect(find.text('May 2026'), findsOneWidget);
        await tester.tap(find.text('‹'));
        await tester.pumpAndSettle();
        expect(find.text('April 2026'), findsOneWidget);
        await tester.binding.setSurfaceSize(const Size(236, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpAndSettle();
        for (final button in buttons.evaluate()) {
          final box = button.renderObject! as RenderBox;
          final left = box.localToGlobal(Offset.zero).dx;
          expect(left, greaterThanOrEqualTo(-0.01));
          expect(left + box.size.width, lessThanOrEqualTo(236.01));
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
