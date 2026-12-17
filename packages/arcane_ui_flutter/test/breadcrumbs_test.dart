import 'dart:ui' show SemanticsRole;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'breadcrumb keyboard, external links and current page semantics',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const f.Size(320, 840);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final visits = <String>[];
      final services = a.PlatformServices()
        ..register(a.Operation.open, (uri) {
          visits.add('external $uri');
          return const a.Result<void>.success(null);
        });
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.ArcaneBreadcrumbs(
            size: a.BreadcrumbSize.lg,
            showHomeIcon: true,
            onNavigate: (uri) => visits.add('local $uri'),
            items: const [
              a.BreadcrumbItem(label: 'Home', href: '/work'),
              a.BreadcrumbItem(
                label: 'Product documentation',
                href: 'https://example.org/guide',
              ),
              a.BreadcrumbItem(label: 'Current project', href: '/current'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Breadcrumb'))
            .getSemanticsData()
            .role,
        SemanticsRole.navigation,
      );
      expect(
        tester.getSemantics(find.text('Home')),
        isSemantics(isLink: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(find.text('Current project')),
        isSemantics(isSelected: true, hasTapAction: false),
      );
      expect(find.text(a.ArcaneIcon.house().character), findsOneWidget);
      expect(tester.widget<f.Text>(find.text('Home')).style!.fontSize, 16);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Product documentation'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Current project'));
      expect(visits, ['local /work', 'external https://example.org/guide']);
    },
  );

  testWidgets(
    'only the callback parent accepts activation and an empty trail disappears',
    (tester) async {
      final events = <int>[];
      final services = a.PlatformServices();
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.ArcaneBreadcrumbs(
            onItemClick: (item, index) => events.add(index),
            items: const [
              a.BreadcrumbItem(label: 'Up'),
              a.BreadcrumbItem(label: 'Here'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.text('Up')),
        isSemantics(isButton: true),
      );
      await tester.tap(find.text('Up'));
      await tester.tap(find.text('Here'));
      expect(events, [0]);
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: const a.ArcaneBreadcrumbs(items: []),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Breadcrumb'), findsNothing);
    },
  );
}
