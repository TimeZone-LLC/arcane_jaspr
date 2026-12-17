import 'dart:ui' show SemanticsRole;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _PanelExample extends a.StatefulWidget {
  final bool conditional;
  final a.PanelPlacement kind;
  final bool trap, restore, escape;
  const _PanelExample(
    this.kind,
    this.conditional, {
    this.trap = true,
    this.restore = true,
    this.escape = true,
  });
  @override
  a.State<_PanelExample> createState() => _OpenState();
}

class _OpenState extends a.State<_PanelExample> {
  bool open = false;
  void close() => setState(() => open = false);
  @override
  a.Widget build(a.BuildContext context) {
    final child = a.Button(label: 'Option', onPressed: () {});
    return a.Screen(
      child: a.Collection(
        children: [
          a.Button(label: 'First', onPressed: () {}),
          a.Button(
            label: 'Trigger',
            onPressed: () => setState(() => open = true),
          ),
          a.Button(label: 'After', onPressed: () {}),
          if (!widget.conditional || open)
            switch (widget.kind) {
              a.PanelPlacement.center => a.ArcaneDialog(
                alert: true,
                isOpen: open,
                id: 'test-panel',
                focusTrap: widget.trap,
                restoreFocus: widget.restore,
                escapeCloses: widget.escape,
                title: 'Choice',
                child: child,
                onClose: close,
              ),
              a.PanelPlacement.bottom => a.ArcaneSheet(
                isOpen: open,
                id: 'test-panel',
                focusTrap: widget.trap,
                restoreFocus: widget.restore,
                escapeCloses: widget.escape,
                title: 'Choice',
                child: child,
                onClose: close,
              ),
              _ => a.ArcaneDrawer(
                isOpen: open,
                id: 'test-panel',
                focusTrap: widget.trap,
                restoreFocus: widget.restore,
                escapeCloses: widget.escape,
                child: child,
                onClose: close,
              ),
            },
        ],
      ),
    );
  }
}

void main() {
  for (final control in ['combobox', 'select dialog']) {
    testWidgets(
      'delayed choices in $control keep the latest search and select its match',
      (tester) async {
        final events = <Object?>[];
        final combo = control == 'combobox';
        late void Function(String) publish;
        await tester.pumpWidget(
          ArcaneApp(
            services: a.PlatformServices(),
            child: a.Screen(
              child: a.ArcaneFormProvider(
                builder: (form) {
                  publish = (query) => form.setValue('query', query);
                  final term = form.values['query'] as String? ?? '';
                  if (combo) {
                    return a.ArcaneCombobox<int>(
                      placeholder: 'Pick color',
                      options: [
                        term.isEmpty
                            ? const a.ComboboxOption(value: 1, label: 'Red')
                            : a.ComboboxOption(value: 2, label: term),
                      ],
                      externalFilter: true,
                      resultsQuery: term,
                      onSearch: events.add,
                      onChanged: events.add,
                    );
                  }
                  return a.ArcaneSelectDialog<int>(
                    isOpen: true,
                    searchable: true,
                    searchQuery: term,
                    options: const [a.ComboboxOption(value: 1, label: 'Red')],
                    filteredOptions: [a.ComboboxOption(value: 2, label: term)],
                    onSearchChange: events.add,
                    onSelect: events.add,
                    onToggle: () {},
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (combo) {
          await tester.tap(find.text('Pick color'));
          await tester.pumpAndSettle();
        }
        final field = find.byType(f.TextField);
        final editor = tester.widget<f.EditableText>(
          find.byType(f.EditableText),
        );
        await tester.enterText(field, 'B');
        await tester.pumpAndSettle();
        await tester.enterText(field, 'Blue');
        await tester.pumpAndSettle();
        expect(find.text('Red'), findsNothing);
        publish('B');
        await tester.pumpAndSettle();
        expect(editor.controller.text, 'Blue');
        expect(editor.focusNode.hasFocus, isTrue);
        expect(find.text('Loading...'), findsOneWidget);
        publish('Blue');
        await tester.pumpAndSettle();
        final choice = find.ancestor(
          of: find.text('Blue'),
          matching: find.bySubtype<f.ButtonStyleButton>(),
        );
        await tester.tap(choice);
        await tester.pumpAndSettle();
        expect(events, ['B', 'Blue', 2, if (combo) '']);
      },
    );
  }

  testWidgets(
    'parent-owned commands reject stale Enter and restore focus on Escape',
    (tester) async {
      final events = <String>[];
      var term = 'summary';
      late void Function(String) publish;
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Screen(
            child: a.ArcaneFormProvider(
              builder: (form) {
                publish = (q) {
                  term = q;
                  form.setValue('query', q);
                };
                final version = term;
                void close() {
                  events.add('close');
                  form.setValue('open', false);
                }

                return a.Collection(
                  children: [
                    a.Button(
                      label: 'Find',
                      onPressed: () => form.setValue('open', true),
                    ),
                    a.ArcaneCommand.controlled(
                      isOpen: form.values['open'] == true,
                      externalFilter: true,
                      searchQuery: term,
                      onSearch: events.add,
                      onClose: close,
                      onSelectItem: (item) {
                        events.add('choose');
                        item.onSelect!();
                        close();
                      },
                      groups: [
                        a.CommandGroup(
                          heading: 'Suggestions',
                          items: [
                            a.CommandItem(
                              label: 'Details',
                              disabled: true,
                              onSelect: () => events.add('disabled'),
                            ),
                            a.CommandItem(
                              label: 'Details',
                              onSelect: () => events.add(version),
                            ),
                          ],
                        ),
                      ],
                      filteredItems: const [a.CommandItem(label: 'Details')],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final trigger = f.FocusManager.instance.primaryFocus;
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      final editor = tester.widget<f.EditableText>(find.byType(f.EditableText));
      expect(editor.controller.text, 'summary');
      expect(editor.focusNode.hasFocus, isTrue);
      tester.testTextInput.enterText('ne');
      await tester.pumpAndSettle();
      tester.testTextInput.enterText('new');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Details'), findsNothing);
      publish('ne');
      await tester.pumpAndSettle();
      expect(editor.controller.text, 'new');
      expect(find.text('Details'), findsNothing);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      expect(events, ['ne', 'new']);
      publish('new');
      await tester.pumpAndSettle();
      expect(find.text('Details'), findsNWidgets(2));
      expect(
        tester.widget<f.EditableText>(find.byType(f.EditableText)).controller,
        same(editor.controller),
      );
      publish('published');
      await tester.pumpAndSettle();
      expect(editor.controller.text, 'published');
      await tester.tap(find.byType(f.TextField));
      await tester.pumpAndSettle();
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(events, ['ne', 'new', 'choose', 'published', 'close']);
      expect(f.FocusManager.instance.primaryFocus, same(trigger));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Details'), findsNWidgets(2));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(events, ['ne', 'new', 'choose', 'published', 'close', 'close']);
      expect(f.FocusManager.instance.primaryFocus, same(trigger));
    },
  );

  testWidgets(
    'modal controls stay in accessibility traversal above the barrier',
    (tester) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: const _PanelExample(a.PanelPlacement.center, true),
        ),
      );
      await tester.pumpAndSettle();
      List<String> labels() => tester.semantics
          .simulatedAccessibilityTraversal()
          .map((node) => node.label)
          .where((label) => label.isNotEmpty)
          .toList();
      expect(labels(), contains('Trigger'));
      await tester.tap(find.text('Trigger'));
      await tester.pumpAndSettle();
      expect(labels(), contains('Option'));
      expect(labels(), contains('Close'));
      expect(labels(), isNot(contains('Trigger')));
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(labels(), contains('Trigger'));
      expect(labels(), isNot(contains('Option')));
    },
  );

  testWidgets(
    'open dialogs retain the editor as the nearest shared theme changes',
    (tester) async {
      final services = a.PlatformServices();
      final field = find.byType(f.EditableText);
      final child = a.ArcaneDialog(
        isOpen: true,
        child: a.Builder(
          builder: (context) => a.TextInput(label: context.theme.name),
        ),
      );
      Future<void> show(a.ArcaneTheme theme) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.Theme(
              data: a.ArcaneTheme.shadcn,
              child: a.Theme(data: theme, child: child),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(theme.name), findsOneWidget);
        expect(
          f.Theme.of(tester.element(field)).colorScheme.primary,
          f.Color(theme.colors.accent),
        );
      }

      await show(a.ArcaneTheme.presets[1]);
      await tester.enterText(field, 'Keep editing');
      final editor = tester.widget<f.EditableText>(field);
      await show(a.ArcaneTheme.presets[2]);
      expect(
        tester.widget<f.EditableText>(field).controller,
        same(editor.controller),
      );
      expect(editor.controller.text, 'Keep editing');
      expect(editor.focusNode.hasFocus, isTrue);
    },
  );

  testWidgets(
    'command search has a separate accessibility target from results',
    (tester) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.ArcaneCommand(
            isOpen: true,
            groups: [
              a.CommandGroup(
                heading: 'Files',
                items: [a.CommandItem(label: 'Summary', onSelect: () {})],
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final target = tester.getSemantics(find.byType(f.EditableText));
      expect(
        target.rect.height,
        tester.getSize(find.byType(f.TextField)).height,
      );
      expect(target.label, startsWith('Search commands'));
      expect(
        tester.semantics.simulatedAccessibilityTraversal().map(
          (node) => node.label,
        ),
        containsAllInOrder([
          target.label,
          'Files',
          'Summary',
          contains('Enter Select'),
        ]),
      );
    },
  );

  testWidgets('search action accepts the last edit before the next frame', (
    tester,
  ) async {
    final events = <String>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.ArcaneCommand(
          isOpen: true,
          onClose: () => events.add('close'),
          groups: [
            a.CommandGroup(
              items: [
                a.CommandItem(
                  label: 'Overview',
                  onSelect: () => events.add('overview'),
                ),
                a.CommandItem(
                  label: 'Details',
                  onSelect: () => events.add('details'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    tester.testTextInput.enterText('det');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(events, ['details', 'close']);
  });

  testWidgets('command search accepts consecutive edits on adjacent frames', (
    tester,
  ) async {
    final changes = <String>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Screen(
          child: a.ArcaneCommand(
            isOpen: true,
            onSearch: changes.add,
            groups: const [
              a.CommandGroup(items: [a.CommandItem(label: 'Summary')]),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final editor = tester.widget<f.EditableText>(find.byType(f.EditableText));
    for (final character in 'summary'.split('')) {
      tester.testTextInput.enterText(editor.controller.text + character);
      await tester.pump(const Duration(milliseconds: 16));
      expect(editor.controller.text, changes.last);
    }
    await tester.pumpAndSettle();
    expect(changes, ['s', 'su', 'sum', 'summ', 'summa', 'summar', 'summary']);
    expect(editor.controller.text, 'summary');
    expect(find.text('Summary'), findsOneWidget);
  });

  for (final rtl in [false, true]) {
    testWidgets(
      'sheets follow direction and drawers use physical edges, rtl=$rtl',
      (tester) async {
        const content = a.Text('Content');
        Future<f.Rect> bounds(a.Widget panel) async {
          await tester.pumpWidget(
            ArcaneApp(
              services: a.PlatformServices(),
              child: a.ArcaneDirection(
                value: rtl
                    ? a.ArcaneDirectionValue.rtl
                    : a.ArcaneDirectionValue.ltr,
                children: [panel],
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Content'), findsOneWidget);
          return tester.getRect(find.bySemanticsIdentifier('edge'));
        }

        const left = f.Rect.fromLTWH(0, 0, 320, 600);
        const right = f.Rect.fromLTWH(480, 0, 320, 600);
        expect(
          await bounds(
            const a.ArcaneSheet.end(
              id: 'edge',
              isOpen: true,
              size: a.SheetSize.sm,
              title: 'Panel',
              titleTrailing: a.Text('Info'),
              child: content,
            ),
          ),
          rtl ? left : right,
        );
        expect(find.text('Info'), findsOneWidget);
        expect(
          await bounds(
            const a.ArcaneSheet(
              id: 'edge',
              isOpen: true,
              position: a.SheetPosition.start,
              size: a.SheetSize.lg,
              maxWidth: 320,
              child: content,
            ),
          ),
          rtl ? right : left,
        );
        for (final (position, expected) in [
          (a.SheetPosition.left, left),
          (a.SheetPosition.right, right),
        ]) {
          expect(
            await bounds(
              a.ArcaneSheet(
                id: 'edge',
                isOpen: true,
                position: position,
                size: a.SheetSize.sm,
                child: content,
              ),
            ),
            expected,
          );
        }
        expect(
          await bounds(
            const a.ArcaneDrawer.left(
              id: 'edge',
              isOpen: true,
              width: '40%',
              child: content,
            ),
          ),
          left,
        );
        expect(
          await bounds(
            const a.ArcaneDrawer.right(
              id: 'edge',
              isOpen: true,
              width: '320px',
              child: content,
            ),
          ),
          right,
        );
        expect(
          await bounds(
            const a.ArcaneDrawer.right(
              id: 'edge',
              isOpen: true,
              width: 'clamp(240px, 50vw + .5rem, 480px)',
              height: 'calc(100% - min(50vh, 12rem))',
              child: content,
            ),
          ),
          const f.Rect.fromLTWH(392, 96, 408, 408),
        );
        const adaptive = a.ArcaneDrawer.left(
          id: 'edge',
          isOpen: true,
          width: '50vh',
          height: '25vw',
          child: content,
        );
        expect(await bounds(adaptive), const f.Rect.fromLTWH(0, 200, 300, 200));
        tester.view.physicalSize =
            const f.Size(600, 800) * tester.view.devicePixelRatio;
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.bySemanticsIdentifier('edge')),
          const f.Rect.fromLTWH(0, 325, 400, 150),
        );
        tester.view.resetPhysicalSize();
        expect(
          await bounds(
            const a.ArcaneDrawer.bottom(
              id: 'edge',
              isOpen: true,
              height: '25%',
              child: content,
            ),
          ),
          const f.Rect.fromLTWH(0, 450, 800, 150),
        );
        expect(find.text('Close'), findsNothing);
        expect(
          await bounds(
            const a.ArcaneSheet.top(
              id: 'edge',
              isOpen: true,
              size: a.SheetSize.md,
              child: content,
            ),
          ),
          const f.Rect.fromLTWH(0, 0, 800, 300),
        );
        expect(
          await bounds(
            const a.ArcaneSheet.bottom(
              id: 'edge',
              isOpen: true,
              size: a.SheetSize.sm,
              child: content,
            ),
          ),
          const f.Rect.fromLTWH(0, 420, 800, 180),
        );
        expect(find.text('Close'), findsNothing);
      },
    );
  }
  testWidgets('Escape leaves a protected command search and its text intact', (
    tester,
  ) async {
    var closed = 0;
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.ArcaneCommand(
          id: 'commands',
          groups: const [],
          isOpen: true,
          escapeCloses: false,
          onClose: () => closed++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final field = find.byType(f.EditableText);
    await tester.enterText(field, 'draft');
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(tester.widget<f.EditableText>(field).controller.text, 'draft');
    expect(find.textContaining('Esc Close'), findsNothing);
    expect(closed, 0);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(closed, 1);
    expect(field, findsNothing);
  });
  for (final kind in [
    a.PanelPlacement.center,
    a.PanelPlacement.bottom,
    a.PanelPlacement.right,
  ]) {
    testWidgets('${kind.name} allows Tab out when focusTrap is off', (
      tester,
    ) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: _PanelExample(kind, false, trap: false),
        ),
      );
      await tester.tap(find.text('Trigger'));
      await tester.pumpAndSettle();
      final scope = f.FocusScope.of(tester.element(find.text('Option')));
      expect(scope.hasFocus, isTrue);
      for (var i = 0; i < 6 && scope.hasFocus; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
      expect(scope.hasFocus, isFalse);
      expect(find.text('Option'), findsOneWidget);
      final outside = f.Offset(60, tester.getCenter(find.text('First')).dy);
      expect(
        tester
            .getRect(find.bySemanticsIdentifier('test-panel'))
            .contains(outside),
        isFalse,
      );
      await tester.tapAt(outside);
      await tester.pumpAndSettle();
      expect(find.text('Option'), findsNothing);
    });
    for (final conditional in [false, true]) {
      final mode = conditional ? 'removed' : 'hidden';
      testWidgets(
        '${kind.name} blocks Escape and skips focus return when $mode',
        (tester) async {
          await tester.pumpWidget(
            ArcaneApp(
              services: a.PlatformServices(),
              child: _PanelExample(
                kind,
                conditional,
                escape: false,
                restore: false,
              ),
            ),
          );
          final trigger = f.Focus.of(tester.element(find.text('Trigger')));
          trigger.requestFocus();
          await tester.pumpAndSettle();
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          expect(find.text('Option'), findsOneWidget);
          final semantics = tester.getSemantics(
            find.bySemanticsIdentifier('test-panel'),
          );
          expect(
            semantics.getSemanticsData().role,
            kind == a.PanelPlacement.center
                ? SemanticsRole.alertDialog
                : SemanticsRole.dialog,
          );
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(find.text('Option'), findsNothing);
          expect(trigger.hasFocus, isFalse);
        },
      );
      testWidgets(
        '${kind.name} panel contains Tab and restores focus when $mode',
        (tester) async {
          await tester.pumpWidget(
            ArcaneApp(
              services: a.PlatformServices(),
              child: _PanelExample(kind, conditional),
            ),
          );
          await tester.pumpAndSettle();
          Future<void> key(LogicalKeyboardKey key) async {
            await tester.sendKeyEvent(key);
            await tester.pumpAndSettle();
          }

          final trigger = f.Focus.of(tester.element(find.text('Trigger')));
          trigger.requestFocus();
          await tester.pumpAndSettle();
          expect(trigger.hasFocus, isTrue);
          await key(LogicalKeyboardKey.enter);
          expect(find.text('Option'), findsOneWidget);
          final option = tester.element(find.text('Option'));
          final scope = f.FocusScope.of(option);
          expect(f.Focus.of(option).hasFocus, isTrue);
          for (final backwards in [false, true]) {
            if (backwards) {
              await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
            }
            var reachedClose = false;
            for (var i = 0; i < 7; i++) {
              await key(LogicalKeyboardKey.tab);
              expect(scope.hasFocus, isTrue);
              expect(trigger.hasFocus, isFalse);
              if (f.Focus.of(tester.element(find.text('Close'))).hasFocus) {
                reachedClose = true;
              }
            }
            if (backwards) {
              await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
            }
            expect(reachedClose, isTrue);
          }
          await key(LogicalKeyboardKey.escape);
          expect(find.text('Option'), findsNothing);
          expect(trigger.hasFocus, isTrue, reason: 'Trigger lost focus');
          await key(LogicalKeyboardKey.enter);
          expect(find.text('Option'), findsOneWidget);
        },
      );
    }
  }
}
