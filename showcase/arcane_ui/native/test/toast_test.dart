import 'dart:ui' show PointerDeviceKind;

import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_test/arcane_ui_test.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'pass-through notifications route taps to controls and the page',
    (tester) async {
      final events = <String>[];
      final services = memoryServices();
      Future<void> render(bool pass, {bool exiting = false}) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: Stack(
              children: [
                SizedBox(
                  width: 800,
                  height: 600,
                  child: Button(
                    label: 'Behind',
                    onPressed: () => events.add('behind'),
                  ),
                ),
                ArcaneToastRegion(
                  passThrough: pass,
                  toasts: [
                    ArcaneToast.controlled(
                      message: 'Saved',
                      isExiting: exiting,
                      onDismiss: () => events.add('close'),
                      action: ToastAction(
                        label: 'Undo',
                        onPressed: () => events.add('undo'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await render(true);
      final point = tester.getCenter(find.text('Saved'));
      expect(
        tester
            .getRect(find.widgetWithText(f.FilledButton, 'Behind'))
            .contains(point),
        isTrue,
      );
      await tester.tapAt(point);
      await tester.tap(find.text('Undo'));
      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(events, ['behind', 'undo', 'close']);
      await render(false);
      await tester.tapAt(point);
      expect(events, hasLength(3));
      final undo = tester.getCenter(find.text('Undo'));
      await render(false, exiting: true);
      await tester.tapAt(undo);
      expect(events, ['behind', 'undo', 'close', 'behind']);
    },
  );

  testWidgets(
    'queue timers start when shown, preserve sibling time and reopen after empty',
    (tester) async {
      final manager = ToastManager();
      final first = manager.info('First', duration: 900);
      manager.info('Second', duration: 1600);
      manager.info('Third', duration: 1000);
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneSonner(manager: manager, maxVisible: 2),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('First'), findsNothing);
      expect(
        tester.getBottomLeft(find.text('Third')).dy,
        lessThan(tester.getTopLeft(find.text('Second')).dy),
      );
      await tester.pump(const Duration(milliseconds: 1050));
      await tester.pumpAndSettle();
      expect(find.text('First'), findsOneWidget);
      expect(find.text('Third'), findsNothing);
      await tester.pump(const Duration(milliseconds: 575));
      await tester.pumpAndSettle();
      expect(manager.toasts.single.id, first);
      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(manager.toasts, isEmpty);
      manager.info('Again', duration: 0);
      await tester.pumpAndSettle();
      expect(find.text('Again'), findsOneWidget);
      manager.dispose();
      await tester.pumpAndSettle();
      expect(find.text('Again'), findsNothing);
    },
  );

  testWidgets(
    'notification actions can replace their own message without closing the replacement',
    (tester) async {
      final manager = ToastManager();
      late String id;
      id = manager.info(
        'Archive',
        duration: 0,
        action: ToastAction(
          label: 'Undo',
          onPressed: () => manager.update(
            id,
            (value) => ToastData(id: id, message: 'Restored', duration: 0),
          ),
        ),
      );
      manager.warning('Other', position: ToastPosition.topLeft, duration: 0);
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneSonner(manager: manager),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Restored'), findsOneWidget);
      expect(find.text('Other'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Other')).dy,
        lessThan(tester.getTopLeft(find.text('Restored')).dy),
      );
      manager.dismissAll();
      await tester.pumpAndSettle();
      expect(find.text('Restored'), findsNothing);
    },
  );

  testWidgets(
    'a notification does not steal focus and Escape restores the previous control',
    (tester) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: Column(
            children: [
              Button(label: 'Save', onPressed: () {}),
              const ArcaneToast(message: 'Saved', duration: 0),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final source = f.Focus.of(tester.element(find.text('Save')));
      source.requestFocus();
      await tester.pumpAndSettle();
      expect(source.hasPrimaryFocus, isTrue);
      final dismiss = f.Focus.of(tester.element(find.text('Dismiss')));
      dismiss.requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Dismiss'), findsNothing);
      expect(source.hasPrimaryFocus, isTrue);
    },
  );

  testWidgets(
    'toast pauses while hovered or focused and expires once after leaving',
    (tester) async {
      var closed = 0;
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneToast(
            message: 'Saved',
            duration: 800,
            onClose: () => closed++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer();
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('Saved')));
      await tester.pump(const Duration(seconds: 2));
      expect(closed, 0);
      final button = f.Focus.of(tester.element(find.text('Dismiss')));
      button.requestFocus();
      await tester.pump();
      await mouse.moveTo(const f.Offset(1, 1));
      await tester.pump(const Duration(seconds: 2));
      expect(closed, 0);
      button.unfocus();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      expect(closed, 1);
      expect(find.text('Saved'), findsNothing);
    },
  );

  testWidgets(
    'toast accepts an action once, restarts by id and disposes pending timers',
    (tester) async {
      final log = <String>[];
      final services = memoryServices();
      Future<void> show(String id) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: ArcaneToast(
              message: 'Moved to archive',
              id: id,
              action: ToastAction(
                label: 'Undo',
                onPressed: () => log.add('undo $id'),
              ),
              onClose: () => log.add('closed $id'),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show('one');
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Moved to archive'), findsNothing);
      await show('two');
      f.Focus.of(tester.element(find.text('Dismiss'))).requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Undo'), findsNothing);
      await show('three');
      await tester.pumpWidget(const f.SizedBox());
      await tester.pump(const Duration(seconds: 5));
      expect(log, ['undo one', 'closed one', 'closed two']);
    },
  );

  testWidgets('all notification positions fit at 320 with 160 percent text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const f.Size(320, 480);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final position in ToastPosition.values) {
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneToast(
            title: 'Project updates',
            message: 'The review schedule was successfully updated.',
            description: 'You can change this in the project menu.',
            position: position,
            duration: 0,
            variant: ToastVariant.success,
            action: ToastAction(
              label: 'Change review schedule',
              onPressed: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text('Dismiss')).right,
        lessThanOrEqualTo(320),
      );
      expect(tester.takeException(), isNull);
    }
  });
}
