import 'dart:ui' show SemanticsRole;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final rtl in [false, true]) {
    testWidgets(
      'checklists wrap and expose list items in every theme, rtl=$rtl',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const f.Size(320, 820);
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        const title = 'Review the project notes before sharing the summary';
        final services = a.PlatformServices();
        for (final theme in a.ArcaneTheme.presets) {
          await tester.pumpWidget(
            ArcaneApp(
              services: services,
              child: a.Theme(
                data: theme,
                child: a.ArcaneDirection(
                  value: rtl
                      ? a.ArcaneDirectionValue.rtl
                      : a.ArcaneDirectionValue.ltr,
                  children: const [
                    a.ArcaneCheckList(
                      items: [title, 'Done'],
                      icon: a.CheckStyle.star,
                      listGap: 15,
                      itemGap: 11,
                      fontSize: 16,
                      textColor: a.Color(0xff224466),
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final tree = tester.semantics
              .simulatedAccessibilityTraversal()
              .toList();
          // Traversal skips containers with no spoken label. Inspect the
          // semantics nodes for structure and traversal for spoken content.
          final list = find.semantics.byPredicate(
            (n) => n.getSemanticsData().role == SemanticsRole.list,
          );
          final rows = find.semantics.byPredicate(
            (n) => n.getSemanticsData().role == SemanticsRole.listItem,
          );
          expect(list.evaluate(), hasLength(1));
          expect(rows.evaluate(), hasLength(2));
          final labels = tree.map((n) => n.label).join(' ');
          expect(labels, contains(title));
          expect(labels, isNot(contains(a.ArcaneIcon.star().character)));
          final first = tester.getRect(find.text(title));
          final second = tester.getRect(find.text('Done'));
          expect(first.height, greaterThan(second.height));
          expect(second.top - first.bottom, closeTo(15, .1));
          final marker = tester.getRect(
            find.text(a.ArcaneIcon.star().character).first,
          );
          expect(
            rtl
                ? marker.center.dx > first.center.dx
                : marker.center.dx < first.center.dx,
            isTrue,
          );
          final text = tester.widget<f.Text>(find.text(title));
          expect(text.style!.color, const f.Color(0xff224466));
          expect(text.style!.fontSize, 16);
          expect(tester.takeException(), isNull, reason: theme.name);
        }
      },
    );
  }

  testWidgets(
    'features announce availability and respect strike and circle options',
    (tester) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: const a.Collection(
            children: [
              a.ArcaneFeatureRow(feature: 'Files'),
              a.ArcaneFeatureRow(
                feature: 'Archive',
                included: false,
                iconSize: 24,
                excludedColor: a.Color(0xff771122),
              ),
              a.ArcaneFeatureRow(
                feature: 'Reports',
                included: false,
                circularIcon: false,
                strikethrough: false,
              ),
              a.ArcaneCheckList(items: []),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final nodes = tester.semantics.simulatedAccessibilityTraversal().toList();
      final labels = nodes.map((n) => n.label).join(' ');
      expect(labels, contains('Included'));
      expect('Excluded'.allMatches(labels), hasLength(2));
      expect(labels, isNot(contains(a.ArcaneIcon.x().character)));
      expect(
        nodes.any((n) => n.getSemanticsData().role == SemanticsRole.list),
        isFalse,
      );
      final glyphs = find.text(a.ArcaneIcon.x().character);
      expect(
        tester.widget<f.Text>(glyphs.first).style!.color,
        const f.Color(0xff771122),
      );
      expect(
        tester.widget<f.Text>(find.text('Archive')).style!.decoration,
        f.TextDecoration.lineThrough,
      );
      expect(
        tester.widget<f.Text>(find.text('Reports')).style!.decoration,
        isNot(f.TextDecoration.lineThrough),
      );
      final circle = find.byWidgetPredicate(
        (w) =>
            w is f.DecoratedBox &&
            w.decoration is f.BoxDecoration &&
            (w.decoration as f.BoxDecoration).shape == f.BoxShape.circle,
      );
      expect(find.ancestor(of: glyphs.first, matching: circle), findsOneWidget);
      expect(find.ancestor(of: glyphs.last, matching: circle), findsNothing);
    },
  );

  testWidgets(
    'feature tooltip is keyboard accessible and dismissible at 320px',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const f.Size(320, 640);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: const a.ArcaneFeatureRow(
            included: false,
            feature: 'Private reports',
            tooltip: 'Available on Pro',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Available on Pro'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Available on Pro'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Available on Pro'), findsNothing);
    },
  );
}
