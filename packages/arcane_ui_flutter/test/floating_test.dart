import 'dart:ui' show PointerDeviceKind;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'popover stays visible in compact bounds, Escape restores focus and outside taps dismiss',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const f.Size(320, 480);
      addTearDown(tester.view.reset);
      final changes = <bool>[];
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Screen(
            child: a.ArcanePopover(
              trigger: const a.Button(label: 'Details'),
              position: a.FloatingPosition.top,
              onOpenChange: changes.add,
              content: a.Button(label: 'Apply', onPressed: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      expect(find.text('Apply'), findsOneWidget);
      final rect = tester.getRect(find.text('Apply'));
      expect(
        rect.top,
        greaterThan(tester.getRect(find.text('Details')).bottom),
      );
      expect(rect.right, lessThan(320));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Apply'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Apply'), findsOneWidget);
      await tester.tapAt(const f.Offset(16, 430));
      await tester.pumpAndSettle();
      expect(find.text('Apply'), findsNothing);
      expect(changes, [true, false, true, false]);
    },
  );

  testWidgets('a delayed hover cancels on exit and after unmount', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Screen(
          child: a.ArcaneHoverCard.hovercard(
            trigger: const a.Text('Hover here'),
            content: const a.Text('Preview'),
            onOpenChange: changes.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const f.Offset(5, 450));
    addTearDown(mouse.removePointer);
    final target = tester.getCenter(find.text('Hover here'));
    await mouse.moveTo(target);
    await tester.pump(const Duration(milliseconds: 100));
    await mouse.moveTo(const f.Offset(5, 450));
    await tester.pump(const Duration(milliseconds: 400));
    expect(changes, isEmpty);
    await mouse.moveTo(target);
    await tester.pump(const Duration(milliseconds: 220));
    await tester.pumpAndSettle();
    expect(find.text('Preview'), findsOneWidget);
    await mouse.moveTo(const f.Offset(5, 450));
    await tester.pumpWidget(const f.SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
    expect(changes, [true]);
  });

  testWidgets(
    'a transparent panel keeps its button but releases text and padding',
    (tester) async {
      final events = <String>[];
      final services = a.PlatformServices();
      Future<void> render(bool pass) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.Screen(
              child: a.Collection(
                gap: 0,
                children: [
                  a.ArcaneHoverCard.controlled(
                    trigger: const a.Button(label: 'Show'),
                    triggerType: a.FloatingTrigger.manual,
                    position: a.FloatingPosition.bottom,
                    offset: 0,
                    isOpen: true,
                    passThrough: pass,
                    closeOnOutsideClick: false,
                    content: a.Collection(
                      gap: 0,
                      children: [
                        const a.Text('Description'),
                        a.Button(
                          label: 'Within',
                          onPressed: () => events.add('panel'),
                        ),
                      ],
                    ),
                  ),
                  a.SizedBox(
                    height: 160,
                    child: a.Button(
                      label: 'Behind',
                      onPressed: () => events.add('behind'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await render(true);
      final point = tester.getCenter(find.text('Description'));
      final behind = tester.getRect(
        find.widgetWithText(f.FilledButton, 'Behind'),
      );
      expect(
        behind.contains(point),
        isTrue,
        reason: 'Panel at $point should cover $behind',
      );
      await tester.tapAt(point);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Within'));
      await tester.pumpAndSettle();
      expect(events, ['behind', 'panel']);
      await render(false);
      await tester.tapAt(point);
      await tester.pumpAndSettle();
      expect(events, ['behind', 'panel']);
    },
  );

  testWidgets(
    'owned hover distinguishes pointer press, keyboard focus and dismissal',
    (tester) async {
      final events = <Object>[];
      final services = a.PlatformServices();
      Future<void> render(bool open) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.Screen(
              child: a.ArcaneHoverCard.controlled(
                trigger: a.Button(
                  label: 'Preview',
                  onPressed: () => events.add('action'),
                ),
                content: const a.Text('Details'),
                isOpen: open,
                onMouseEnter: () => events.add('enter'),
                onMouseLeave: () => events.add('leave'),
                onPress: () => events.add('press'),
                onFocus: () => events.add('focus'),
                onBlur: () => events.add('blur'),
                onOpenChange: events.add,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await render(false);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const f.Offset(3, 500));
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('Preview')));
      await tester.pumpAndSettle();
      expect(find.text('Details'), findsNothing);
      await mouse.moveTo(const f.Offset(3, 500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Preview'));
      await tester.pumpAndSettle();
      expect(events, ['enter', 'leave', 'press', 'action']);
      await render(true);
      final node = tester
          .widget<f.FilledButton>(find.byType(f.FilledButton))
          .focusNode!;
      node.requestFocus();
      await tester.pumpAndSettle();
      expect(events.last, 'focus');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(events.last, false);
      expect(find.text('Details'), findsOneWidget);
      node.unfocus();
      await tester.pumpAndSettle();
      expect(events.last, 'blur');
    },
  );
}
