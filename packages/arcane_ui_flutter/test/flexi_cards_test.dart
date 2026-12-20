import 'dart:ui' show PointerDeviceKind;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

a.FlexiCardItem item(
  String name, {
  void Function()? onTap,
  a.Widget? footer,
  String? href,
  void Function(Uri)? onNavigate,
}) => a.FlexiCardItem(
  key: a.ValueKey(name),
  icon: a.ArcaneIcon.save(),
  shortText: name,
  longText: 'Details for $name',
  footer: footer,
  onTap: onTap,
  href: href,
  onNavigate: onNavigate,
);
Finder tile(String name) => find
    .ancestor(of: find.text(name), matching: find.byType(f.AnimatedContainer))
    .first;

void main() {
  testWidgets('only the outer tile paints hover while focus stays visible', (
    tester,
  ) async {
    for (final theme in a.ArcaneTheme.presets) {
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Theme(
            data: theme,
            child: a.ArcaneFlexiCards(
              heightPreLock: 240,
              items: [item('Details')],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final action = find.ancestor(
        of: find.text('Details'),
        matching: find.byType(f.InkWell),
      );
      f.CustomPaint face() => tester.widget<f.CustomPaint>(
        find.descendant(of: action, matching: find.byType(f.CustomPaint)).first,
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: tester.getCenter(action));
      await tester.pumpAndSettle();
      final tileBox = tester.widget<f.AnimatedContainer>(tile('Details'));
      final decoration = tileBox.decoration! as f.BoxDecoration;
      expect(decoration.border!.top.color, f.Color(theme.colors.focusRing));
      expect(face().foregroundPainter, isNull, reason: theme.name);
      expect(face().painter, isNull, reason: theme.name);
      await mouse.down(tester.getCenter(action));
      await tester.pumpAndSettle();
      expect(face().foregroundPainter, isNull, reason: theme.name);
      await mouse.cancel();
      await mouse.removePointer();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(face().foregroundPainter, isNotNull, reason: theme.name);
      await tester.pumpWidget(const f.SizedBox.shrink());
    }
  });

  testWidgets('one-sided height lock can animate to and from natural height', (
    tester,
  ) async {
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.SingleChildScrollView(
          child: a.ArcaneFlexiCards(
            items: [item('First'), item('Last')],
            heightPostLock: 220,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final initial = tester.getSize(tile('First')).height;
    await tester.tap(find.text('First'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final middle = tester.getSize(tile('First')).height;
    expect(middle, greaterThan(initial));
    expect(middle, lessThan(220));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(tester.getSize(tile('First')).height, 220);
    await tester.tap(find.text('First'));
    await tester.pumpAndSettle();
    expect(tester.getSize(tile('First')).height, initial);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pointer, touch, keyboard and Escape update one active card', (
    tester,
  ) async {
    var calls = 0;
    final cards = [item('Notes'), item('Save', onTap: () => calls++)];
    final services = a.PlatformServices();
    Future<void> show(List<a.FlexiCardItem> data) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.ArcaneFlexiCards(
            items: data,
            gap: 20,
            transitionDuration: 240,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(cards);
    double width(String name) => tester.getSize(tile(name)).width;
    expect(width('Notes'), 390);
    final pointer = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await pointer.addPointer(location: const f.Offset(5, 5));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));
    expect(width('Notes'), greaterThan(390));
    final middle = width('Notes');
    await tester.pumpAndSettle();
    expect(width('Notes'), greaterThan(middle));
    await pointer.removePointer();
    await tester.pumpAndSettle();
    expect(width('Notes'), 390);
    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();
    expect(width('Notes'), greaterThan(width('Save')));
    await show(cards.reversed.toList());
    expect(width('Notes'), greaterThan(width('Save')));
    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();
    expect(width('Notes'), 390);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(width('Save'), greaterThan(width('Notes')));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(calls, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(width('Save'), 390);
    await show([]);
    expect(find.text('Save'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('link, footer and simple card actions remain independent', (
    tester,
  ) async {
    var calls = 0;
    final routes = <Uri>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.ArcaneFlexiCardsSimple(
          items: [
            item(
              'Home',
              href: '/home',
              onNavigate: routes.add,
              onTap: () => calls++,
              footer: a.Button(label: 'Help', onPressed: () => calls++),
            ),
            item('Other'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Help'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(routes, isEmpty);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(routes.map((r) => r.path), ['/home']);
    expect(calls, 1);
    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(tile('Home')).width,
      tester.getSize(tile('Other')).width,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('locks wrap at 320px with enlarged RTL text and reduced motion', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const f.Size(320, 880);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final services = a.PlatformServices();
    for (final theme in a.ArcaneTheme.presets) {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.Theme(
            data: theme.preferences(reduceMotion: true),
            child: a.ArcaneDirection(
              value: a.ArcaneDirectionValue.rtl,
              children: [
                a.ArcaneFlexiCards(
                  items: [item('First'), item('Last')],
                  widthPreLock: 280,
                  widthPostLock: 420,
                  heightPreLock: 175,
                  heightPostLock: 240,
                  scaleHeight: true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(tile('First')), const f.Size(280, 175));
      expect(tester.getTopLeft(tile('First')).dx, 40);
      expect(
        tester.getTopLeft(tile('Last')).dy,
        greaterThan(tester.getBottomLeft(tile('First')).dy),
      );
      await tester.tap(find.text('First'));
      await tester.pumpAndSettle();
      final view = tester.widget<f.AnimatedContainer>(tile('First'));
      expect(view.duration, Duration.zero);
      expect(view.transform!.isIdentity(), isTrue);
      expect(tester.getSize(tile('First')), const f.Size(320, 240));
      expect(tester.takeException(), isNull, reason: theme.name);
      await tester.tap(find.text('First'));
      await tester.pumpAndSettle();
    }
  });
}
