import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter_test/flutter_test.dart';

Future<void> mount(WidgetTester tester, a.Widget child) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = const f.Size(750, 1280);
  tester.view.viewPadding = const FakeViewPadding(top: 48, bottom: 32);
  tester.view.padding = const FakeViewPadding(top: 48, bottom: 32);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ArcaneApp(services: a.PlatformServices(), child: child),
  );
  await tester.pumpAndSettle();
}

Future<void> keyboard(WidgetTester tester, double height) async {
  tester.view.viewInsets = FakeViewPadding(bottom: height * 2);
  tester.view.padding = FakeViewPadding(top: 48, bottom: height == 0 ? 32 : 0);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'layout reports keyboard height after Scaffold resizes the body',
    (tester) async {
      late a.BoxConstraints bounds;
      await mount(
        tester,
        a.LayoutBuilder(
          builder: (_, value) {
            bounds = value;
            return const a.Text('Content');
          },
        ),
      );
      expect(bounds.keyboardInset, 0);
      expect(bounds.maxHeight, 640);
      await keyboard(tester, 280);
      expect(bounds.keyboardInset, 280);
      expect(bounds.maxHeight, 360);
      await keyboard(tester, 0);
      expect(bounds.keyboardInset, 0);
      expect(bounds.maxHeight, 640);
    },
  );

  testWidgets('drawer math responds to safe space, keyboard and text scale', (
    tester,
  ) async {
    await mount(
      tester,
      const a.ArcaneDrawer.right(
        id: 'reports',
        isOpen: true,
        width: 'clamp(240px, 100% - 2rem, 360px)',
        height: 'min(100vh, calc(100% - 1rem))',
        child: a.Text('Reports'),
      ),
    );
    f.Rect panel() => tester.getRect(find.bySemanticsIdentifier('reports'));
    expect(panel().size, const f.Size(343, 584));
    await keyboard(tester, 280);
    expect(panel().size, const f.Size(343, 320));
    expect(panel().bottom, 352);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(panel().size, const f.Size(311, 304));
    await keyboard(tester, 0);
    expect(panel().size, const f.Size(311, 568));
  });

  for (final edge in ['bottom', 'right', 'center']) {
    testWidgets(
      'a $edge panel keeps its editor visible through keyboard changes',
      (tester) async {
        const editor = a.TextInput(label: 'Notes');
        const id = 'editor';
        final panel = switch (edge) {
          'bottom' => const a.ArcaneSheet.bottom(
            id: id,
            isOpen: true,
            size: a.SheetSize.md,
            child: editor,
          ),
          'right' => const a.ArcaneDrawer.right(
            id: id,
            isOpen: true,
            height: '100vh',
            child: editor,
          ),
          _ => const a.ArcaneDialog(id: id, isOpen: true, child: editor),
        };
        await mount(tester, a.SafeArea(child: panel));
        final field = find.byType(f.EditableText);
        await tester.enterText(field, 'Keep writing');
        await tester.pumpAndSettle();
        final before = tester.getRect(find.bySemanticsIdentifier(id));
        for (final height in [280.0, 320.0, 0.0]) {
          await keyboard(tester, height);
          final rect = tester.getRect(find.bySemanticsIdentifier(id));
          final bottom = height == 0 ? 624.0 : 640 - height;
          expect(rect.top, greaterThanOrEqualTo(24));
          expect(rect.bottom, lessThanOrEqualTo(bottom));
          if (edge == 'right') {
            expect(rect.top, 24);
            expect(rect.bottom, bottom);
          } else if (edge == 'bottom') {
            expect(rect.bottom, bottom);
            expect(rect.height, (bottom - 24) / 2);
          } else {
            expect(rect.center.dy, (24 + bottom) / 2);
          }
          expect(tester.getRect(field).bottom, lessThanOrEqualTo(bottom));
          expect(
            tester.widget<f.EditableText>(field).focusNode.hasFocus,
            isTrue,
          );
          expect(
            tester.widget<f.EditableText>(field).controller.text,
            'Keep writing',
          );
          if (height == 0) expect(rect, before);
        }
      },
    );
  }

  for (final stacked in [false, true]) {
    testWidgets(
      'bottom notifications move with the keyboard, stacked=$stacked',
      (tester) async {
        final manager = a.ToastManager();
        addTearDown(manager.dispose);
        manager.info('Saved', duration: 0);
        await mount(
          tester,
          a.SafeArea(
            child: stacked
                ? a.ArcaneSonner(manager: manager)
                : const a.ArcaneToast(message: 'Saved', duration: 0),
          ),
        );
        final saved = find.text('Saved');
        final before = tester.getCenter(saved);
        await keyboard(tester, 280);
        expect(tester.getCenter(saved), before.translate(0, -264));
        expect(tester.getBottomLeft(find.text('Dismiss')).dy, lessThan(360));
        await keyboard(tester, 0);
        expect(tester.getCenter(saved), before);
      },
    );
  }

  testWidgets('a popover flips above a trigger near the keyboard', (
    tester,
  ) async {
    await mount(
      tester,
      a.SafeArea(
        child: a.Column(
          children: [
            const a.SizedBox(height: 212),
            a.ArcanePopover(
              trigger: const a.Button(label: 'Options'),
              position: a.FloatingPosition.bottom,
              content: a.Button(label: 'Apply', onPressed: () {}),
            ),
          ],
        ),
      ),
    );
    final trigger = find.text('Options');
    final popup = find.text('Apply');
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(popup).dy,
      greaterThan(tester.getCenter(trigger).dy),
    );
    await keyboard(tester, 320);
    expect(
      tester.getBottomLeft(popup).dy,
      lessThan(tester.getTopLeft(trigger).dy),
    );
    await keyboard(tester, 0);
    expect(
      tester.getCenter(popup).dy,
      greaterThan(tester.getCenter(trigger).dy),
    );
  });
}
