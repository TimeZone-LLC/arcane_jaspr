import 'package:arcane_docs/demos.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart'
    show NoSplash, OutlinedButton, Size, TextButton;
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final style in {for (final s in originalStyles) s.id: s}.values) {
    for (final dark in [false, true]) {
      testWidgets('${style.id} compact tab and menu interaction, dark=$dark', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 780);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          ArcaneApp(
            child: a.ArcaneThemeProvider(
              theme: style.themeFor(dark),
              brightness: dark ? a.Brightness.dark : a.Brightness.light,
              reduceMotion: true,
              child: a.ArcaneScrollArea(
                height: 780,
                padding: const a.EdgeInsets.all(16),
                child: a.Collection(
                  children: [
                    for (final id in [
                      'tabs',
                      'menubar',
                      'navigation-menu',
                      'chart',
                      'separator',
                    ])
                      componentDemo(id)!,
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final tabs = find.byType(OutlinedButton);
        expect(tabs, findsNWidgets(2));
        expect(find.text('Account tab content'), findsOneWidget);
        for (final button in tester.widgetList<OutlinedButton>(tabs)) {
          expect(button.style!.splashFactory, NoSplash.splashFactory);
        }
        await tester.tap(tabs.last);
        await tester.pumpAndSettle();
        expect(find.text('Billing tab content'), findsOneWidget);
        expect(find.text('Account tab content'), findsNothing);
        final menus = find.byType(TextButton);
        expect(menus, findsNWidgets(3));
        for (final button in tester.widgetList<TextButton>(menus)) {
          expect(button.style!.splashFactory, NoSplash.splashFactory);
        }
        await tester.tap(menus.first);
        await tester.pumpAndSettle();
        expect(find.text('New'), findsOneWidget);
        await tester.tap(find.text('New'));
        await tester.pumpAndSettle();
        expect(find.text('New'), findsNothing);
        expect(find.text('Revenue'), findsOneWidget);
        expect(find.text('24'), findsOneWidget);
        expect(find.text('OR'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
