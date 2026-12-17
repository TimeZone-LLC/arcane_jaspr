import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('indexed code keeps focus, gaps and parent replacements', (
    tester,
  ) async {
    final services = a.PlatformServices();
    final events = <(int, String)>[];
    Future<void> render(
      List<String> digits, {
      int length = 4,
      bool disabled = false,
    }) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.Screen(
            child: a.ArcaneFormField(
              disabled: disabled,
              children: [
                const a.ArcaneFieldLabel('Access code'),
                a.ArcaneOtpInput.indexed(
                  digits: digits,
                  length: length,
                  obscure: true,
                  error: disabled ? null : 'Try again',
                  separator: '-',
                  separatorPosition: 2,
                  onInput: (i, text) => events.add((i, text)),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final fields = find.byType(f.TextField);
    f.TextField field(int i) => tester.widget<f.TextField>(fields.at(i));
    List<String> values() => tester
        .widgetList<f.TextField>(fields)
        .map((f) => f.controller!.text)
        .toList();
    await render(['0', '', '9']);
    expect(values(), ['0', '', '9', '']);
    expect(field(0).obscureText, isTrue);
    expect(field(0).autofillHints, contains(f.AutofillHints.oneTimeCode));
    expect(field(1).autofillHints, isNull);
    expect(find.text('-'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.bySemanticsLabel('Access code, digit 2 of 4'), findsOneWidget);
    await tester.enterText(fields.at(1), '4');
    await tester.pumpAndSettle();
    expect(field(2).focusNode!.hasFocus, isTrue);
    expect(values(), ['0', '4', '9', '']);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(field(1).focusNode!.hasFocus, isTrue);
    await tester.enterText(fields.at(1), '0-498');
    await tester.pumpAndSettle();
    expect(values(), ['0', '4', '9', '8']);
    expect(field(3).focusNode!.hasFocus, isTrue);
    await tester.enterText(fields.at(2), '');
    await tester.pumpAndSettle();
    expect(values(), ['0', '4', '', '8']);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(field(1).focusNode!.hasFocus, isTrue);
    final editor = field(1).controller;
    await render(['', '7']);
    expect(field(1).controller, same(editor));
    expect(values(), ['', '7', '', '']);
    await render(['3'], length: 2, disabled: true);
    expect(values(), ['3', '']);
    expect(field(1).enabled, isFalse);
    expect(find.text('Try again'), findsNothing);
    expect(events, [(1, '4'), (1, '0498'), (2, '')]);
  });

  testWidgets('custom page buttons follow the latest sequence', (tester) async {
    final pages = <int>[];
    final services = a.PlatformServices();
    Future<void> render(List<int?> sequence) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.Screen(
            child: a.ArcanePagination(
              currentPage: 4,
              totalPages: 9,
              pageNumbers: sequence,
              showFirstLast: false,
              showPrevNext: false,
              onPageChange: pages.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await render([2, null, 4, 8]);
    expect(find.bySemanticsLabel('Page 4'), findsOneWidget);
    expect(find.text('…'), findsOneWidget);
    expect(find.text('1'), findsNothing);
    await tester.tap(find.text('8'));
    await render([4, 6]);
    expect(find.text('8'), findsNothing);
    expect(find.text('…'), findsNothing);
    await tester.tap(find.text('6'));
    await render([]);
    expect(find.text('4'), findsNothing);
    expect(pages, [8, 6]);
  });

  testWidgets('a parent can replace an edited value and clear the field', (
    tester,
  ) async {
    final services = a.PlatformServices();
    Future<void> render(String value) => tester.pumpWidget(
      ArcaneApp(
        services: services,
        child: a.TextInput(value: value, onChanged: (_) {}),
      ),
    );
    await render('Initial');
    final field = find.byType(f.EditableText);
    await tester.showKeyboard(field);
    final editor = tester.widget<f.EditableText>(field);
    tester.testTextInput.enterText('Saved');
    await tester.pump();
    await tester.pump();
    tester.testTextInput.enterText('Unsaved');
    await render('Saved');
    expect(editor.controller.text, 'Saved');
    tester.testTextInput.enterText('Another');
    await render('');
    expect(editor.controller.text, isEmpty);
    expect(editor.focusNode.hasFocus, isTrue);
  });

  testWidgets(
    'field controls carry accessible names, selection and disabled state',
    (tester) async {
      final calls = <bool>[];
      final pages = <int>[];
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Screen(
            child: a.Collection(
              children: [
                a.ArcaneCheckbox.warning(
                  checked: true,
                  ariaLabel: 'Mark task',
                  size: a.ComponentSize.sm,
                  onChanged: calls.add,
                ),
                a.ArcaneToggleSwitch.success(
                  value: false,
                  labelLeft: true,
                  label: 'Notify team',
                  onChanged: calls.add,
                ),
                a.ArcaneFormField(
                  disabled: true,
                  children: [
                    const a.ArcaneFieldLabel('Private'),
                    a.ArcaneToggleSwitch.destructive(
                      value: true,
                      onChanged: calls.add,
                    ),
                  ],
                ),
                a.ArcanePagination(
                  currentPage: 2,
                  totalPages: 4,
                  onPageChange: pages.add,
                ),
                a.ArcanePagination.simple(
                  currentPage: 4,
                  totalPages: 4,
                  onPageChange: pages.add,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Mark task'), findsOneWidget);
      expect(find.bySemanticsLabel('Private'), findsOneWidget);
      expect(find.text('Mark task'), findsNothing);
      expect(
        tester.widget<f.Switch>(find.byType(f.Switch).last).onChanged,
        isNull,
      );
      expect(
        tester.getCenter(find.text('Notify team')).dx,
        lessThan(tester.getCenter(find.byType(f.Switch).first).dx),
      );
      await tester.tap(find.byType(f.Checkbox));
      await tester.tap(find.text('Notify team'));
      expect(calls, [false, true]);
      expect(find.text('Page 4 of 4'), findsOneWidget);
      expect(find.bySemanticsLabel('Page 2'), findsOneWidget);
      await tester.tap(find.text('»'));
      await tester.tap(find.text('← Previous'));
      expect(pages, [4, 3]);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('all gesture actions support Enter and Space without a pointer', (
    tester,
  ) async {
    final events = <a.GestureType>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Screen(
          child: a.Collection(
            children: [
              for (final type in a.GestureType.values)
                a.OnGesture(
                  type: type,
                  action: () => events.add(type),
                  child: a.Text(type.name),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final type in a.GestureType.values) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(events, [type]);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(events, [type, type]);
      events.clear();
    }
  });

  testWidgets('numeric paste, single completion and inline commit or cancel', (
    tester,
  ) async {
    final events = <String>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Screen(
          child: a.Collection(
            children: [
              a.ArcaneOtpInput.fourDigit(obscure: true, onComplete: events.add),
              a.MutableText(
                'Title',
                onChanged: events.add,
                onEditingComplete: () => events.add('closed'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final inputs = find.byType(f.EditableText);
    await tester.enterText(inputs, '03-45a6');
    await tester.pumpAndSettle();
    final code = tester.widget<f.EditableText>(inputs);
    expect(code.controller.text, '0345');
    expect(code.obscureText, isTrue);
    expect(code.autofillHints, contains(f.AutofillHints.oneTimeCode));
    await tester.tap(find.text('Title'));
    await tester.pumpAndSettle();
    await tester.enterText(inputs.last, 'Draft');
    await tester.tap(find.byTooltip('Cancel editing'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit text'));
    await tester.pumpAndSettle();
    expect(tester.widget<f.EditableText>(inputs.last).controller.text, 'Title');
    await tester.enterText(inputs.last, 'Revised');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(events, ['0345', 'closed', 'Revised', 'closed']);
  });

  testWidgets(
    'grouped menu footer and delete affordance dispatch only the chosen command',
    (tester) async {
      final events = <String>[];
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Screen(
            child: a.Collection(
              children: [
                a.ArcaneMegaMenu(
                  label: 'Tools',
                  sections: [
                    a.ArcaneMegaMenuSection(
                      title: 'Edit',
                      items: [
                        a.MenuItemAction(
                          label: 'Paste',
                          onSelect: () => events.add('paste'),
                        ),
                      ],
                    ),
                  ],
                  footer: const a.Text('Notes'),
                ),
                a.DeleteMenuButton(
                  label: 'Delete draft',
                  onPressed: () => events.add('delete'),
                ),
                a.OnGesture.longPress(
                  action: () => events.add('hold'),
                  child: const a.Text('Hold'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      expect(find.text('Notes'), findsOneWidget);
      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('More actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete draft'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hold'));
      await tester.longPress(find.text('Hold'));
      await tester.pumpAndSettle();
      expect(events, ['paste', 'delete', 'hold']);
    },
  );
}
