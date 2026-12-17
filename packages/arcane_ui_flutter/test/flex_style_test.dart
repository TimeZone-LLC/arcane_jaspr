import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/rendering.dart' show RenderBox;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'reversing a row retains text direction, spacing and alphabetic baselines',
    (tester) async {
      final services = a.PlatformServices();
      final left = find.text('Small');
      final right = find.text('Large');
      double baseline(Finder label) {
        final box = tester.renderObject<RenderBox>(label);
        return tester.getTopLeft(label).dy +
            box.getDryBaseline(box.constraints, f.TextBaseline.alphabetic)!;
      }

      for (final rtl in [false, true]) {
        for (final reverse in [false, true]) {
          await tester.pumpWidget(
            ArcaneApp(
              services: services,
              child: a.ArcaneDirection(
                value: rtl
                    ? a.ArcaneDirectionValue.rtl
                    : a.ArcaneDirectionValue.ltr,
                children: [
                  a.Row(
                    style: a.ArcaneStyleData(
                      flexDirection: reverse
                          ? a.FlexDirection.rowReverse
                          : a.FlexDirection.row,
                      mainAxisAlignment: a.MainAxisAlignment.end,
                      justifyContent: a.JustifyContent.flexStart,
                      alignItems: a.AlignItems.baseline,
                      gap: a.Gap.xl,
                      columnGap: a.Gap.sm,
                    ),
                    children: const [
                      a.Text('Small', style: a.TextStyle(fontSize: 12)),
                      a.Text('Large', style: a.TextStyle(fontSize: 30)),
                    ],
                  ),
                ],
              ),
            ),
          );
          await tester.pumpAndSettle();
          final first = tester.getRect(left);
          final second = tester.getRect(right);
          expect(first.height, lessThan(second.height));
          expect(baseline(left), closeTo(baseline(right), 0.01));
          expect(
            rtl != reverse
                ? first.left - second.right
                : second.left - first.right,
            closeTo(8, 0.01),
          );
          expect(
            f.Directionality.of(tester.element(left)),
            rtl ? f.TextDirection.rtl : f.TextDirection.ltr,
          );
        }
      }
    },
  );
  testWidgets(
    'a reversed column uses the row gap and baseline falls back to start',
    (tester) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: const a.Center(
            child: a.SizedBox(
              width: 210,
              height: 120,
              child: a.Flex(
                direction: a.Axis.horizontal,
                crossAxisAlignment: a.CrossAxisAlignment.baseline,
                style: a.ArcaneStyleData(
                  flexDirection: a.FlexDirection.columnReverse,
                  rowGap: a.Gap.md,
                  columnGap: a.Gap.none,
                ),
                children: [a.Text('First'), a.Text('Second label')],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final first = tester.getRect(find.text('First'));
      final second = tester.getRect(find.text('Second label'));
      expect(first.top - second.bottom, closeTo(16, 0.01));
      expect(first.left, second.left);
      expect(tester.takeException(), isNull);
    },
  );
}
