import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:arcane_app/app.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_test/arcane_ui_test.dart';
import 'package:flutter/gestures.dart' show kSecondaryMouseButton;
import 'package:flutter/material.dart' as f;
import 'package:flutter/rendering.dart' as rendering;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;

void main() {
  testWidgets('scoped motion pauses and resumes the same clock', (
    tester,
  ) async {
    final samples = <double>[];
    final field = AsciiFieldController();
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: MotionProbe(samples, field)),
    );
    await tester.pumpAndSettle();
    Future<void> press(String label) async {
      await tester.tap(find.text(label));
      await tester.pump();
      await tester.pump();
    }

    Future<void> advance() => tester.pump(const Duration(milliseconds: 100));
    final original = field.capture();
    expect(original.trim(), isNotEmpty);
    await advance();
    expect(field.capture(), original);
    expect(samples, [0]);
    await press('Toggle effects');
    await advance();
    expect(samples.last, closeTo(.025, .001));
    await advance();
    await advance();
    // At quarter intensity the first 100 ms step takes 400 ms of active time.
    expect(find.text('Character reveal'), findsOneWidget);
    await advance();
    expect(find.text('Character reveal'), findsNothing);
    expect(find.bySemanticsLabel('Character reveal'), findsOneWidget);
    await press('Full intensity');
    final before = samples.last;
    await advance();
    expect(samples.last - before, closeTo(.1, .001));
    expect(samples.where((value) => value == 0), hasLength(1));
    expect(field.capture(), isNot(original));
    await press('Toggle effects');
    await tester.pumpAndSettle();
    final count = samples.length;
    final paused = field.capture();
    await tester.pump(const Duration(seconds: 1));
    expect(samples, hasLength(count));
    expect(field.capture(), paused);
    expect(find.text('Character reveal'), findsOneWidget);
    await press('Toggle effects');
    await advance();
    expect(samples.length, greaterThan(count));
    await tester.pumpWidget(const f.SizedBox.shrink());
    expect(field.capture(), isEmpty);
  });

  testWidgets(
    'typed selector searches, clears and waits for parent acceptance',
    (tester) async {
      final events = <int?>[];
      await tester.pumpWidget(
        ArcaneApp(services: memoryServices(), child: SelectorProbe(events)),
      );
      await tester.pumpAndSettle();
      Future<void> press(String label) async {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      expect(
        tester
            .getSemantics(find.text('Choose a stage'))
            .getSemanticsData()
            .flagsCollection
            .isExpanded,
        ui.Tristate.isFalse,
      );
      await press('Choose a stage');
      await tester.enterText(find.byType(f.EditableText), 'REV');
      await tester.pumpAndSettle();
      expect(find.text('Review'), findsNWidgets(2));
      expect(find.text('Done'), findsNothing);
      await press('Review');
      expect(events, [12]);
      await press('Review');
      expect(
        tester
            .widget<f.EditableText>(find.byType(f.EditableText))
            .controller
            .text,
        isEmpty,
      );
      await press('Done');
      expect(find.text('Review'), findsOneWidget);
      await press('Clear');
      expect(find.text('Choose a stage'), findsOneWidget);
      expect(events, [12, 13, null]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('external choices and notification actions stay parent-owned', (
    tester,
  ) async {
    final events = <String>[];
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: ChoiceProbe(events)),
    );
    await tester.pumpAndSettle();
    Future<void> press(String label) async {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await press('Morning');
    await tester.enterText(find.byType(f.EditableText), 'pm');
    await tester.pumpAndSettle();
    expect(find.text('Late shift'), findsOneWidget);
    expect(find.text('Overnight'), findsNothing);
    await press('Evening');
    await press('Close');
    await press('2 selected');
    await press('Close');
    await press('Clear selection');
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Deferred'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Cleared')).dy,
      greaterThan(tester.getTopLeft(find.text('Waiting')).dy),
    );
    await press('Inspect');
    expect(find.text('Cleared'), findsOneWidget);
    await press('Dismiss');
    expect(find.text('Cleared'), findsNothing);
    expect(events, ['option 2', 'clear', 'action', 'dismiss']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('parent-owned pickers navigate, cancel, confirm and clear', (
    tester,
  ) async {
    tester.view.physicalSize = const ui.Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final events = <String>[];
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: PickerProbe(events)),
    );
    await tester.pumpAndSettle();
    Future<void> press(String label) async {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await press('Review day 7');
    await press('Next');
    expect(find.text('2026 / 5'), findsOneWidget);
    await press('12');
    await press('Clear date');
    expect(find.text('Choose review'), findsOneWidget);
    for (final action in ['Cancel', 'Confirm']) {
      await press('12:15 AM');
      final period = find.byType(f.DropdownButton<String>).last;
      expect(tester.widget<f.DropdownButton<String>>(period).value, 'AM');
      await tester.tap(period);
      await tester.pumpAndSettle();
      await press('PM');
      await press(action);
    }
    expect(find.text('12:15 PM'), findsOneWidget);
    await press('Clear time');
    expect(find.text('Choose hour'), findsOneWidget);
    expect(events, [
      'next',
      'May 12, 2026',
      'date cleared',
      'period',
      'cancel',
      'period',
      'confirm',
      'time cleared',
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'indexed FAQ waits for the parent and keeps the requested rows open',
    (tester) async {
      final requests = <(int, bool)>[];
      await tester.pumpWidget(
        ArcaneApp(services: memoryServices(), child: AccordionProbe(requests)),
      );
      await tester.pumpAndSettle();
      Future<void> press(String title) async {
        await tester.tap(
          title == 'Apply request'
              ? find.text(title)
              : find.widgetWithText(f.TextButton, title),
        );
        await tester.pumpAndSettle();
      }

      void expanded(bool first, bool second) {
        for (final (name, visible) in [('First', first), ('Second', second)]) {
          expect(
            find.text('$name answer'),
            visible ? findsOneWidget : findsNothing,
          );
          final trigger = tester
              .getSemantics(find.text(name))
              .getSemanticsData();
          expect(trigger.label, contains(name));
          expect(trigger.flagsCollection.isButton, isTrue);
          expect(trigger.hasAction(ui.SemanticsAction.tap), isTrue);
          expect(
            trigger.flagsCollection.isExpanded,
            visible ? ui.Tristate.isTrue : ui.Tristate.isFalse,
          );
        }
      }

      expanded(true, false);
      for (final (name, color) in [
        ('First', 0xff773311),
        ('Second', 0xff114477),
      ]) {
        final trigger = find.ancestor(
          of: find.text(name),
          matching: find.byType(f.TextButton),
        );
        expect(
          find.descendant(
            of: trigger,
            matching: find.byWidgetPredicate(
              (w) => w is f.Text && w.style?.color == ui.Color(color),
            ),
          ),
          findsOneWidget,
        );
      }
      await press('Second');
      expanded(true, false);
      await press('Apply request');
      expanded(true, true);
      await press('First');
      await press('Apply request');
      expanded(false, true);
      expect(requests, [(1, true), (0, false)]);
    },
  );

  testWidgets('physical gaps and keyed state survive wrap direction changes', (
    tester,
  ) async {
    final log = <String>[];
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: WrapProbe(log)),
    );
    await tester.pumpAndSettle();
    Future<void> press(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await press('A 0 ShadCN');
    for (final rtl in [false, true]) {
      for (final reverse in [false, true]) {
        for (final vertical in [false, true]) {
          final cells = find.byWidgetPredicate(
            (w) =>
                w is f.Container &&
                w.constraints ==
                    const f.BoxConstraints.tightFor(width: 144, height: 56),
          );
          expect(cells, findsNWidgets(3));
          final origin = tester.getTopLeft(cells.at(0));
          (num, num) offset(int i) {
            final delta = tester.getTopLeft(cells.at(i)) - origin;
            return (delta.dx, delta.dy);
          }

          final dx = rtl ? -157 : 157;
          final dy = reverse ? -65 : 65;
          expect(offset(1), vertical ? (0, dy) : (reverse ? -dx : dx, 0));
          expect(offset(2), vertical ? (dx, 0) : (0, 65));
          expect(find.text('A 1 ShadCN'), findsOneWidget);
          await press('Next layout');
        }
      }
    }
    expect(log.where((entry) => entry == 'init A'), hasLength(1));
  });

  testWidgets('controlled tabs keep the parent selection until accepted', (
    tester,
  ) async {
    final requests = <int>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: ControlledTabsProbe(requests),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> press(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    void panel(String? label) {
      for (final name in ['First', 'Last', 'Locked']) {
        expect(
          find.text('$name panel'),
          name == label ? findsOneWidget : findsNothing,
        );
      }
    }

    await press('First');
    await press('Locked');
    await press('Last');
    expect(requests, [0, 2]);
    panel('First');
    await press('Apply');
    panel('Last');
    await press('Lock');
    panel('Locked');
    final buttons = tester
        .widgetList<f.OutlinedButton>(find.byType(f.OutlinedButton))
        .take(3)
        .toList();
    expect(buttons.last.focusNode!.skipTraversal, isFalse);
    expect(buttons.first.focusNode!.skipTraversal, isTrue);
    await press('Clear');
    panel(null);
    expect(requests, [0, 2]);
  });

  testWidgets(
    'scroll rail restores its own position and adapts to narrow widths',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final services = memoryServices();
      Widget history() => ArcaneScrollRailLayout(
        rail: ArcaneScrollRail(
          height: 180,
          scrollPersistenceId: 'review-history',
          children: [for (var i = 0; i < 24; i++) Text('Session $i')],
        ),
        child: const ArcaneBox.card(child: Text('Archive')),
      );
      Future<void> show(bool visible) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: SingleChildScrollView(
              child: visible ? history() : const Text('Hidden'),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      tester.view.physicalSize = const ui.Size(800, 740);
      await show(true);
      final entry = find.text('Session 0'), title = find.text('Archive');
      expect(
        tester.getTopLeft(entry).dx,
        lessThan(tester.getTopLeft(title).dx),
      );
      final start = tester.getTopLeft(entry).dy;
      await tester.drag(find.text('Session 3'), const ui.Offset(0, -110));
      await tester.pumpAndSettle();
      final moved = tester.getTopLeft(entry).dy;
      expect(moved, lessThan(start));
      await show(false);
      await show(true);
      expect(tester.getTopLeft(entry).dy, closeTo(moved, 1));
      final scroll = f.Scrollable.of(tester.element(entry));
      tester.view.physicalSize = const ui.Size(320, 740);
      await tester.pumpAndSettle();
      expect(f.Scrollable.of(tester.element(entry)), same(scroll));
      expect(tester.getTopLeft(entry).dy, closeTo(moved, 1));
      expect(tester.getTopLeft(title).dy, greaterThan(180));
      tester.view.physicalSize = const ui.Size(800, 740);
      await tester.pumpAndSettle();
      expect(f.Scrollable.of(tester.element(entry)), same(scroll));
      expect(tester.getTopLeft(entry).dy, closeTo(moved, 1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('divider adjusts with drag, keyboard and collapse', (
    tester,
  ) async {
    final changes = <List<double>>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: ArcaneResizable(
          onResize: changes.add,
          panels: const [
            ResizablePanelData(
              child: Text('Brief contents'),
              label: 'Brief',
              defaultSize: 40,
              minSize: 25,
              maxSize: 60,
              collapsible: true,
            ),
            ResizablePanelData(child: Text('Checklist')),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final divider = find.bySemanticsLabel('Resize Brief');
    expect(divider, findsOneWidget);
    await tester.drag(divider, const ui.Offset(100, 0));
    await tester.pumpAndSettle();
    expect(changes.last.first, greaterThan(40));
    final focus = find.descendant(of: divider, matching: find.byType(f.Focus));
    f.Focus.of(
      tester.element(
        find
            .descendant(of: focus.first, matching: find.byType(f.MouseRegion))
            .first,
      ),
    ).requestFocus();
    await tester.pumpAndSettle();
    for (final key in [
      LogicalKeyboardKey.end,
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.enter,
    ]) {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }
    expect(changes.skip(changes.length - 3).map((pair) => pair.first), [
      60,
      0,
      60,
    ]);
    expect(find.text('Brief contents'), findsOneWidget);
  });

  testWidgets(
    'command arrows skip disabled results and enter selects the focused action',
    (tester) async {
      final events = <String>[];
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneCommand(
            isOpen: true,
            onClose: () => events.add('close'),
            groups: [
              CommandGroup(
                heading: 'Project',
                items: [
                  CommandItem(
                    label: 'First',
                    onSelect: () => events.add('first'),
                  ),
                  CommandItem(
                    label: 'Unavailable',
                    disabled: true,
                    onSelect: () => events.add('disabled'),
                  ),
                  CommandItem(
                    label: 'Last',
                    onSelect: () => events.add('last'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
                .widget<f.TextField>(find.byType(f.TextField))
                .focusNode
                ?.hasFocus ??
            tester
                .widget<f.EditableText>(find.byType(f.EditableText))
                .focusNode
                .hasFocus,
        isTrue,
      );
      for (final key in [
        LogicalKeyboardKey.arrowDown,
        LogicalKeyboardKey.arrowDown,
        LogicalKeyboardKey.enter,
      ]) {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }
      expect(events, ['last', 'close']);
      expect(find.text('Commands'), findsNothing);
    },
  );

  testWidgets(
    'cancel discards text and only an exact phrase permits confirmation',
    (tester) async {
      final saved = <String>[];
      int cancelled = 0;
      Future<void> show(Widget child) async {
        await tester.pumpWidget(
          ArcaneApp(services: memoryServices(), child: child),
        );
        await tester.pumpAndSettle();
      }

      DialogText note(bool open) => DialogText(
        title: 'Notes',
        maxLines: 3,
        maxLength: 5,
        initialValue: 'Start',
        isOpen: open,
        onCancel: () => cancelled++,
        onConfirm: saved.add,
      );
      await show(note(true));
      final field = find.byType(f.TextField);
      await tester.enterText(field, 'Ignore');
      await tester.pumpAndSettle();
      expect(find.text('Use at most 5 characters'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(cancelled, 1);
      expect(saved, isEmpty);
      await show(note(false));
      await show(note(true));
      expect(tester.widget<f.TextField>(field).controller!.text, 'Start');
      await tester.enterText(field, 'New');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(saved, ['New']);
      await show(
        ConfirmText(
          title: 'Reset',
          confirmPhrase: 'CLEAR',
          onConfirm: saved.add,
        ),
      );
      await tester.enterText(field, 'clear');
      await tester.pumpAndSettle();
      final button = find.widgetWithText(f.FilledButton, 'Confirm');
      expect(tester.widget<f.FilledButton>(button).onPressed, isNull);
      await tester.enterText(field, 'CLEAR');
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(saved, ['New', 'CLEAR']);
      expect(field, findsNothing);
    },
  );
  testWidgets('date range replaces both endpoints inside one modal', (
    tester,
  ) async {
    final spans = <DateRange?>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: DialogDateRange(
          title: 'Schedule',
          value: DateRange(
            start: DateTime(2026, 12, 8),
            end: DateTime(2026, 12, 9),
          ),
          onConfirm: spans.add,
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('14');
    expect(
      tester
          .widget<f.FilledButton>(find.widgetWithText(f.FilledButton, 'Done'))
          .onPressed,
      isNull,
    );
    await tap('12');
    await tap('Done');
    expect(spans.single!.start, DateTime(2026, 12, 12));
    expect(spans.single!.end, DateTime(2026, 12, 14));
  });

  testWidgets('rating and pricing actions remain usable at large text', (
    tester,
  ) async {
    tester.view.physicalSize = const ui.Size(320, 840);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const tier = PricingTier(
      name: 'Studio',
      features: ['Projects'],
      description: 'A shared workspace',
      price: 7,
      ctaText: 'Select Studio',
    );
    PricingTier? selected;
    int? rating;
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: SingleChildScrollView(
          child: Collection(
            children: [
              ArcaneStructuredCard(
                header: const Text('Vote'),
                body: RatingStars(
                  rating: 2,
                  interactive: true,
                  onRatingChanged: (v) => rating = v,
                ),
                footer: const Text('For this project'),
              ),
              PricingGrid(
                tiers: const [tier],
                onTierSelected: (t) => selected = t,
              ),
              const TestimonialCard(
                quote: 'Excellent',
                authorName: 'Mira Chen',
                rating: 4,
                authorTitle: 'Editor',
                authorCompany: 'Press',
              ),
              const StatCardRow(
                cards: [
                  StatCard(
                    label: 'Hours allocated',
                    value: '70%',
                    trend: '10%',
                    footer: Text('Details'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Rate 4 out of 5'));
    expect(rating, 4);
    final select = find.text('Select Studio');
    await tester.ensureVisible(select);
    await tester.pumpAndSettle();
    await tester.tap(select);
    expect(identical(selected, tier), isTrue);
    expect(find.text('MC'), findsOneWidget);
    expect(find.text('Editor · Press'), findsOneWidget);
    expect(find.text('Details'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('a card fires its callback or opens its destination once', (
    tester,
  ) async {
    var count = 0;
    final locations = <Uri>[];
    final services = memoryServices()
      ..register(Operation.open, (uri) {
        locations.add(uri);
        return const Result<void>.success(null);
      });
    await tester.pumpWidget(
      ArcaneApp(
        services: services,
        child: Collection(
          children: [
            IconCard(
              title: 'Callback',
              icon: ArcaneIcon.fileText(),
              onTap: () => count++,
            ),
            FeatureCard(
              title: 'Go',
              description: 'Open site',
              href: 'https://example.org',
              onTap: () => count++,
            ),
            CtaCard(
              title: 'Example',
              ctaText: 'Continue',
              height: 100,
              onTap: () => count++,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final name in ['Callback', 'Go', 'Continue']) {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
    }
    expect(count, 2);
    expect(locations, [Uri.parse('https://example.org')]);
  });

  testWidgets('sticky tables scroll both axes and keep header above the rows', (
    tester,
  ) async {
    tester.view.physicalSize = const ui.Size(320, 780);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: SingleChildScrollView(
          child: Collection(
            children: [
              StaticTable(
                headers: const ['Name', 'Hours', 'Count'],
                stickyHeader: true,
                striped: true,
                maxHeight: 175,
                rows: [
                  for (int i = 0; i < 15; i++)
                    [Text('Project $i'), Text('$i'), Text('Item $i')],
                ],
              ),
              KeyValueTable(rows: [KeyValueRow.text('Report owner', 'Mira')]),
              const Markdown('## Report\n- First\n- Second'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final row = find.text('Project 0');
    final header = find.text('Name');
    final top = tester.getTopLeft(header);
    final start = tester.getTopLeft(row);
    await tester.drag(row, const ui.Offset(0, -90));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(header), top);
    expect(tester.getTopLeft(row).dy, lessThan(start.dy));
    await tester.drag(header, const ui.Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(header).dx, lessThan(top.dx));
    expect(
      tester.getTopLeft(find.text('Report owner')).dy,
      lessThan(tester.getTopLeft(find.text('Mira')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact bar, card actions and disclosure remain independent', (
    tester,
  ) async {
    final log = <String>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: SingleChildScrollView(
          child: Center(
            child: SizedBox(
              width: 290,
              child: Collection(
                children: [
                  Bar(
                    titleText: 'Details',
                    backButton: BarBackButtonMode.auto,
                    onBack: () => log.add('back'),
                  ),
                  CardSection(
                    titleText: 'Work',
                    leading: const Text('Active'),
                    onPressed: () => log.add('open'),
                    children: [
                      Expander(
                        header: const Text('Tasks'),
                        child: Tile(
                          titleText: 'Review',
                          onPressed: () => log.add('tile'),
                        ),
                      ),
                    ],
                  ),
                  CenterBody(
                    iconData: ArcaneIcon.house,
                    message: 'No previews',
                    actionText: 'Refresh',
                    onActionPressed: () => log.add('refresh'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back').first);
    for (final label in ['Tasks', 'Review', 'Open', 'Refresh']) {
      final target = find
          .ancestor(
            of: find.text(label),
            matching: find.bySubtype<f.ButtonStyleButton>(),
          )
          .first;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    expect(log, ['back', 'tile', 'open', 'refresh']);
  });

  testWidgets('the page constrains its own grid, direction and toolbar', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final selected = <int>[];
    for (final width in [320.0, 1440.0, 375.0]) {
      tester.view.physicalSize = ui.Size(width, 920);
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: SingleChildScrollView(
            child: ArcanePage(
              title: 'Reports',
              width: ArcanePageWidth.reading,
              actions: const [
                Button(label: 'Open overview'),
                Button(label: 'Edit preferences'),
              ],
              body: Collection(
                children: [
                  const ArcaneDirection(
                    value: ArcaneDirectionValue.rtl,
                    children: [
                      Carpet(children: [Text('First'), Text('Second')]),
                    ],
                  ),
                  const Section(
                    titleText: 'Layout',
                    showDivider: true,
                    card: true,
                    subtitleText: 'Select columns',
                    trailing: Badge(label: 'Active'),
                    children: [
                      ButtonPanel(
                        children: [
                          Button(label: 'Cancel'),
                          Button(label: 'Save'),
                        ],
                      ),
                    ],
                  ),
                  RadioCards<int>(
                    values: const [1, 2],
                    label: 'Columns',
                    value: 1,
                    labelBuilder: (n) => 'Use $n',
                    onChanged: selected.add,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final first = find.text('First'), second = find.text('Second');
      final a = tester.getTopLeft(first), b = tester.getTopLeft(second);
      expect(f.Directionality.of(tester.element(first)), f.TextDirection.rtl);
      if (width < 600) {
        expect(b.dy, greaterThan(a.dy));
      } else {
        expect(a.dy, b.dy);
        expect(a.dx, greaterThan(b.dx));
        expect(b.dx, greaterThanOrEqualTo((width - 768) / 2));
      }
      expect(tester.takeException(), isNull);
    }
    await tester.ensureVisible(find.text('Use 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use 2'));
    await tester.pumpAndSettle();
    expect(selected, [2]);
  });

  testWidgets(
    'navigation panel follows activation, dismissal, routing and disable',
    (tester) async {
      final log = <String>[];
      Future<void> render({bool disabled = false}) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: memoryServices(),
            child: Center(
              child: ArcaneFieldSet(
                disabled: disabled,
                children: [
                  ArcaneNavDropdown(
                    label: 'Pages',
                    width: 230,
                    alignRight: true,
                    onNavigate: (uri) => log.add(uri.toString()),
                    content: Collection(
                      children: [
                        const ArcaneDropdownSectionHeader(
                          title: 'Browse pages',
                        ),
                        const ArcaneDropdownDivider(),
                        ArcaneDropdownItem(
                          label: 'Inbox',
                          href: '/inbox',
                          icon: ArcaneIcon.house(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await render();
      await tester.tap(find.text('Pages'));
      await tester.pumpAndSettle();
      expect(find.text('Browse pages'), findsOneWidget);
      await tester.tap(find.text('Inbox'));
      await tester.pumpAndSettle();
      expect(log, ['/inbox']);
      expect(find.text('Browse pages'), findsNothing);
      await tester.tap(find.text('Pages'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Browse pages'), findsNothing);
      final mouse = await tester.createGesture(
        kind: ui.PointerDeviceKind.mouse,
      );
      await mouse.addPointer();
      await mouse.moveTo(tester.getCenter(find.text('Pages')));
      await tester.pumpAndSettle();
      expect(find.text('Browse pages'), findsOneWidget);
      await mouse.moveTo(const ui.Offset(1, 1));
      await tester.pump(const Duration(milliseconds: 220));
      await tester.pumpAndSettle();
      expect(find.text('Browse pages'), findsNothing);
      await mouse.removePointer();
      await tester.tap(find.text('Pages'));
      await tester.pumpAndSettle();
      await render(disabled: true);
      expect(find.text('Browse pages'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('compact sidebar and nested contents route at large text sizes', (
    tester,
  ) async {
    tester.view.physicalSize = const ui.Size(320, 720);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final log = <String>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: SingleChildScrollView(
          child: Collection(
            children: [
              ArcaneSidebar(
                collapsed: true,
                rightSide: true,
                onNavigate: (uri) => log.add(uri.toString()),
                children: [
                  const ArcaneSidebarCollapsed(children: [Text('A')]),
                  ArcaneSidebarSection(
                    label: 'Folders',
                    children: [
                      const ArcaneSidebarItem(
                        label: 'Inbox',
                        href: '/inbox',
                        badge: '3',
                      ),
                      ArcaneSidebarItem(
                        label: 'Disabled',
                        disabled: true,
                        onTap: () => log.add('bad'),
                      ),
                    ],
                  ),
                ],
              ),
              ArcaneToc(
                onNavigate: log.add,
                entries: const [
                  TocEntry(
                    id: 'one',
                    text: 'Introduction',
                    depth: 1,
                    children: [
                      TocEntry(id: 'two', text: 'More details', depth: 2),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('A'), findsOneWidget);
    await tester.tap(find.byTooltip('Inbox (3)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Disabled'), warnIfMissed: false);
    await tester.tap(find.text('More details'));
    await tester.pumpAndSettle();
    expect(log, ['/inbox', 'two']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bound fields change keys and expose labeled validation', (
    tester,
  ) async {
    final provider = ArcaneFieldMapProvider<String>(
      storage: {'first': 'One', 'second': 'Two'},
      defaultValue: '',
    );
    addTearDown(provider.dispose);
    final submissions = <String>[];
    Future<void> render(String key) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: SingleChildScrollView(
            child: ArcaneFormProvider(
              validator: (v) => {
                'project': v['project'] == null ? 'Enter a project' : null,
              },
              onSubmit: (v) => submissions.add(v['project'] as String),
              builder: (form) => ArcaneForm(
                onSubmit: form.submit,
                submitText: 'Accept project',
                children: [
                  ArcaneStringField(name: key, provider: provider),
                  ArcaneFieldWrapper(
                    labelText: 'Project name',
                    error: form.errors['project'],
                    field: TextInput(
                      value: form.values['project'] as String? ?? '',
                      onChanged: (v) => form.setValue('project', v),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await render('First');
    expect(find.text('One'), findsOneWidget);
    await tester.tap(find.text('Accept project'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a project'), findsOneWidget);
    expect(submissions, isEmpty);
    await tester.tap(find.text('Project name'));
    await tester.pumpAndSettle();
    final inputs = find.byType(f.TextField);
    expect(tester.widget<f.TextField>(inputs.last).focusNode!.hasFocus, isTrue);
    await tester.enterText(inputs.last, 'Design');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accept project'));
    await tester.pumpAndSettle();
    expect(submissions, ['Design']);
    await render('Second');
    await provider.setValue('first', 'obsolete');
    await tester.pumpAndSettle();
    expect(find.text('Two'), findsOneWidget);
    expect(find.text('obsolete'), findsNothing);
    await tester.enterText(inputs.first, 'Updated');
    await tester.pumpAndSettle();
    expect(provider.storage['second'], 'Updated');
  });

  testWidgets(
    'time field supports cancel, period changes and reset at 320 pixels',
    (tester) async {
      tester.view.physicalSize = const ui.Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final p = ArcaneFieldMapProvider<TimeOfDay>(
        storage: {},
        defaultValue: const TimeOfDay(hour: 0, minute: 15),
      );
      addTearDown(p.dispose);
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: Center(
            child: ArcaneTimeField(name: 'Start', provider: p),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String label) async {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      await tap('12:15 AM');
      await tap('Cancel');
      expect(p.storage, isEmpty);
      await tap('12:15 AM');
      await tester.tap(find.byType(f.DropdownButton<String>).last);
      await tester.pumpAndSettle();
      await tap('PM');
      await tap('Set time');
      expect(p.currentValue.hour, 12);
      await tap('12:15 PM');
      await tap('Clear');
      expect(p.currentValue, p.defaultValue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('color drafts are local until complete', (tester) async {
    final p = ArcaneFieldMapProvider<Color>(
      storage: {},
      defaultValue: const Color(0xff112233),
    );
    addTearDown(p.dispose);
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: SingleChildScrollView(
          child: ArcaneColorField(name: 'Marker', provider: p),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final text = find.byType(f.TextField);
    await tester.enterText(text, 'zz');
    await tester.pumpAndSettle();
    expect(find.text('Enter six hexadecimal digits.'), findsOneWidget);
    expect(p.storage, isEmpty);
    await tester.enterText(text, '#45abcd');
    await tester.pumpAndSettle();
    expect(find.text('Enter six hexadecimal digits.'), findsNothing);
    expect(p.currentValue.value, 0xff45abcd);
  });

  testWidgets(
    'context menu keeps the primary action and handles pointer, touch and keys',
    (tester) async {
      final log = <String>[];
      Future<void> render({bool locked = false, bool plain = false}) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: memoryServices(),
            child: Center(
              child: ArcaneFieldSet(
                disabled: locked,
                children: [
                  ArcaneContextMenu(
                    trigger: plain
                        ? const Text('Review')
                        : Button(
                            label: 'Review',
                            onPressed: () => log.add('primary'),
                          ),
                    items: [
                      const MenuItemAction(
                        label: 'Unavailable',
                        disabled: true,
                      ),
                      MenuItemAction(
                        label: 'Related',
                        onSelect: () => log.add('related'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      final trigger = find.text('Review'), choice = find.text('Related');
      await render();
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      expect(log, ['primary']);
      expect(choice, findsNothing);
      await tester.tap(
        trigger,
        kind: ui.PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();
      expect(choice, findsOneWidget);
      await tester.tap(choice);
      await tester.pumpAndSettle();
      expect(log, ['primary', 'related']);
      await tester.longPress(trigger);
      await tester.pumpAndSettle();
      expect(choice, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(choice, findsNothing);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.f10);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(choice, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(log, ['primary', 'related', 'related']);
      await render(plain: true);
      await tester.longPress(trigger);
      await tester.pumpAndSettle();
      expect(choice, findsOneWidget);
      await render(plain: true, locked: true);
      expect(choice, findsNothing);
      await tester.longPress(trigger, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(choice, findsNothing);
    },
  );

  testWidgets(
    'skeleton geometry and animation follow constraints and motion preferences',
    (tester) async {
      for (final reduced in [false, true]) {
        await tester.pumpWidget(
          ArcaneApp(
            services: memoryServices(),
            child: Theme(
              data: ArcaneTheme.shadcn.preferences(reduceMotion: reduced),
              child: const Center(
                child: SizedBox(
                  width: 200,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ArcaneSkeletonText(lines: 2, lineHeight: 12),
                      ArcaneSkeleton.circle(height: 48),
                      ArcaneSkeleton.line(width: 55, animate: false),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        final blocks = find.byWidgetPredicate(
          (w) =>
              w is f.Container &&
              w.decoration is f.BoxDecoration &&
              (w.decoration! as f.BoxDecoration).color?.toARGB32() ==
                  const ArcaneSkeleton().fill(ArcaneTheme.shadcn.colors),
        );
        expect(blocks, findsNWidgets(4));
        expect(
          [for (var i = 0; i < 4; i++) tester.getSize(blocks.at(i))],
          const [
            f.Size(200, 12),
            f.Size(140, 12),
            f.Size.square(48),
            f.Size(55, 16),
          ],
        );
        // A curved pulse exposes its interpolated opacity.
        // Check the visible fade of each block, including the static line.
        for (var i = 0; i < 4; i++) {
          final fades = tester.widgetList<f.FadeTransition>(
            find.ancestor(
              of: blocks.at(i),
              matching: find.byType(f.FadeTransition),
            ),
          );
          final pulses = fades
              .map((fade) => fade.opacity)
              .where((opacity) => opacity.isAnimating)
              .toList();
          final animate = !reduced && i < 3;
          expect(pulses, hasLength(animate ? 1 : 0));
          if (animate) {
            final opacity = pulses.single;
            final before = opacity.value;
            await tester.pump(const Duration(milliseconds: 100));
            expect(opacity.value, lessThan(before));
            expect(opacity.value, inInclusiveRange(.5, 1.0));
          }
        }
      }
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: const Center(
            child: SizedBox(
              width: 172,
              child: ArcaneSkeletonCard(lines: 2, animate: false),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('separators wrap captions and expose a single name', (
    tester,
  ) async {
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: Center(
          child: SizedBox(
            width: 134,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ArcaneSeparator.withLabel(
                  label: 'Review assignment',
                  dashed: true,
                ),
                const ArcaneSeparator.vertical(
                  height: 42,
                  margin: 4,
                  variant: SeparatorVariant.bold,
                  decorative: false,
                ),
                ArcaneSeparator.withIcon(icon: ArcaneIcon.calendarDays()),
                const ArcaneSeparator.subtle(),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Review assignment'), findsOneWidget);
    expect(find.bySemanticsLabel('calendar days'), findsOneWidget);
    expect(
      tester.getSize(find.bySemanticsLabel('Vertical separator')),
      const f.Size(10, 42),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('avatar groups honor direction, bounded overlap and overflow', (
    tester,
  ) async {
    for (final direction in AvatarGroupDirection.values) {
      final group = ArcaneAvatarGroup(
        avatars: const [
          ArcaneAvatar(initials: 'A', size: AvatarSize.xs),
          ArcaneAvatar(initials: 'B', size: AvatarSize.lg),
          ArcaneAvatar(initials: 'C'),
        ],
        direction: direction,
        maxVisible: 2,
        overlap: 90,
      );
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: Center(child: SizedBox(width: 48, height: 48, child: group)),
        ),
      );
      await tester.pumpAndSettle();
      double axis(String label) {
        final center = tester.getCenter(find.text(label));
        return group.horizontal ? center.dx : center.dy;
      }

      expect(axis('B') - axis('A'), closeTo(group.reverse ? -22 : 22, .1));
      expect(axis('+1') - axis('B'), closeTo(group.reverse ? -23.2 : 23.2, .1));
      expect(find.bySemanticsLabel('1 more person'), findsOneWidget);
      final scroll = tester.state<f.ScrollableState>(find.byType(f.Scrollable));
      expect(scroll.position.maxScrollExtent, greaterThan(0));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('avatar actions stay distinct, labeled and keyboard accessible', (
    tester,
  ) async {
    final taps = <String>[];
    Future<void> render(bool locked) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: Center(
            child: SizedBox(
              width: 120,
              child: ArcaneFieldSet(
                disabled: locked,
                children: [
                  ArcaneAvatarGroup(
                    avatars: [
                      ArcaneAvatar(
                        initials: 'A',
                        label: 'Assign Alex',
                        badge: const ArcaneAvatarBadge.online(),
                        onTap: () => taps.add('A'),
                      ),
                      ArcaneAvatar(
                        initials: 'B',
                        label: 'Bess',
                        badge: const ArcaneAvatarBadge.count(
                          13,
                          position: AvatarBadgePosition.topLeft,
                        ),
                        onTap: () => taps.add('B'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await render(false);
    final actions = find.byType(f.TextButton);
    expect(actions, findsNWidgets(2));
    expect(find.bySemanticsLabel('Assign Alex, Online'), findsOneWidget);
    expect(find.bySemanticsLabel('Bess, 13'), findsOneWidget);
    final first = tester.getRect(actions.first);
    expect(first.shortestSide, greaterThanOrEqualTo(48));
    expect(first.overlaps(tester.getRect(actions.last)), isFalse);
    expect(
      tester.getCenter(find.text('13')).dx,
      lessThan(tester.getCenter(find.text('B')).dx),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.tap(actions.last);
    await tester.pumpAndSettle();
    expect(taps, ['A', 'B']);
    await render(true);
    expect(tester.widget<f.TextButton>(actions.first).onPressed, isNull);
    await tester.tap(actions.first, warnIfMissed: false);
    expect(taps, ['A', 'B']);
  });

  testWidgets('avatar pulse follows reduced motion and disposes its ticker', (
    tester,
  ) async {
    for (final paused in [false, true]) {
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: Theme(
            data: ArcaneTheme.shadcn.preferences(reduceMotion: paused),
            child: const Center(child: ArcaneAvatarBadge.online(pulse: true)),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final badge = find.bySemanticsLabel('Online');
      expect(tester.getSize(badge), const f.Size.square(12));
      expect(
        find.descendant(of: badge, matching: find.byType(f.ScaleTransition)),
        paused ? findsNothing : findsOneWidget,
      );
    }
    await tester.pumpAndSettle();
  });

  testWidgets(
    'avatar swaps failed and decoded memory images without stale frames',
    (tester) async {
      final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      );
      for (final valid in [false, true, false]) {
        await tester.pumpWidget(
          ArcaneApp(
            services: memoryServices(),
            child: Center(
              child: ArcaneAvatar(
                initials: 'MC',
                label: 'Mira',
                imageBytes: valid ? png : Uint8List.fromList([1, 2, 3]),
              ),
            ),
          ),
        );
        for (var i = 0; i < 30; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump();
          if (valid && find.text('MC').evaluate().isEmpty) break;
        }
        expect(find.text('MC'), valid ? findsNothing : findsOneWidget);
        expect(find.bySemanticsLabel('Mira'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('key combinations wrap and spinners respect motion settings', (
    tester,
  ) async {
    Future<void> render(bool paused) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: Theme(
            data: ArcaneTheme.shadcn.preferences(reduceMotion: paused),
            child: Center(
              child: SizedBox(
                width: 110,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ArcaneKbd.shortcut(
                      'Control + Shift + P',
                      size: ComponentSize.lg,
                    ),
                    const ArcaneSpinner(
                      label: 'Saving draft',
                      size: 32,
                      color: Color(0xffff0000),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await render(false);
    final ring = find.byType(f.CircularProgressIndicator);
    expect(tester.getSize(ring), const f.Size.square(32));
    expect(tester.widget<f.CircularProgressIndicator>(ring).value, isNull);
    expect(
      tester.widget<f.CircularProgressIndicator>(ring).color,
      const f.Color(0xffff0000),
    );
    expect(
      tester.getTopLeft(find.text('P')).dy,
      greaterThan(tester.getTopLeft(find.text('Control')).dy),
    );
    expect(find.bySemanticsLabel('Control + Shift + P'), findsOneWidget);
    await render(true);
    await tester.pumpAndSettle();
    expect(tester.widget<f.CircularProgressIndicator>(ring).value, isNotNull);
    expect(find.bySemanticsLabel('Saving draft'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Saving draft')).value,
      isEmpty,
    );
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('every stopped scene matches the shared grid after switching', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const f.Size(2400, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = AsciiFieldController();
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: SceneProbe(controller)),
    );
    await tester.pumpAndSettle();
    for (final effect in AsciiEffect.values) {
      expect(find.bySemanticsLabel(effect.name), findsOneWidget);
      expect(
        controller.capture().split('\n'),
        hasLength(56),
        reason: effect.name,
      );
      expect(
        controller.capture(),
        SceneProbe.expected(effect),
        reason: effect.name,
      );
      await tester.tap(find.text('Advance'));
      await tester.pumpAndSettle();
    }
    expect(controller.capture(), SceneProbe.expected(AsciiEffect.values.first));
  });

  testWidgets(
    'pointer opens a branch after keyboard navigation and disabling closes it',
    (tester) async {
      late f.StateSetter update;
      var locked = false;
      await tester.pumpWidget(
        f.StatefulBuilder(
          builder: (context, set) {
            update = set;
            return ArcaneApp(
              services: memoryServices(),
              child: Center(
                child: ArcaneDropdownMenu(
                  trigger: Button(label: 'Options', disabled: locked),
                  items: [
                    MenuItemAction(label: 'Details', onSelect: () {}),
                    MenuItemSubmenu(
                      label: 'Layout',
                      children: [
                        MenuItemAction(label: 'Grid', onSelect: () {}),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();
      final trigger = tester
          .widget<f.FilledButton>(find.byType(f.FilledButton))
          .focusNode!;
      trigger.requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(f.Focus.of(tester.element(find.text('Details'))).hasFocus, isTrue);
      await tester.tap(find.text('Layout'), kind: ui.PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      expect(find.text('Grid'), findsOneWidget);
      update(() => locked = true);
      await tester.pumpAndSettle();
      expect(find.text('Grid'), findsNothing);
      expect(find.text('Details'), findsNothing);
      await tester.tap(find.text('Options'));
      await tester.pumpAndSettle();
      expect(find.text('Details'), findsNothing);
    },
  );

  testWidgets('menu keyboard navigation, persistent choices and focus return', (
    tester,
  ) async {
    final changes = <String>[];
    var checked = false;
    var selected = 'a';
    await tester.pumpWidget(
      f.StatefulBuilder(
        builder: (context, update) => ArcaneApp(
          services: memoryServices(),
          child: Center(
            child: ArcaneDropdownMenu(
              trigger: Button.outline(
                label: 'Actions',
                icon: ArcaneIcon.layers(),
              ),
              keepOpenOnAction: true,
              items: [
                const MenuItemLabel(label: 'Tasks'),
                MenuItemCheckbox(
                  label: 'Pin',
                  checked: checked,
                  onChanged: (v) => update(() {
                    checked = v;
                    changes.add('pin $v');
                  }),
                ),
                MenuItemAction(
                  label: 'Disabled',
                  disabled: true,
                  onSelect: () => changes.add('error'),
                ),
                const MenuItemSeparator(),
                MenuItemSubmenu(
                  label: 'Frequency',
                  children: [
                    for (final option in ['a', 'b', 'c'])
                      MenuItemRadio(
                        label: 'Frequency $option',
                        group: 'schedule',
                        value: option,
                        selected: selected == option,
                        disabled: option == 'b',
                        onChanged: (v) => update(() {
                          selected = v;
                          changes.add(v);
                        }),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final trigger = tester
        .widget<f.FilledButton>(find.byType(f.FilledButton))
        .focusNode!;
    trigger.requestFocus();
    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    void focused(String text) => expect(
      f.Focus.of(tester.element(find.text(text))).hasFocus,
      isTrue,
      reason: text,
    );
    await tester.pumpAndSettle();
    await press(LogicalKeyboardKey.arrowDown);
    focused('Pin');
    await press(LogicalKeyboardKey.enter);
    expect(checked, isTrue);
    expect(find.text('Pin'), findsOneWidget);
    await press(LogicalKeyboardKey.arrowDown);
    focused('Frequency');
    await press(LogicalKeyboardKey.arrowRight);
    focused('Frequency a');
    await press(LogicalKeyboardKey.arrowDown);
    focused('Frequency c');
    await press(LogicalKeyboardKey.enter);
    expect(selected, 'c');
    expect(changes, ['pin true', 'c']);
    await press(LogicalKeyboardKey.escape);
    expect(find.text('Frequency a'), findsNothing);
    focused('Frequency');
    await press(LogicalKeyboardKey.escape);
    expect(find.text('Pin'), findsNothing);
    expect(trigger.hasFocus, isTrue);
    await press(LogicalKeyboardKey.arrowUp);
    focused('Frequency');
    await tester.tapAt(const f.Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Pin'), findsNothing);
  });

  testWidgets('menu clamps width and fits long labels at 320 with large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const f.Size(320, 540);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    var count = 0;
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: Center(
          child: ArcaneDropdownMenu(
            trigger: const Button.outline(label: 'Actions'),
            width: 420,
            initiallyOpen: true,
            items: [
              const MenuItemLabel(label: 'Review'),
              MenuItemAction(
                label: 'Show project details',
                description: 'Display the full project summary',
                shortcut: 'Control + Shift + Enter',
                icon: ArcaneIcon.layers(),
                onSelect: () => count++,
              ),
              MenuItemSubmenu(
                label: 'More choices',
                children: [
                  MenuItemAction(
                    label: 'Schedule additional reviews',
                    onSelect: () => count++,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Show project details'), findsOneWidget);
    await tester.ensureVisible(find.text('More choices'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('More choices'));
    await tester.pumpAndSettle();
    final nested = find.text('Schedule additional reviews');
    expect(tester.getRect(nested).right, lessThanOrEqualTo(320));
    await tester.tap(nested);
    await tester.pumpAndSettle();
    expect(count, 1);
    expect(find.text('More choices'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'fields preserve focused selection and announce validation across widths',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const f.Size(760, 600);
      addTearDown(tester.view.reset);
      const field = ArcaneFormField(
        orientation: FieldOrientation.responsive,
        children: [
          ArcaneFieldLabel('Review name', required: true),
          ArcaneFieldContent(
            children: [
              TextInput(),
              ArcaneFieldDescription('Up to forty characters'),
              ArcaneFieldError.list(['Short', 'Short', 'Empty']),
            ],
          ),
        ],
      );
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: const SingleChildScrollView(child: field),
        ),
      );
      await tester.pumpAndSettle();
      final input = find.byType(f.TextField);
      final label = find.text('Review name');
      expect(
        tester.getTopLeft(input).dx,
        greaterThan(tester.getTopLeft(label).dx),
      );
      await tester.tap(label);
      await tester.pumpAndSettle();
      final node = tester.widget<f.TextField>(input).focusNode!;
      expect(node.hasFocus, isTrue);
      final controller = tester.widget<f.TextField>(input).controller!;
      await tester.enterText(input, 'Draft title');
      controller.selection = const f.TextSelection(
        baseOffset: 1,
        extentOffset: 4,
      );
      await tester.pumpAndSettle();
      tester.view.physicalSize = const f.Size(320, 600);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(input).dy,
        greaterThan(tester.getTopLeft(label).dy),
      );
      expect(tester.widget<f.TextField>(input).controller, same(controller));
      expect(controller.selection.textInside(controller.text), 'raf');
      expect(node.hasFocus, isTrue);
      final semantics = tester.getSemantics(input).getSemanticsData();
      expect(semantics.label, contains('Review name'));
      expect(semantics.hint, contains('Up to forty characters'));
      expect(semantics.validationResult, ui.SemanticsValidationResult.invalid);
      expect(find.text('Short\nEmpty'), findsOneWidget);
    },
  );

  testWidgets('nested fieldsets preserve a draft and restore keyboard access', (
    tester,
  ) async {
    var actions = 0;
    final services = memoryServices();
    Future<void> mount(bool disabled) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: ArcaneFieldSet(
            disabled: disabled,
            children: [
              const ArcaneFieldLegend('Contacts'),
              ArcaneFieldSet(
                children: [
                  const ArcaneFieldLegend(
                    'Preferred contact',
                    variant: FieldLegendVariant.label,
                  ),
                  const ArcaneFormField(
                    children: [ArcaneFieldLabel('Email'), TextInput()],
                  ),
                  const ArcaneFieldSeparator(text: 'or'),
                  Checkbox(
                    label: 'Use phone',
                    value: false,
                    onChanged: (_) => actions++,
                  ),
                  Button(label: 'Apply', onPressed: () => actions++),
                ],
              ),
              const ArcaneFieldSet(
                disabled: true,
                children: [TextInput(label: 'Account')],
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await mount(false);
    final input = find.byType(f.TextField).first;
    final apply = find.byType(f.FilledButton);
    await tester.enterText(input, 'draft@example.com');
    final controller = tester.widget<f.TextField>(input).controller!;
    final focus = tester.widget<f.TextField>(input).focusNode!;
    expect(focus.hasFocus, isTrue);
    await mount(true);
    expect(find.bySemanticsLabel('Contacts'), findsOneWidget);
    expect(find.bySemanticsLabel('Preferred contact'), findsOneWidget);
    expect(tester.widget<f.TextField>(input).enabled, isFalse);
    expect(focus.hasFocus, isFalse);
    expect(focus.canRequestFocus, isFalse);
    expect(tester.widget<f.FilledButton>(apply).onPressed, isNull);
    expect(
      tester
          .widget<f.CheckboxListTile>(find.byType(f.CheckboxListTile))
          .onChanged,
      isNull,
    );
    await tester.tap(apply, warnIfMissed: false);
    expect(actions, 0);
    await mount(false);
    expect(tester.widget<f.TextField>(input).controller, same(controller));
    expect(controller.text, 'draft@example.com');
    expect(focus.canRequestFocus, isTrue);
    expect(
      tester.widget<f.TextField>(find.byType(f.TextField).last).enabled,
      isFalse,
    );
    await tester.tap(apply);
    expect(actions, 1);
  });

  testWidgets('a disabled field prevents input and selection', (tester) async {
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: ArcaneFieldGroup(
          children: [
            const ArcaneFormField(
              disabled: true,
              children: [ArcaneFieldLabel('Name'), TextArea()],
            ),
            ArcaneFormField(
              disabled: true,
              children: [
                const ArcaneFieldLabel('Choice'),
                ArcaneSelect(
                  fullWidth: true,
                  onChanged: (_) {},
                  options: const [
                    ArcaneSelectOption(label: 'Low', value: 'low'),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<f.TextField>(find.byType(f.TextField)).enabled,
      isFalse,
    );
    expect(
      tester
          .widget<f.DropdownButton<String>>(
            find.byType(f.DropdownButton<String>),
          )
          .onChanged,
      isNull,
    );
  });

  testWidgets(
    'alert actions, dismissal and changes are independent of other fields',
    (tester) async {
      int actions = 0, dismissed = 0;
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneAlert.error(
            title: 'Sync failed',
            message: 'Try again',
            variant: AlertStyle.solid,
            dismissible: true,
            onDismiss: () => dismissed++,
            action: Button(label: 'Retry', onPressed: () => actions++),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(actions, 1);
      expect(dismissed, 0);
      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(dismissed, 1);
      expect(find.text('Sync failed'), findsNothing);
    },
  );

  testWidgets(
    'tab keys skip disabled tabs, wrap and expose the selected panel',
    (tester) async {
      final changes = <int>[];
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneTabs(
            label: 'Details',
            onChanged: changes.add,
            tabs: const [
              ArcaneTabItem(label: 'First', content: Text('First panel')),
              ArcaneTabItem(
                label: 'Later',
                disabled: true,
                content: Text('Hidden'),
              ),
              ArcaneTabItem(label: 'Last', content: Text('Last panel')),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final first = tester.widget<f.OutlinedButton>(
        find.byType(f.OutlinedButton).first,
      );
      final last = tester.widget<f.OutlinedButton>(
        find.byType(f.OutlinedButton).last,
      );
      expect(first.focusNode!.hasFocus, isTrue);
      for (final key in [
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.end,
        LogicalKeyboardKey.home,
        LogicalKeyboardKey.arrowLeft,
      ]) {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        expect(find.text('Hidden'), findsNothing);
      }
      expect(last.focusNode!.hasFocus, isTrue);
      expect(changes, [2, 0, 2, 0, 2]);
      expect(find.text('Last panel'), findsOneWidget);
      expect(tester.getSemantics(find.text('Last')).role, ui.SemanticsRole.tab);
    },
  );

  testWidgets('document targets reveal the requested section', (tester) async {
    final targets = ScrollTargetController();
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: ScrollTargets(
          controller: targets,
          child: const Center(
            child: ArcaneScrollArea.vertical(
              height: 160,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScrollTarget(id: 'start', child: Text('Introduction')),
                  SizedBox(height: 420),
                  ScrollTarget(id: 'end', child: Text('References')),
                  SizedBox(height: 180),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final start = find.text('Introduction');
    final end = find.text('References');
    final scroll = f.Scrollable.of(tester.element(start)).position;
    expect(start.hitTestable(), findsOneWidget);
    expect(end.hitTestable(), findsNothing);
    targets.reveal('end');
    await tester.pumpAndSettle();
    expect(scroll.pixels, greaterThan(400));
    expect(end.hitTestable(), findsOneWidget);
    expect(start.hitTestable(), findsNothing);
    targets.reveal('start');
    await tester.pumpAndSettle();
    expect(scroll.pixels, 0);
    expect(start.hitTestable(), findsOneWidget);
  });

  testWidgets(
    'both scroll axes have independent positions and retain them on rebuild',
    (tester) async {
      Future<void> show(ScrollbarVisibility bars) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: memoryServices(),
            child: Center(
              child: ArcaneScrollArea(
                direction: ScrollDirection.both,
                scrollbar: bars,
                scrollbarStyle: ScrollbarStyle.custom,
                scrollbarSize: 9,
                width: 180,
                height: 152,
                label: 'Schedule',
                child: const SizedBox(
                  width: 850,
                  height: 700,
                  child: Text('Start'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(ScrollbarVisibility.always);
      final scrolls = find.byType(f.SingleChildScrollView);
      expect(scrolls, findsNWidgets(2));
      for (final axis in Axis.values) {
        final widget = tester
            .widgetList<f.SingleChildScrollView>(scrolls)
            .firstWhere((w) => w.scrollDirection.name == axis.name);
        final controller = widget.controller!;
        expect(controller.position.maxScrollExtent, greaterThan(400));
        controller.jumpTo(axis == Axis.horizontal ? 81 : 102);
      }
      await tester.pumpAndSettle();
      await show(ScrollbarVisibility.hidden);
      expect(find.byType(f.RawScrollbar), findsNothing);
      expect(
        tester
            .widgetList<f.SingleChildScrollView>(scrolls)
            .map((w) => w.controller!.offset),
        [102, 81],
      );
    },
  );

  testWidgets(
    'a single radio uses onSelected first and exposes disabled state',
    (tester) async {
      var called = 0;
      Future<void> show(bool disabled) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: memoryServices(),
            child: ArcaneRadio(
              selected: false,
              disabled: disabled,
              label: 'Primary choice',
              onTap: () => called += 10,
              onSelected: () => called++,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Primary choice'));
        await tester.pumpAndSettle();
      }

      await show(false);
      await show(true);
      expect(called, 1);
    },
  );
  testWidgets('wrap reverses only its main axis and flex uses the named gap', (
    tester,
  ) async {
    for (final direction in Axis.values) {
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: Row(
            spacing: 3,
            gapSize: Gap.lg,
            children: [
              const Flexible(
                flex: 0,
                child: SizedBox(width: 20, height: 20, child: Text('A')),
              ),
              Flexible(
                fit: FlexFit.tight,
                child: Container(
                  height: 120,
                  alignment: Alignment.bottomLeft,
                  color: const Color(0x80112233),
                  child: Wrap(
                    direction: direction,
                    reverse: true,
                    alignment: WrapAlignment.spaceAround,
                    runAlignment: WrapAlignment.spaceEvenly,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    children: const [Text('One'), Text('Two')],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      final one = tester.getCenter(find.text('One'));
      final two = tester.getCenter(find.text('Two'));
      expect(
        direction == Axis.horizontal ? one.dx : one.dy,
        greaterThan(direction == Axis.horizontal ? two.dx : two.dy),
      );
      final box = find.byWidgetPredicate(
        (w) => w is f.Container && w.color == const f.Color(0x80112233),
      );
      expect(tester.getTopLeft(box).dx, 44);
      expect(tester.getTopRight(box).dx, 800);
      final wrap = tester.widget<f.Wrap>(find.byType(f.Wrap));
      expect(wrap.alignment, f.WrapAlignment.spaceAround);
      expect(wrap.runAlignment, f.WrapAlignment.spaceEvenly);
      expect(wrap.crossAxisAlignment, f.WrapCrossAlignment.end);
    }
  });
  testWidgets(
    'native range controls and reduced-motion progress are accessible',
    (tester) async {
      final pairs = <(double, double)>[];
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: Theme(
            data: ArcaneTheme.shadcn.preferences(reduceMotion: true),
            child: Column(
              children: [
                ArcaneSlider.range(
                  label: 'Hours',
                  minValue: 2,
                  maxValue: 6,
                  max: 10,
                  step: 1,
                  onRangeChanged: (a, b) => pairs.add((a, b)),
                ),
                const ArcaneSlider.success(
                  label: 'Value',
                  value: 10,
                  step: 5,
                  disabled: true,
                ),
                const ArcaneProgressBar(
                  label: 'Loading',
                  value: 0,
                  indeterminate: true,
                  showValue: true,
                ),
                const ArcaneCircularProgress(label: 'Quota', value: .75),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final range = tester.widget<f.RangeSlider>(find.byType(f.RangeSlider));
      expect(range.divisions, 10);
      range.onChanged!(const f.RangeValues(3, 7));
      expect(pairs, [(3, 7)]);
      expect(tester.widget<f.Slider>(find.byType(f.Slider)).onChanged, isNull);
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      expect(find.text('0%'), findsNothing);
      expect(find.text('75%'), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
    },
  );

  testWidgets('radio keys skip disabled choices and preserve typed values', (
    tester,
  ) async {
    int value = 4;
    final selections = <int>[];
    await tester.pumpWidget(
      f.StatefulBuilder(
        builder: (_, change) => ArcaneApp(
          services: memoryServices(),
          child: ArcaneRadioGroup<int>(
            value: value,
            label: 'Schedule',
            layout: RadioGroupLayout.horizontal,
            options: const [
              RadioOption(value: 4, label: 'First'),
              RadioOption(value: 8, label: 'Second', disabled: true),
              RadioOption(value: 12, label: 'Third'),
            ],
            onChanged: (next) => change(() {
              value = next;
              selections.add(next);
            }),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(value, 12);
    await tester.tap(find.text('Second'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('First'));
    await tester.pumpAndSettle();
    expect(selections, [12, 4]);
  });

  testWidgets(
    'a calendar range survives month changes and respects day limits',
    (tester) async {
      final ranges = <DateRange>[];
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: SingleChildScrollView(
            child: ArcaneCalendar(
              mode: CalendarMode.range,
              month: DateTime(2026, 12),
              firstDayOfWeek: 1,
              showWeekNumbers: true,
              showToday: false,
              minDate: DateTime(2026, 12, 31, 18),
              maxDate: DateTime(2027, 1, 7),
              disabledDates: (d) => d.day == 1,
              onRangeSelect: ranges.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Wk'), findsOneWidget);
      expect(find.text('Today'), findsNothing);
      Future<void> press(String label) async {
        final target = find.descendant(
          of: find.byType(f.FilledButton),
          matching: find.text(label),
        );
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await press('30');
      await press('31');
      await press('Next');
      await press('1');
      await press('8');
      expect(ranges, isEmpty);
      await press('7');
      expect(ranges.single.start, DateTime(2026, 12, 31));
      expect(ranges.single.end, DateTime(2027, 1, 7));
    },
  );

  testWidgets('button icons preserve placement and accessible names', (
    tester,
  ) async {
    final arrow = ArcaneIcon.arrowRight(size: IconSize.sm);
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: Column(
          children: [
            Button(
              label: 'Continue',
              onPressed: () {},
              icon: arrow,
              iconPosition: ButtonIconPosition.trailing,
            ),
            Button(
              icon: ArcaneIcon.save(),
              semanticLabel: 'Save note',
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final mark = find.text(arrow.character);
    expect(
      tester.getCenter(mark).dx,
      greaterThan(tester.getCenter(find.text('Continue')).dx),
    );
    expect(
      tester.widget<f.Text>(mark).style!.fontFamily,
      'packages/arcane_ui_flutter/ArcaneLucide',
    );
    expect(find.bySemanticsLabel('Save note'), findsOneWidget);
    expect(find.bySemanticsLabel('Continue'), findsOneWidget);
  });

  testWidgets('typed and multiline controls use the native editor', (
    tester,
  ) async {
    final changes = <String>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: Column(
          children: [
            const TextInput(label: 'Contact', type: TextInputType.email),
            const TextInput(label: 'Password', type: TextInputType.password),
            TextArea(rows: 3, label: 'Review', onChanged: changes.add),
          ],
        ),
      ),
    );
    final fields = find.byType(f.TextField);
    expect(
      tester.widget<f.TextField>(fields.first).keyboardType,
      f.TextInputType.emailAddress,
    );
    expect(tester.widget<f.TextField>(fields.at(1)).obscureText, isTrue);
    expect(tester.widget<f.TextField>(fields.last).maxLines, 3);
    await tester.enterText(fields.last, 'One\nTwo');
    expect(changes.last, 'One\nTwo');
  });

  testWidgets('capture follows the painted field and detaches on disposal', (
    tester,
  ) async {
    final controller = AsciiFieldController();
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: AsciiNebula(
          controller: controller,
          speed: 0,
          child: const Text('Overlay'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.capture().trim(), isNotEmpty);
    expect(controller.capture(), isNot(contains('Overlay')));
    expect(find.text('Overlay'), findsOneWidget);
    final before = controller.capture();
    final center = tester.getCenter(find.text('Overlay'));
    final finger = await tester.startGesture(center + const f.Offset(120, 0));
    await tester.pump();
    expect(controller.capture(), isNot(before));
    await finger.cancel();
    await tester.pump();
    expect(controller.capture(), before);
    await tester.pumpWidget(const f.SizedBox.shrink());
    expect(controller.capture(), isEmpty);
  });
  testWidgets('signal runs only in the intersection of nested viewports', (
    tester,
  ) async {
    var samples = 0;
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: SingleChildScrollView(
          child: Column(
            children: [
              ArcaneScrollArea.vertical(
                height: 180,
                child: Column(
                  children: [
                    const SizedBox(height: 260),
                    AsciiSignal(
                      label: 'Clipped signal',
                      sample: (_) {
                        samples++;
                        return .4;
                      },
                    ),
                    const SizedBox(height: 300),
                  ],
                ),
              ),
              const SizedBox(height: 1200),
            ],
          ),
        ),
      ),
    );
    final inner = f.Scrollable.of(tester.element(find.text('Clipped signal')));
    final outer = f.Scrollable.of(inner.context);
    Future<void> advance() async {
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
    }

    await advance();
    expect(samples, 1, reason: 'The inner viewport clips the chart');
    inner.position.jumpTo(260);
    await advance();
    expect(samples, greaterThan(1));
    outer.position.jumpTo(400);
    await advance();
    final paused = samples;
    await advance();
    expect(samples, paused, reason: 'The outer viewport hides the entire pane');
    outer.position.jumpTo(0);
    await advance();
    expect(samples, greaterThan(paused));
    await tester.pumpWidget(const f.SizedBox.shrink());
  });

  testWidgets('signal pauses offscreen and resumes with bounded history', (
    tester,
  ) async {
    int samples = 0;
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 1200),
              AsciiSignal(
                label: 'Signal',
                sample: (_) {
                  samples++;
                  return .5;
                },
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(samples, 1);
    await tester.ensureVisible(find.text('Signal'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(samples, greaterThan(1));
    await tester.pumpWidget(const f.SizedBox.shrink());
  });

  testWidgets(
    'keyboard opens a modal, cycles within it and returns to its trigger',
    (tester) async {
      await tester.pumpWidget(
        ArcaneApp(services: memoryServices(), child: const Showcase()),
      );
      await tester.pumpAndSettle();
      final trigger = f.Focus.of(tester.element(find.text('Add task')));
      trigger.requestFocus();
      await tester.pumpAndSettle();
      expect(trigger.hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('New task'), findsOneWidget);
      final panel = f.FocusScope.of(tester.element(find.text('Save task')));
      for (var i = 0; i < 6; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(panel.hasFocus, isTrue);
        expect(trigger.hasFocus, isFalse);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('New task'), findsNothing);
      expect(trigger.hasPrimaryFocus, isTrue);
    },
  );

  testWidgets('interactive targets have labels and touchable bounds', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const f.Size(375, 3600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: const Showcase()),
    );
    await tester.pumpAndSettle();
    for (final screen in ['Dashboard', 'Gallery', 'Ascii']) {
      await tester.tap(find.text(screen));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      for (final guideline in [
        labeledTapTargetGuideline,
        iOSTapTargetGuideline,
        androidTapTargetGuideline,
      ]) {
        await expectLater(tester, meetsGuideline(guideline), reason: screen);
      }
    }
    await tester.pumpWidget(const f.SizedBox.shrink());
  });
  testWidgets(
    'paused Ascii paints colored cells and respects palette changes',
    (tester) async {
      final key = f.GlobalKey();
      Future<int> render(AsciiPalette palette) async {
        await tester.pumpWidget(
          f.RepaintBoundary(
            key: key,
            child: ArcaneApp(
              services: memoryServices(),
              child: Theme(
                data: ArcaneTheme.shadcn,
                child: AsciiField(
                  speed: 0,
                  height: 240,
                  effect: AsciiEffect.aurora,
                  palette: palette,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final boundary =
            key.currentContext!.findRenderObject()!
                as rendering.RenderRepaintBoundary;
        final pixels = await tester.runAsync(() async {
          final image = await boundary.toImage();
          try {
            return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!
                .buffer
                .asUint8List();
          } finally {
            image.dispose();
          }
        });
        expect(pixels, isNotNull);
        final data = pixels!;
        int colored = 0;
        for (int i = 0; i < data.length; i += 4) {
          if ((data[i] - data[i + 2]).abs() > 42 ||
              (data[i] - data[i + 1]).abs() > 42) {
            colored++;
          }
        }
        return colored;
      }

      final colored = await render(AsciiPalette.deepSpace);
      expect(colored, greaterThan(100));
      expect(await render(AsciiPalette.phosphorDark), isNot(colored));
    },
  );
}
