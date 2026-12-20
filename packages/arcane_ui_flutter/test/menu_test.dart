import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('focused Win95 radio mark uses the selected label ink', (
    tester,
  ) async {
    final theme = a.ArcaneTheme(
      'win95',
      columns: a.ArcaneTheme.grid,
      controls: const a.ControlConfig(buttonStyle: a.ButtonStyleId.win95),
      colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff000080)),
    );
    await tester.pumpWidget(
      ArcaneApp(
        child: a.Theme(
          data: theme,
          child: a.Center(
            child: a.ArcaneDropdownMenu(
              trigger: const a.Text('Choose theme'),
              triggerLabel: 'Reader theme',
              menuLabel: 'Stylesheets',
              items: [
                for (final name in ['Ascii', 'Windows 95'])
                  a.MenuItemRadio(
                    label: name,
                    group: 'Stylesheets',
                    value: name,
                    selected: name == 'Windows 95',
                    onChanged: (_) {},
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    f.Color? ink(Finder child) => tester
        .widget<f.RichText>(
          find.descendant(of: child, matching: find.byType(f.RichText)),
        )
        .text
        .style
        ?.color;
    final label = find.text('Windows 95');
    expect(f.Focus.of(tester.element(label)).hasFocus, isTrue);
    expect(ink(label), f.Color(theme.colors.roles!.primaryForeground));
    expect(ink(find.byIcon(f.Icons.circle)), ink(label));
  });

  testWidgets('navigation dropdown uses the sheet chevron and opens on tap', (
    tester,
  ) async {
    for (final style in [a.ButtonStyleId.ascii, a.ButtonStyleId.shadcn]) {
      final theme = a.ArcaneTheme(
        style.name,
        columns: a.ArcaneTheme.grid,
        controls: a.ControlConfig(buttonStyle: style),
        colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
      );
      await tester.pumpWidget(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: const a.Center(
              child: a.ArcaneNavDropdown(
                label: 'Products',
                width: 200,
                content: a.Text('Catalog'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final chevron = style == a.ButtonStyleId.ascii
          ? '⌄'
          : a.ArcaneIcon.chevronDown().character;
      expect(find.text(chevron), findsOneWidget);
      await tester.tap(find.text('Products'));
      await tester.pumpAndSettle();
      expect(find.text('Catalog'), findsOneWidget);
      await tester.tapAt(const f.Offset(2, 2));
      await tester.pumpAndSettle();
      expect(find.text('Catalog'), findsNothing);
    }
  });

  testWidgets(
    'menubar follows parent changes and reports only user transitions',
    (tester) async {
      final events = <String>[];
      int? selected = 1;
      var version = 0;
      var enabled = true;
      late void Function(int?) select;
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Screen(
            child: a.ArcaneFormProvider(
              builder: (form) {
                select = (index) {
                  selected = index;
                  form.setValue('version', ++version);
                };
                final stamp = version;
                return a.Collection(
                  children: [
                    a.ArcaneMenubar(
                      openMenuIndex: selected,
                      onMenuChange: (index) {
                        events.add('menu $index');
                        select(index);
                      },
                      menus: [
                        a.ArcaneMenubarMenu(
                          label: 'File',
                          items: [
                            a.MenuItemAction(
                              label: 'Create',
                              onSelect: () => events.add('create $stamp'),
                            ),
                          ],
                        ),
                        a.ArcaneMenubarMenu(
                          label: 'Edit',
                          items: [
                            a.MenuItemAction(
                              label: 'Paste',
                              disabled: !enabled,
                              onSelect: () => events.add('paste $stamp'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    a.Button(label: 'Outside', onPressed: () {}),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> publish(int? index) async {
        select(index);
        await tester.pumpAndSettle();
        expect(
          find.byType(f.MenuItemButton).evaluate().length,
          lessThanOrEqualTo(1),
        );
      }

      Future<void> press(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      expect(find.text('Paste'), findsOneWidget);
      await publish(0);
      expect(find.text('Create'), findsOneWidget);
      await publish(1);
      expect(find.text('Paste'), findsOneWidget);
      // Reverse both transitions before the outgoing popup has unmounted.
      select(0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      select(1);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Paste'), findsOneWidget);
      expect(find.text('Create'), findsNothing);
      enabled = false;
      await publish(1);
      expect(find.text('Paste'), findsNothing);
      enabled = true;
      await publish(1);
      expect(find.text('Paste'), findsOneWidget);
      await publish(null);
      expect(find.byType(f.MenuItemButton), findsNothing);
      expect(events, isEmpty);
      await press('File');
      expect(events, ['menu 0']);
      await publish(0);
      final current = version;
      await press('Create');
      expect(find.byType(f.MenuItemButton), findsNothing);
      expect(events, containsAll(['menu 0', 'menu null', 'create $current']));
      expect(events, hasLength(3));
      await press('Edit');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(f.MenuItemButton), findsNothing);
      await press('File');
      await tester.tapAt(const f.Offset(770, 540));
      await tester.pumpAndSettle();
      expect(find.byType(f.MenuItemButton), findsNothing);
      expect(events.skip(3), ['menu 1', 'menu null', 'menu 0', 'menu null']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'menu links respect local handlers, external openers and unavailable routes',
    (tester) async {
      final visits = <String>[];
      final services = a.PlatformServices()
        ..register(a.Operation.open, (uri) {
          visits.add('external $uri');
          return const a.Result<void>.success(null);
        });
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.ArcaneDropdownMenu(
            trigger: const a.Button(label: 'Options'),
            items: [
              const a.MenuItemAction(
                label: 'No handler',
                href: '/unregistered',
              ),
              a.MenuItemAction(
                label: 'Dashboard',
                href: '#/dashboard',
                onNavigate: (uri) => visits.add('local $uri'),
              ),
              const a.MenuItemAction(
                label: 'Docs',
                href: 'https://example.org/guide',
              ),
              a.MenuItemAction(
                label: 'Custom',
                href: '/ignore',
                onSelect: () => visits.add('custom'),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> press(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await press('Options');
      final missing = find.ancestor(
        of: find.text('No handler'),
        matching: find.byType(f.MenuItemButton),
      );
      expect(tester.widget<f.MenuItemButton>(missing).onPressed, isNull);
      expect(
        tester.getSemantics(find.text('Dashboard')),
        isSemantics(isLink: true, hasTapAction: true),
      );
      await press('Dashboard');
      expect(find.text('Docs'), findsNothing);
      await press('Options');
      await press('Docs');
      await press('Options');
      await press('Custom');
      expect(visits, [
        'local #/dashboard',
        'external https://example.org/guide',
        'custom',
      ]);
    },
  );

  testWidgets('a menu with only inaccessible nested links is disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: const a.ArcaneDropdownMenu(
          trigger: a.Button(label: 'Options'),
          items: [
            a.MenuItemSubmenu(
              label: 'Links',
              children: [
                a.MenuItemAction(
                  label: 'No opener',
                  href: 'https://example.org/guide',
                ),
                a.MenuItemAction(label: 'No route', href: '/guide'),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<f.FilledButton>(find.byType(f.FilledButton)).onPressed,
      isNull,
    );
  });
}
