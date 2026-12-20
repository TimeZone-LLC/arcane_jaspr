@TestOn('browser')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:arcane_app/app.dart';
import 'package:arcane_app/cover.dart';
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:arcane_ui_test/arcane_ui_test.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' as jaspr;
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

// Ctrl-click opens a real tab on Linux, which can suspend the test runner.
// Observe the app's decision at the end of bubbling, then cancel only the
// browser action. Playwright exercises the actual new tab in hydration.cjs.
void expectModifiedLink(web.Element link) {
  bool? intercepted;
  final observe = ((web.Event event) {
    intercepted = event.defaultPrevented;
    event.preventDefault();
  }).toJS;
  web.window.addEventListener('click', observe);
  try {
    link.dispatchEvent(
      web.MouseEvent(
        'click',
        web.MouseEventInit(ctrlKey: true, bubbles: true, cancelable: true),
      ),
    );
  } finally {
    web.window.removeEventListener('click', observe);
  }
  expect(intercepted, isFalse);
}

Future<void> chooseOption(web.HTMLButtonElement trigger, String value) async {
  trigger.scrollIntoView();
  trigger.click();
  await pumpEventQueue();
  expect(trigger.getAttribute('aria-expanded'), 'true', reason: trigger.id);
  final option =
      web.document.querySelector(
            '[data-select-popup] [role="option"][value="$value"]',
          )!
          as web.HTMLButtonElement;
  option.click();
  await pumpEventQueue();
}

class BrowserDriver implements Driver {
  web.HTMLButtonElement button(String label) {
    final buttons = web.document.querySelectorAll('button');
    web.HTMLButtonElement? target;
    for (var i = 0; i < buttons.length; i++) {
      final button = buttons.item(i)! as web.HTMLButtonElement;
      if (button.getAttribute('aria-label') == label ||
          button.textContent == label) {
        target = button;
        break;
      }
      // Disclosure buttons can append an icon. Prefer an exact match
      // elsewhere in the page, such as "Jump to" after "Jump to page".
      if (button.hasAttribute('aria-expanded') &&
          button.textContent?.startsWith(label) == true) {
        target ??= button;
      }
    }
    if (target == null) fail('Missing button $label');
    return target;
  }

  @override
  Future<void> press(String label) async {
    final target = button(label);
    target.scrollIntoView();
    target.click();
    await pumpEventQueue();
  }

  @override
  Future<void> edit(String label, String value) async {
    final field =
        web.document.querySelector(
              label == 'Find reviewer' || label == 'Search commands'
                  ? 'dialog input[type=search]'
                  : 'input[name=project]',
            )!
            as web.HTMLInputElement;
    field.value = value;
    field.dispatchEvent(web.InputEvent('input'));
    await pumpEventQueue();
  }

  @override
  Future<void> expectText(String value) async =>
      expect(web.document.body!.textContent, contains(value));
}

class _Reorder extends StatefulWidget {
  final List<String> log;
  const _Reorder(this.log);
  @override
  State<_Reorder> createState() => _ReorderState();
}

class _ReorderState extends State<_Reorder> {
  var ids = ['A', 'B'];
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Button(label: 'Swap', onPressed: () => setState(() => ids = ['B', 'A'])),
      Button(label: 'Remove', onPressed: () => setState(() => ids = ['B'])),
      probeTree(
        ids,
        widget.log,
        ids.first == 'A' ? ArcaneTheme.shadcn : ArcaneTheme.ascii,
      ),
    ],
  );
}

class _PersistentMenu extends StatefulWidget {
  final List<String> log;
  const _PersistentMenu(this.log);

  @override
  State<_PersistentMenu> createState() => _PersistentState();
}

class _PersistentState extends State<_PersistentMenu> {
  var pinned = false;
  var mode = 'Grid';
  var visible = true;
  var locked = false;

  @override
  Widget build(BuildContext context) {
    final before = mode;
    if (!visible) return const Text('Done');
    return ArcaneFieldSet(
      disabled: locked,
      children: [
        ArcaneDropdownMenu(
          trigger: const Button(label: 'Actions'),
          id: 'actions',
          keepOpenOnAction: true,
          items: [
            MenuItemCheckbox(
              label: 'Pin',
              checked: pinned,
              onChanged: (value) => setState(() {
                pinned = value;
                widget.log.add('pin $value');
              }),
            ),
            MenuItemSubmenu(
              id: 'layout',
              label: 'Layout $mode',
              children: [
                for (final name in ['Grid', 'List'])
                  MenuItemRadio(
                    label: name,
                    group: 'Layout',
                    value: name,
                    selected: mode == name,
                    onChanged: (value) => setState(() {
                      mode = value;
                      widget.log.add('$before to $value');
                    }),
                  ),
              ],
            ),
            MenuItemAction(
              label: 'Lock',
              onSelect: () => setState(() => locked = true),
            ),
            MenuItemAction(
              label: 'Finish',
              onSelect: () => setState(() => visible = false),
            ),
          ],
        ),
      ],
    );
  }
}

class _Photo extends StatefulWidget {
  const _Photo();
  @override
  State<_Photo> createState() => _PhotoState();
}

class _PhotoState extends State<_Photo> {
  var valid = false;
  @override
  Widget build(BuildContext context) => ArcaneAvatar(
    initials: 'mc',
    label: 'Mira',
    badge: const ArcaneAvatarBadge.online(pulse: true),
    imageBytes: valid
        ? base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
          )
        : Uint8List.fromList([1, 2, 3]),
    onTap: () => setState(() => valid = !valid),
  );
}

class _Cover extends StatefulWidget {
  const _Cover();
  @override
  State<_Cover> createState() => _CoverState();
}

class _CoverState extends State<_Cover> {
  bool damaged = true;
  @override
  Widget build(BuildContext context) => Collection(
    children: [
      Button(
        label: 'Swap photo',
        onPressed: () => setState(() => damaged = !damaged),
      ),
      ArcaneGallery(
        ariaLabel: 'Cover',
        tiles: [
          ArcaneGalleryTile(
            media: damaged
                ? ArcaneGalleryMedia(
                    aspectRatio: 3,
                    src: 'data:image/png;base64,AA==',
                    alt: 'Unavailable',
                    thumbHash: reviewCover.thumbHash,
                  )
                : reviewCover,
          ),
        ],
      ),
    ],
  );
}

class _PanelDemo extends StatefulWidget {
  final bool trap, restore, conditional;
  const _PanelDemo({
    required this.trap,
    required this.restore,
    required this.conditional,
  });
  @override
  State<_PanelDemo> createState() => _PanelDemoState();
}

class _PanelDemoState extends State<_PanelDemo> {
  bool open = false;
  @override
  Widget build(BuildContext context) => Collection(
    children: [
      Button(label: 'Trigger', onPressed: () => setState(() => open = true)),
      Button(label: 'Outside', onPressed: () {}),
      if (!widget.conditional || open)
        ArcaneCommand(
          id: 'find',
          isOpen: open,
          onClose: () => setState(() => open = false),
          escapeCloses: false,
          focusTrap: widget.trap,
          restoreFocus: widget.restore,
          groups: const [],
        ),
    ],
  );
}

class _BrowserAccount implements AuthSource {
  @override
  AuthState get currentState => const AuthState();
  final updates = StreamController<AuthState>.broadcast(sync: true);
  @override
  Stream<AuthState> get authStateStream => updates.stream;
}

@JS('Object.getOwnPropertyDescriptor')
external JSObject? _descriptor(JSObject object, JSString name);

@JS('Object.defineProperty')
external void _define(JSObject object, JSString name, JSObject descriptor);

@JS('Reflect.deleteProperty')
external bool _remove(JSObject object, JSString name);

/// Override only the instance properties. Removing them restores Chromium's
/// original getters for the next test.
Future<void> Function(double, double, double) _viewport() {
  final view = web.window.visualViewport!;
  addTearDown(() {
    for (final name in ['height', 'offsetTop', 'scale']) {
      _remove(view, name.toJS);
    }
    view.dispatchEvent(web.Event('resize'));
  });
  return (double height, double top, double scale) async {
    for (final entry in {
      'height': height,
      'offsetTop': top,
      'scale': scale,
    }.entries) {
      _define(
        view,
        entry.key.toJS,
        {'value': entry.value, 'configurable': true}.jsify() as JSObject,
      );
    }
    view.dispatchEvent(web.Event('resize'));
    view.dispatchEvent(web.Event('scroll'));
    await pumpEventQueue();
  };
}

void main() {
  testClient(
    'prose table keeps column labels and interactive showcase controls',
    (tester) async {
      final taps = <String>[];
      ArcaneTheme theme(ButtonStyleId style) => ArcaneTheme(
        style.name,
        columns: ArcaneTheme.grid,
        colors: Palette.fromSeed(const ThemeSeed(primary: 0xff006b80)),
        controls: ControlConfig(buttonStyle: style),
      );
      final controls = [
        Theme(
          data: theme(ButtonStyleId.minimalism),
          child: MinimalismButton(
            familyTab: true,
            label: 'Serif',
            variant: ButtonVariant.secondary,
            onPressed: () => taps.add('Serif'),
          ),
        ),
        AsciiButton(
          label: 'Next',
          variant: ButtonVariant.secondary,
          appearance: AsciiAction.compactStep,
          onPressed: () => taps.add('Next'),
        ),
        AsciiSceneSelect(
          compact: true,
          ariaLabel: 'Scene',
          value: 'Sky',
          options: const [
            ArcaneSelectOption(label: 'Sky', value: 'Sky'),
            ArcaneSelectOption(label: 'Ocean', value: 'Ocean'),
          ],
          onChanged: (value) => taps.add(value),
        ),
      ];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: Theme(
            data: theme(ButtonStyleId.ascii),
            child: ProseTable(
              rows: [
                for (final cell in [const Text('Preview'), ...controls])
                  [Padding(padding: const EdgeInsets.all(4), child: cell)],
              ],
              fixedColumns: true,
              textStyle: const TextStyle(),
              line: const Color(0xff333333),
              builder: (_, _) =>
                  throw StateError('Use native HTML table layout'),
            ),
          ),
        ),
      );
      await pumpEventQueue();
      final table = web.document.querySelector('table[data-records=ascii]')!;
      expect(table.querySelector('th[scope=col]')!.textContent, 'Preview');
      expect(table.querySelectorAll('td[data-label=Preview]').length, 3);
      final family = BrowserDriver().button('Serif');
      final next = BrowserDriver().button('Next');
      final select =
          table.querySelector('[data-select-trigger][aria-label=Scene]')!
              as web.HTMLButtonElement;
      expect(family.getBoundingClientRect().height, 44);
      expect(web.window.getComputedStyle(next).fontSize, '14.4px');
      expect(web.window.getComputedStyle(select).fontSize, '13.6px');
      family.click();
      next.click();
      await chooseOption(select, 'Ocean');
      expect(taps, ['Serif', 'Next', 'Ocean']);
    },
  );

  testClient('ASCII search action stays compact and activates once', (
    tester,
  ) async {
    var presses = 0;
    final theme = ArcaneTheme(
      'Search',
      columns: ArcaneTheme.grid,
      colors: Palette.fromSeed(const ThemeSeed(primary: 0xff006b80)),
      controls: const ControlConfig(buttonStyle: ButtonStyleId.ascii),
    );
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: Theme(
          data: theme,
          child: ArcaneInputGroup(
            children: [
              const TextInput(placeholder: 'Search', fullWidth: true),
              Button.primary(label: 'Go', onPressed: () => presses++),
            ],
          ),
        ),
      ),
    );
    await pumpEventQueue();
    final button = BrowserDriver().button('Go');
    final style = web.window.getComputedStyle(button);
    expect(
      double.parse(style.paddingLeft.replaceAll('px', '')),
      closeTo(15.9, .1),
    );
    button.click();
    await pumpEventQueue();
    expect(presses, 1);
  });
  testClient(
    'catalogue checkboxes and switches reflect accepted changes only',
    (tester) async {
      final requests = <bool>[];
      tester.pumpComponent(
        ArcaneApp(services: memoryServices(), child: approvalFlags(requests)),
      );
      await pumpEventQueue();
      web.HTMLInputElement input(String id) =>
          web.document.getElementById(id)! as web.HTMLInputElement;
      final driver = BrowserDriver();
      for (final approved in [false, true]) {
        input('flag').click();
        input('edit').click();
        await pumpEventQueue();
        expect(input('flag').checked, approved);
        expect(input('edit').checked, !approved);
        await driver.press('Apply changes');
        expect(input('flag').checked, !approved);
        expect(input('edit').checked, approved);
      }
      expect(requests, [true, false, false, true]);
    },
  );
  testClient('catalogue choices wait for the parent to accept a request', (
    tester,
  ) async {
    final events = <String>[];
    tester.pumpComponent(
      ArcaneApp(services: memoryServices(), child: approvalOptions(events)),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    web.HTMLInputElement radio(String value) =>
        web.document.querySelector('input[type=radio][value="$value"]')!
            as web.HTMLInputElement;
    radio('true').click();
    radio('Team').click();
    await pumpEventQueue();
    expect(events, ['publish', 'Team']);
    expect(radio('true').checked, isFalse);
    expect(radio('Private').checked, isTrue);
    expect(radio('Team').checked, isFalse);
    await driver.press('Approve');
    expect(radio('Private').checked, isFalse);
    expect(radio('Team').checked, isTrue);
    await driver.press('Clear choice');
    expect(radio('Team').checked, isFalse);
    expect(radio('Private').checked, isFalse);
    await driver.press('Rate 4 out of 5');
    expect(
      driver.button('Rate 2 out of 5').getAttribute('aria-pressed'),
      'true',
    );
    expect(events, ['publish', 'Team', 'rated 4']);
  });

  testClient('catalogue card and pricing actions use their own callback', (
    tester,
  ) async {
    final events = <String>[];
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: Collection(
          children: [
            ArcaneStructuredCard(
              header: const Text('Work'),
              body: const Text('Draft'),
              footer: const Text('Ready'),
              onTap: () => events.add('draft'),
            ),
            IconCard(
              icon: ArcaneIcon.plus(),
              title: 'New album',
              onTap: () => events.add('new'),
            ),
            CtaCard(
              title: 'Review changes',
              ctaText: 'Review now',
              height: 0,
              onTap: () => events.add('review'),
            ),
            CardSection(
              titleText: 'Invoices',
              onPressed: () => events.add('invoices'),
            ),
            PricingGrid(
              tiers: const [
                PricingTier(
                  name: 'Standard',
                  price: 10,
                  description: 'Local storage',
                  features: ['One seat'],
                  ctaText: 'Choose standard',
                ),
                PricingTier(
                  name: 'Studio',
                  price: 20,
                  description: 'Shared storage',
                  features: ['Five seats'],
                  ctaText: 'Choose studio',
                ),
              ],
              onTierSelected: (tier) => events.add(tier.name),
            ),
            const TestimonialCard(
              quote: 'Easy to share',
              authorName: 'Ada',
              rating: 4,
            ),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    await driver.expectText('Five seats');
    await driver.expectText('Ada');
    await driver.expectText('Easy to share');
    await driver.press('WorkDraftReady');
    final buttons = web.document.querySelectorAll('button');
    final album = [
      for (var i = 0; i < buttons.length; i++)
        if (buttons.item(i)!.textContent!.contains('New album'))
          buttons.item(i)! as web.HTMLButtonElement,
    ].single;
    album.click();
    await pumpEventQueue();
    await driver.press('Review now');
    await driver.press('Open Invoices');
    await driver.press('Choose studio');
    await driver.press('Choose standard');
    expect(events, [
      'draft',
      'new',
      'review',
      'invoices',
      'Studio',
      'Standard',
    ]);
  });

  testClient('catalogue rail navigation and recovery actions are independent', (
    tester,
  ) async {
    final events = <String>[];
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: ArcaneScrollRailLayout(
          rail: ArcaneScrollRail(
            height: 160,
            children: [
              ArcaneToc(
                entries: const [
                  TocEntry(id: 'albums', text: 'Albums', depth: 1),
                ],
                onNavigate: events.add,
              ),
              Tile(
                titleText: 'Archived',
                onPressed: () => events.add('archive'),
              ),
            ],
          ),
          child: Collection(
            children: [
              const Bar(titleText: 'Library'),
              ArcaneEmptyState(
                title: 'No albums',
                action: Button(
                  label: 'Create album',
                  onPressed: () => events.add('create'),
                ),
              ),
              CenterBody(
                message: 'Offline',
                actionText: 'Retry sync',
                onActionPressed: () => events.add('retry'),
              ),
              const ArcaneSkeletonCard(
                animate: false,
                showAvatar: false,
                lines: 1,
              ),
              const ArcaneSkeletonText(animate: false, lines: 2),
            ],
          ),
        ),
      ),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    await driver.expectText('Library');
    await driver.expectText('No albums');
    await driver.press('Albums');
    await driver.press('Archived');
    await driver.press('Retry sync');
    await driver.press('Create album');
    expect(events, ['albums', 'archive', 'retry', 'create']);
    expect(
      web.document.querySelectorAll('[data-skeleton][aria-hidden=true]').length,
      greaterThanOrEqualTo(3),
    );
  });

  testClient('catalogue alert closes once after acknowledgement', (
    tester,
  ) async {
    var count = 0;
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: ArcaneAlertDialog(
          title: 'Sync failed',
          message: 'Your local copy is safe.',
          onDismiss: () => count++,
        ),
      ),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    expect(
      web.document.querySelector('dialog[role=alertdialog][open]'),
      isNotNull,
    );
    await driver.press('OK');
    expect(count, 1);
    expect(
      web.document.querySelector('dialog[role=alertdialog][open]'),
      isNull,
    );
  });

  testClient('catalogue statistics and chart expose the displayed values', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: Collection(
          children: [
            const StatCardRow(
              cards: [
                StatCard(label: 'Uploads', value: '18'),
                StatCard(label: 'Remaining', value: '9'),
              ],
            ),
            const ArcaneChart(
              points: [
                ArcaneChartPoint(label: 'Monday', value: 9),
                ArcaneChartPoint(label: 'Tuesday', value: 18),
              ],
            ),
            const ArcaneSlotCounterCard(
              counter: ArcaneSlotCounter(
                label: 'Transferred',
                fixedValue: 18,
                autoStart: false,
              ),
            ),
            const ArcaneSpecRow(label: 'Plan', value: 'Studio'),
            const Markdown('## Usage report\n\nSaved locally'),
            KeyValueTable(rows: [KeyValueRow.text('Last backup', 'Friday')]),
            const MinimalismDatum(
              label: 'Region',
              value: 'West',
              animated: false,
            ),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    for (final text in [
      'Uploads',
      'Remaining',
      'Usage report',
      'Saved locally',
      'Studio',
      'Friday',
      'West',
      'Transferred',
    ]) {
      await driver.expectText(text);
    }
    double progress(String day) =>
        (web.document.querySelector('progress[aria-label="$day"]')!
                as web.HTMLProgressElement)
            .position;
    expect(progress('Monday'), .5);
    expect(progress('Tuesday'), 1);
  });

  testClient('catalogue art and image labels survive rendering', (
    tester,
  ) async {
    final image = AsciiRaster(
      2,
      1,
      Uint8List.fromList([0, 0, 0, 255, 255, 255, 255, 255]),
    ).convert(columns: 2);
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: AsciiFrame(
          child: Collection(
            children: [
              const AsciiHeading('Art'),
              const AsciiDivider(),
              AsciiImage(image, label: 'Two tones'),
              const AsciiNebula(label: 'Sky field', height: 120, speed: 0),
              Image(
                src: reviewCover.src!,
                alt: 'Album cover',
                width: 180,
                height: 60,
              ),
            ],
          ),
        ),
      ),
    );
    await pumpEventQueue();
    final tones = web.document.querySelector('[aria-label="Two tones"]')!;
    expect(tones.textContent, image.text);
    expect(web.document.querySelector('[aria-label="Sky field"]'), isNotNull);
    expect(web.document.querySelector('[aria-label="Art"]'), isNotNull);
    expect(
      web.document.querySelector('img[alt="Album cover"]')!.getAttribute('src'),
      reviewCover.src,
    );
  });

  testClient('catalogue grip ignores cancellation and short drags', (
    tester,
  ) async {
    final moves = <int>[];
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: GalleryGrip(onMove: moves.add),
      ),
    );
    await pumpEventQueue();
    final grip = web.document.querySelector('[data-gallery-grip]')!;
    void send(String type, int x) => grip.dispatchEvent(
      web.PointerEvent(
        type,
        web.PointerEventInit(pointerId: 1, button: 0, clientX: x),
      ),
    );
    send('pointerdown', 5);
    send('pointercancel', 45);
    send('pointerup', 45);
    send('pointerdown', 5);
    send('pointerup', 12);
    expect(moves, isEmpty);
    send('pointerdown', 5);
    send('pointerup', 45);
    expect(moves, [1]);
  });

  testClient('album shelf scrolls, reports hover and opens the last card', (
    tester,
  ) async {
    final events = <String>[];
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: photoShelf(reviewCover.src!, events),
      ),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    final first = driver.button('Lake');
    final hover = first.parentElement!;
    hover.dispatchEvent(web.MouseEvent('mouseenter'));
    hover.dispatchEvent(web.MouseEvent('mouseleave'));
    expect(events, ['Lake true', 'Lake false']);
    final last = driver.button('Cliffs');
    web.HTMLElement viewport = first;
    while (web.window.getComputedStyle(viewport).overflowX != 'auto') {
      viewport = viewport.parentElement! as web.HTMLElement;
    }
    expect(viewport.clientWidth, lessThanOrEqualTo(320));
    expect(viewport.scrollWidth, greaterThan(viewport.clientWidth * 2));
    expect(
      first.getBoundingClientRect().width,
      closeTo(viewport.clientWidth * .85, 1),
    );
    viewport.scrollLeft = viewport.scrollWidth.toDouble();
    await pumpEventQueue();
    expect(
      last.getBoundingClientRect().left,
      greaterThanOrEqualTo(viewport.getBoundingClientRect().left),
    );
    expect(
      last.getBoundingClientRect().right,
      lessThanOrEqualTo(viewport.getBoundingClientRect().right + 1),
    );
    expect(last.querySelector('img')!.getAttribute('alt'), 'Cliffs at sunset');
    last.click();
    await pumpEventQueue();
    expect(events, ['Lake true', 'Lake false', 'Open Cliffs']);
  });

  testClient('lost record recovers to a table and keeps sibling actions', (
    tester,
  ) async {
    final events = <String>[];
    tester.pumpComponent(
      ArcaneApp(services: memoryServices(), child: MissingRecordProbe(events)),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    await driver.expectText('Saved records');
    await driver.expectText('Bad state: Unknown record');
    (web.document.querySelector('a[href="#/saved"]')! as web.HTMLElement)
        .click();
    await pumpEventQueue();
    expect(web.document.body!.textContent, isNot(contains('Lost record')));
    final table = web.document.querySelector('table')!;
    expect(table.textContent, contains('Photos'));
    expect(table.textContent, contains('12'));
    final wide = web.document.querySelector('[style*="aspect-ratio: 2"]')!;
    final square = web.document.querySelector('[style*="aspect-ratio: 1"]')!;
    expect(wide.getBoundingClientRect().height, closeTo(40, 1));
    expect(square.getBoundingClientRect().height, closeTo(60, 1));
    expect(
      driver.button('Delete').getBoundingClientRect().left,
      greaterThan(square.getBoundingClientRect().right),
    );
    await driver.press('Delete');
    await driver.press('Add record');
    expect(events, ['#/saved', 'delete', 'add']);
  });

  testClient('duplicate FAQ questions keep their answers when reordered', (
    tester,
  ) async {
    final changes = <int>[];
    tester.pumpComponent(
      ArcaneApp(services: memoryServices(), child: GuideProbe(changes)),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    await exerciseGuide(driver);
    expect(changes, [1]);
    expect(driver.button('Team').getAttribute('aria-pressed'), 'true');
    expect(
      web.document.body!.textContent,
      isNot(contains('In shared storage')),
    );
    web.HTMLButtonElement question(int index) {
      final buttons = web.document.querySelectorAll('button[aria-expanded]');
      return [
        for (var i = 0; i < buttons.length; i++)
          if (buttons.item(i)!.textContent!.contains('Where is my draft?'))
            buttons.item(i)! as web.HTMLButtonElement,
      ][index];
    }

    expect(question(0).getAttribute('aria-expanded'), 'false');
    expect(question(1).getAttribute('aria-expanded'), 'true');
    question(0).click();
    await pumpEventQueue();
    await driver.expectText('In shared storage');
    await driver.expectText('On this device');
    question(1).click();
    await pumpEventQueue();
    expect(web.document.body!.textContent, isNot(contains('On this device')));
    await driver.expectText('In shared storage');
  });

  testClient(
    'routed links follow the latest record without intercepting modified clicks',
    (tester) async {
      final log = <String>[];
      late void Function(int) select;
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneFormProvider(
            initialValues: const {'record': 1},
            builder: (form) {
              select = (next) => form.setValue('record', next);
              return recordLinksProbe(form.values['record'] as int, log);
            },
          ),
        ),
      );

      web.HTMLAnchorElement link(String href) {
        final target = web.document.querySelector('a[href="$href"]');
        expect(target, isNotNull, reason: href);
        return target! as web.HTMLAnchorElement;
      }

      final driver = BrowserDriver();
      await pumpEventQueue();
      await driver.press('Record links');
      link('#/review/1');
      select(2);
      await pumpEventQueue();
      expect(web.document.querySelector('a[href="#/review/1"]'), isNull);
      final review = link('#/review/2');
      expectModifiedLink(review);
      await pumpEventQueue();
      expect(log, isEmpty);
      expect(
        driver.button('Record links').getAttribute('aria-expanded'),
        'true',
      );
      review.click();
      await pumpEventQueue();
      expect(log, ['2 #/review/2']);
      expect(
        driver.button('Record links').getAttribute('aria-expanded'),
        'false',
      );
      expect(link('/document').target, '_blank');
      expect(link('/document').rel, contains('noopener'));
      expect(link('#/record/2').getAttribute('aria-current'), 'page');
      expect(driver.button('Disabled').disabled, isTrue);
      expect(driver.button('Invalid').disabled, isTrue);
      await driver.press('Override');
      await driver.press('Collapse sidebar');
      await driver.expectText('List');
      expect(link('#/record/2').getAttribute('title'), 'Record');
      link('#/record/2').click();
      await driver.press('Expand sidebar');
      await driver.expectText('All records');
      await driver.press('Edit match');
      link('https://example.org/docs');
      link('#/match/2').click();
      link('#/preview/2').click();
      await pumpEventQueue();
      expect(log, [
        '2 #/review/2',
        'override',
        '2 #/record/2',
        'edit',
        '2 #/match/2',
        '2 #/preview/2',
      ]);
    },
  );

  testClient(
    'dropdown triggers replace form actions while context menus keep them',
    (tester) async {
      final events = <String>[];
      final app = ArcaneApp(
        services: memoryServices(),
        child: menuFormProbe(events),
      );
      tester.pumpComponent(app);
      await pumpEventQueue();
      final driver = BrowserDriver();
      expect(driver.button('Options').id, 'other-actions');
      await driver.press('Save record');
      await driver.press('Reset record');
      expect(events, ['submit', 'press', 'reset']);
      await driver.press('Options');
      await driver.press('Inspect');
      expect(events, ['submit', 'press', 'reset', 'inspect']);
    },
  );

  testClient('dropdown triggers never execute a destructive child', (
    tester,
  ) async {
    final events = <String>[];
    tester.pumpComponent(
      ArcaneApp(services: memoryServices(), child: menuTriggerProbe(events)),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    await driver.press('Delete');
    expect(events, isEmpty);
    expect(
      web.document.querySelector('button button, button a, a button'),
      isNull,
    );
    expect(driver.button('Locked').disabled, isTrue);
    await driver.press('Archive draft');
    for (final name in ['Add options', 'Create', 'Review']) {
      final before = events.length;
      await driver.press(name);
      expect(events, hasLength(before), reason: name);
      await driver.press('Archive draft');
      expect(events, List.filled(before + 1, 'archive'));
    }
    await driver.press('More actions');
    driver
        .button('Delete draft')
        .dispatchEvent(
          web.KeyboardEvent(
            'keydown',
            web.KeyboardEventInit(key: 'Escape', bubbles: true),
          ),
        );
    await pumpEventQueue();
    expect(
      driver.button('More actions').getAttribute('aria-expanded'),
      'false',
    );
    expect(events, List.filled(4, 'archive'));
    await driver.press('More actions');
    await driver.press('Delete draft');
    expect(events, [...List.filled(4, 'archive'), 'delete']);
  });

  for (final hero in [false, true]) {
    testClient('announcement dismissal retains the active slide, hero=$hero', (
      tester,
    ) async {
      final events = <String>[];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: announcementProbe(events, hero: hero),
        ),
      );
      await pumpEventQueue();
      final driver = BrowserDriver();
      expect(driver.button('Stories').getAttribute('aria-expanded'), 'false');
      await driver.press('Stories');
      await driver.expectText('First story');
      await driver.press('Next slide');
      await driver.expectText('Second story');
      await driver.press('Read notes');
      await driver.press('Dismiss announcement');
      expect(events, ['visit', 'dismiss']);
      expect(
        web.document.body!.textContent,
        isNot(contains('Release available')),
      );
      await driver.expectText('Second story');
      await driver.press(hero ? 'Next slide' : 'Previous slide');
      await driver.expectText('First story');
      await driver.press('Stories');
      expect(web.document.body!.textContent, isNot(contains('First story')));
    });
  }

  testClient('editor dialogs reject long notes and require the exact phrase', (
    tester,
  ) async {
    final results = <String>[];
    final driver = BrowserDriver();
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: DialogText(
          title: 'Note',
          maxLength: 4,
          onCancel: () => results.add('cancel'),
          onConfirm: results.add,
        ),
      ),
    );
    await pumpEventQueue();
    Future<void> type(String value) async {
      final field =
          web.document.querySelector('dialog input')! as web.HTMLInputElement;
      field.value = value;
      field.dispatchEvent(web.InputEvent('input'));
      await pumpEventQueue();
    }

    await type('abcde');
    expect(driver.button('Done').disabled, isTrue);
    await driver.expectText('Use at most 4 characters');
    await driver.press('Cancel');
    expect(results, ['cancel']);
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: ConfirmText(
          title: 'Reset',
          confirmPhrase: 'CLEAR',
          onConfirm: results.add,
        ),
      ),
    );
    await pumpEventQueue();
    await type('clear');
    expect(driver.button('Confirm').disabled, isTrue);
    await type('CLEAR');
    await driver.press('Confirm');
    expect(results, ['cancel', 'CLEAR']);
  });

  testClient(
    'editor dialogs commit email, date, multiple days and cleared time',
    (tester) async {
      final driver = BrowserDriver();
      final results = <String>[];
      Future<void> show(Widget dialog) async {
        tester.pumpComponent(
          ArcaneApp(services: memoryServices(), child: dialog),
        );
        await pumpEventQueue();
      }

      await show(
        DialogEmail(
          title: 'Contact',
          initialValue: 'old@example.org',
          onConfirm: results.add,
        ),
      );
      final field =
          web.document.querySelector('dialog input[type=email]')!
              as web.HTMLInputElement;
      expect(field.value, 'old@example.org');
      field.value = 'new@example.org';
      field.dispatchEvent(web.InputEvent('input'));
      await pumpEventQueue();
      await driver.press('Done');
      expect(results, ['new@example.org']);

      expect(await calendarDialogScenario(driver, show), [
        DateTime(2026, 12, 12),
        [DateTime(2026, 12, 14)],
        null,
      ]);
    },
  );

  testClient('editor dialogs require both endpoints before saving a range', (
    tester,
  ) async {
    final results = <DateRange?>[];
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: DialogDateRange(
          title: 'Schedule',
          value: DateRange(
            start: DateTime(2026, 12, 8),
            end: DateTime(2026, 12, 9),
          ),
          onConfirm: results.add,
        ),
      ),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    await driver.press('14');
    expect(driver.button('Done').disabled, isTrue);
    await driver.press('12');
    expect(results, isEmpty);
    await driver.press('Done');
    expect(results.single!.start, DateTime(2026, 12, 12));
    expect(results.single!.end, DateTime(2026, 12, 14));
  });

  testClient('migrated presses retain anchor defaults and form validation', (
    tester,
  ) async {
    final log = <String>[];
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: Column(
          children: [
            Button.link(
              id: 'guide',
              label: 'Guide',
              href: '#guide',
              onPressed: () => log.add('visit'),
              preserveDefaultAction: true,
              onNavigate: (uri) => log.add(uri.toString()),
            ),
            IconButton.primary(
              icon: ArcaneIcon.save(),
              tooltip: 'Edit',
              href: '#edit',
              onPressed: () => log.add('edit'),
              preserveDefaultAction: true,
              onNavigate: (uri) => log.add(uri.toString()),
            ),
            Fab(
              icon: ArcaneIcon.plus(),
              label: 'Add',
              href: '#add',
              onPressed: () => log.add('add'),
              preserveDefaultAction: true,
              onNavigate: (uri) => log.add(uri.toString()),
            ),
            Button(
              label: 'Outside',
              type: ButtonType.submit,
              preserveDefaultAction: true,
              onPressed: () => log.add('outside'),
            ),
            ArcaneFormProvider(
              initialValues: const {'title': 'Original'},
              validator: (data) => {
                'title': data['title'] == '' ? 'Missing' : null,
              },
              onSubmit: (data) => log.add('submit ${data['title']}'),
              builder: (state) => ArcaneForm(
                showActions: false,
                children: [
                  Button(
                    label: 'Empty',
                    onPressed: () => state.setValue('title', ''),
                  ),
                  Button.primary(
                    label: 'Save',
                    type: ButtonType.submit,
                    preserveDefaultAction: true,
                    onPressed: () => log.add('press'),
                  ),
                  Button.secondary(
                    label: 'Restore',
                    type: ButtonType.reset,
                    preserveDefaultAction: true,
                    onPressed: () => log.add('clear'),
                  ),
                  Button(
                    label: 'Blocked',
                    type: ButtonType.submit,
                    disabled: true,
                    preserveDefaultAction: true,
                    onPressed: () => log.add('blocked'),
                  ),
                  Text(state.errors['title'] ?? 'Ready'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    for (final fragment in ['guide', 'edit', 'add']) {
      final anchor =
          web.document.querySelector('a[href="#$fragment"]')!
              as web.HTMLAnchorElement;
      anchor.click();
    }
    expectModifiedLink(web.document.querySelector('a#guide')!);
    final outside = web.MouseEvent(
      'click',
      web.MouseEventInit(bubbles: true, cancelable: true),
    );
    driver.button('Outside').dispatchEvent(outside);
    expect(outside.defaultPrevented, isFalse);
    await driver.press('Empty');
    await driver.press('Save');
    await driver.expectText('Missing');
    await driver.press('Restore');
    await driver.expectText('Ready');
    await driver.press('Save');
    await driver.press('Blocked');
    expect(log, [
      'visit',
      '#guide',
      'edit',
      '#edit',
      'add',
      '#add',
      'visit',
      'outside',
      'press',
      'clear',
      'press',
      'submit Original',
    ]);
  });

  testClient('catalogue icons inherit names and preserve rendered sizes', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: Column(
          children: [
            Icon.catalogue(ArcaneIcon.check, label: 'Approved'),
            Icon.catalogue(
              ArcaneIcon.save,
              size: IconSize.xl,
              tint: Color(0xff334455),
            ),
            Icon('X', label: 'Close', size: 18),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    final named = web.document.querySelector(
      '[role="img"][aria-label="Approved"]',
    )!;
    final style = web.window.getComputedStyle(named);
    expect(named.textContent, ArcaneIcon.check().character);
    expect(style.fontFamily, contains('ArcaneLucide'));
    expect(style.fontSize, '20px');
    final mark = web.document.querySelector('span[aria-hidden="true"]')!;
    final decorative = web.window.getComputedStyle(mark);
    expect(mark.textContent, ArcaneIcon.save().character);
    expect(decorative.fontSize, '32px');
    expect(decorative.color, 'rgb(51, 68, 85)');
    final plain = web.document.querySelector(
      '[role="img"][aria-label="Close"]',
    )!;
    expect(web.window.getComputedStyle(plain).fontSize, '18px');
  });

  testClient('auto margins share spare space and leave fixed gaps intact', (
    tester,
  ) async {
    const box = ArcaneBox(
      width: 60,
      height: 30,
      margin: MarginPreset.auto,
      border: BorderPreset.dashedStandard,
      background: Background.brandSecondary,
      borderRadius: Radius.md,
      child: Text('Box'),
    );
    tester.pumpComponent(
      const ArcaneApp(
        child: Collection(
          children: [
            SizedBox(width: 300, height: 100, child: box),
            SizedBox(
              width: 300,
              child: Row(
                spacing: 10,
                children: [SizedBox(width: 40), box, SizedBox(width: 20)],
              ),
            ),
            SizedBox(
              width: 300,
              child: ArcaneBox(
                width: 60,
                height: 30,
                margin: MarginPreset.centerBottomLg,
                border: BorderPreset.dashedSubtle,
                background: Background.overlay,
                borderRadius: Radius.md,
                child: Text('Fixed'),
              ),
            ),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    final boxes = web.document.querySelectorAll('div[style*="dashed"]');
    expect(boxes.length, 3);
    for (var i = 0; i < 3; i++) {
      final box = boxes.item(i)! as web.HTMLElement;
      final rect = box.getBoundingClientRect();
      final parent = box.parentElement!.getBoundingClientRect();
      expect(rect.left - parent.left, i == 1 ? 130 : 120);
      expect(rect.width, 60);
      expect(rect.height, 30);
      final style = web.window.getComputedStyle(box);
      expect([
        style.borderTopStyle,
        style.borderRightStyle,
        style.borderBottomStyle,
        style.borderLeftStyle,
      ], everyElement('dashed'));
      if (i == 0) expect(rect.top - parent.top, 35);
      if (i == 2) expect(style.marginBottom, '24px');
      expect(
        style.backgroundColor,
        i == 2 ? 'rgba(0, 0, 0, 0.5)' : 'rgb(4, 120, 87)',
      );
    }
  });

  for (final reduced in [false, true]) {
    testClient(
      'bounce overshoots scale while opacity stays bounded, reduced=$reduced',
      (tester) async {
        const theme = ArcaneTheme(
          'Bounce',
          columns: Adaptive(compact: 1),
          motion: MotionConfig(
            slow: MotionTiming(Duration(milliseconds: 400), Easing.bounce),
          ),
        );
        tester.pumpComponent(
          ArcaneApp(
            child: Theme(
              data: theme.preferences(reduceMotion: reduced),
              child: const ArcaneCommand(groups: [], isOpen: true),
            ),
          ),
        );
        await pumpEventQueue();
        final dialog = web.document.querySelector('dialog')! as web.HTMLElement;
        expect(web.document.activeElement, dialog.querySelector('input'));
        if (reduced) {
          expect(web.window.getComputedStyle(dialog).animationName, 'none');
          return;
        }
        // Sample absolute times. A negative delay would add time already
        // spent opening and focusing the command palette.
        final animation = dialog.getAnimations().toDart.single;
        animation.pause();
        for (final delay in [80, 320]) {
          animation.currentTime = delay.toJS;
          final css = web.window.getComputedStyle(dialog);
          expect(css.animationTimingFunction, Easing.bounce.css);
          expect(css.opacity, delay == 80 ? '0' : '1');
          final scale = double.parse(
            css.transform.split('(')[1].split(',').first,
          );
          expect(scale, delay == 80 ? lessThan(.96) : greaterThan(1));
        }
      },
    );
  }

  testClient(
    'styled flex preserves baseline, gap and reading order when reversed',
    (tester) async {
      tester.pumpComponent(
        ArcaneApp(
          child: Collection(
            children: [
              for (final direction in [
                ArcaneDirectionValue.ltr,
                ArcaneDirectionValue.rtl,
              ])
                ArcaneDirection(
                  value: direction,
                  children: [
                    for (final flow in [
                      FlexDirection.row,
                      FlexDirection.rowReverse,
                    ])
                      Row(
                        style: ArcaneStyleData(
                          flexDirection: flow,
                          alignItems: AlignItems.baseline,
                          mainAxisAlignment: MainAxisAlignment.end,
                          justifyContent: JustifyContent.flexStart,
                          gap: Gap.xl,
                          columnGap: Gap.sm,
                        ),
                        children: const [
                          Text('Small', style: TextStyle(fontSize: 12)),
                          Text('Large', style: TextStyle(fontSize: 30)),
                        ],
                      ),
                    const Flex(
                      direction: Axis.horizontal,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      style: ArcaneStyleData(
                        flexDirection: FlexDirection.columnReverse,
                        rowGap: Gap.md,
                        columnGap: Gap.none,
                      ),
                      children: [Text('First'), Text('Second label')],
                    ),
                  ],
                ),
            ],
          ),
        ),
      );
      await pumpEventQueue();
      // The bottom edge of an empty inline block is on the line's baseline.
      double baseline(web.Element text) {
        final marker = web.document.createElement('span') as web.HTMLElement;
        marker.style.display = 'inline-block';
        text.appendChild(marker);
        final position = marker.getBoundingClientRect().bottom.toDouble();
        marker.remove();
        return position;
      }

      for (final rtl in [false, true]) {
        final root = web.document.querySelector(
          rtl ? 'div[dir="rtl"]' : 'div[dir="ltr"]',
        )!;
        final labels = root.querySelectorAll('span');
        expect(labels.length, 6);
        for (final reverse in [false, true]) {
          final first = labels.item(reverse ? 2 : 0)! as web.Element;
          final second = labels.item(reverse ? 3 : 1)! as web.Element;
          expect(first.textContent, 'Small');
          expect(second.textContent, 'Large');
          final small = first.getBoundingClientRect();
          final large = second.getBoundingClientRect();
          expect(small.height, lessThan(large.height));
          expect(baseline(first), closeTo(baseline(second), 0.1));
          expect(
            rtl != reverse
                ? small.left - large.right
                : large.left - small.right,
            closeTo(8, 0.1),
          );
          final row = first.parentElement!.getBoundingClientRect();
          expect(
            rtl != reverse ? row.right - small.right : small.left - row.left,
            closeTo(0, 0.1),
          );
        }
        final one = (labels.item(4)! as web.Element).getBoundingClientRect();
        final two = (labels.item(5)! as web.Element).getBoundingClientRect();
        expect(one.top - two.bottom, closeTo(16, 0.1));
        expect(rtl ? one.right : one.left, rtl ? two.right : two.left);
      }
    },
  );

  testClient('card fits center and clip both axes when the source or fit changes', (
    tester,
  ) async {
    var fit = BoxFit.fitHeight;
    var wide = true;
    late void Function(BoxFit, bool) show;
    tester.pumpComponent(
      jaspr.StatefulBuilder(
        builder: (_, setState) {
          show = (next, landscape) => setState(() {
            fit = next;
            wide = landscape;
          });
          final svg =
              '<svg xmlns="http://www.w3.org/2000/svg" width="${wide ? 40 : 10}" height="${wide ? 10 : 40}"><rect width="100%" height="100%"/></svg>';
          return ArcaneApp(
            child: Center(
              child: SizedBox(
                width: 160,
                child: CardImage(
                  imageUrl:
                      'data:image/svg+xml;base64,${base64Encode(utf8.encode(svg))}',
                  thumbHash: 'X0gSOohoh4d/h5eHaH+Z93g=',
                  alt: 'Lake',
                  height: 80,
                  fit: fit,
                ),
              ),
            ),
          );
        },
      ),
    );
    for (final landscape in [true, false]) {
      for (final mode in [
        BoxFit.fitHeight,
        BoxFit.fitWidth,
        BoxFit.fill,
        BoxFit.contain,
        BoxFit.cover,
        BoxFit.none,
        BoxFit.scaleDown,
      ]) {
        show(mode, landscape);
        await pumpEventQueue();
        final image =
            web.document.querySelector('img[alt="Lake"]')!
                as web.HTMLImageElement;
        await image.decode().toDart;
        await pumpEventQueue();
        expect(image.naturalWidth, landscape ? 40 : 10);
        expect(image.style.backgroundImage, isEmpty);
        final rect = image.getBoundingClientRect();
        if (mode == BoxFit.fitHeight || mode == BoxFit.fitWidth) {
          final frame = image.parentElement! as web.HTMLElement;
          expect(frame.style.backgroundImage, isEmpty);
          expect(frame.style.overflow, 'hidden');
          final slot = frame.getBoundingClientRect();
          expect(slot.width, 160);
          expect(slot.height, 80);
          expect(rect.left + rect.width / 2, closeTo(slot.left + 80, 0.1));
          expect(rect.top + rect.height / 2, closeTo(slot.top + 40, 0.1));
          expect(rect.width / rect.height, closeTo(landscape ? 4 : 0.25, 0.01));
          expect(
            mode == BoxFit.fitWidth ? rect.width : rect.height,
            mode == BoxFit.fitWidth ? 160 : 80,
          );
        } else {
          expect(rect.width, 160);
          expect(rect.height, 80);
          expect(web.window.getComputedStyle(image).objectFit, mode.css);
        }
      }
    }
  });

  testClient('system appearance detaches all media listeners on disposal', (
    tester,
  ) async {
    final active = <String, JSFunction>{};
    final property = 'matchMedia'.toJS;
    final original = _descriptor(web.window, property);
    addTearDown(() {
      if (original == null) {
        _remove(web.window, property);
      } else {
        _define(web.window, property, original);
      }
    });
    JSObject match(String query) =>
        {
              'matches': query == '(forced-colors: active)',
              'addEventListener': ((String event, JSFunction listener) {
                expect(event, 'change');
                active[query] = listener;
              }).toJS,
              'removeEventListener': ((String event, JSFunction listener) {
                expect(event, 'change');
                expect(active.remove(query), same(listener));
              }).toJS,
            }.jsify()
            as JSObject;
    _define(
      web.window,
      property,
      {'value': match.toJS, 'configurable': true}.jsify() as JSObject,
    );
    // Unmount within the existing tree. pumpComponent attaches a new root.
    var open = true;
    late void Function() close;
    tester.pumpComponent(
      jaspr.StatefulBuilder(
        builder: (_, setState) {
          close = () => setState(() => open = false);
          if (!open) return const jaspr.Component.text('Closed');
          return ArcaneApp(
            child: Builder(
              builder: (context) => Text(
                context.systemAppearance.highContrast
                    ? 'High contrast active'
                    : 'Standard contrast',
              ),
            ),
          );
        },
      ),
    );
    await pumpEventQueue();
    expect(
      active.keys,
      unorderedEquals([
        '(prefers-color-scheme: dark)',
        '(prefers-contrast: more)',
        '(forced-colors: active)',
        '(prefers-reduced-motion: reduce)',
      ]),
    );
    expect(web.document.body!.textContent, contains('High contrast active'));
    close();
    await pumpEventQueue();
    expect(web.document.body!.textContent, contains('Closed'));
    expect(active, isEmpty);
  });

  testClient(
    'Minimalism keyboard focus completes delayed reveal and pauses orbit',
    (tester) async {
      var taps = 0;
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: Collection(
            children: [
              MinimalismReveal(
                delay: const Duration(seconds: 15),
                child: Button(label: 'Accept', onPressed: () => taps++),
              ),
              SizedBox(
                width: 300,
                child: MinimalismOrbit(
                  children: [Button(label: 'Orbit', onPressed: () => taps++)],
                ),
              ),
              const MinimalismText(
                'Hi',
                motion: MinimalismTextMotion.typewriter,
              ),
            ],
          ),
        ),
      );
      await pumpEventQueue();
      final reveal = web.document.querySelector('.au-reveal')!;
      final action = reveal.querySelector('button')! as web.HTMLButtonElement;
      action.focus();
      action.click();
      final track = web.document.querySelector('.au-track')!;
      final orbit = track.querySelector('button')! as web.HTMLButtonElement;
      orbit.focus();
      orbit.click();
      await pumpEventQueue();
      expect(taps, 2);
      expect(reveal.hasAttribute('data-revealed'), isTrue);
      expect(web.window.getComputedStyle(reveal).opacity, '1');
      expect(web.document.activeElement, orbit);
      expect(web.window.getComputedStyle(track).animationName, 'au-turn');
      expect(web.window.getComputedStyle(track).animationPlayState, 'paused');
      expect(web.document.querySelectorAll('.au-letters .au-unit').length, 2);
      expect(
        web.document.querySelector('.au-letters')!.getAttribute('data-motion'),
        'typewriter',
      );
    },
  );
  testClient(
    'menubar switches on parent updates without echoing or leaving stale handlers',
    (tester) async {
      final events = <String>[];
      int? selected = 1;
      var version = 0;
      var enabled = true;
      late void Function(int?) select;
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneFormProvider(
            builder: (form) {
              select = (index) {
                selected = index;
                form.setValue('version', ++version);
              };
              final stamp = version;
              return Collection(
                children: [
                  ArcaneMenubar(
                    openMenuIndex: selected,
                    onMenuChange: (index) {
                      events.add('menu $index');
                      select(index);
                    },
                    menus: [
                      ArcaneMenubarMenu(
                        label: 'File',
                        items: [
                          MenuItemAction(
                            label: 'Create',
                            onSelect: () => events.add('create $stamp'),
                          ),
                        ],
                      ),
                      ArcaneMenubarMenu(
                        label: 'Edit',
                        items: [
                          MenuItemAction(
                            label: 'Paste',
                            disabled: !enabled,
                            onSelect: () => events.add('paste $stamp'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Button(label: 'Outside', onPressed: () {}),
                ],
              );
            },
          ),
        ),
      );
      await pumpEventQueue();
      final driver = BrowserDriver();
      web.Element? popup() => web.document.querySelector('[role=menu]');
      Future<void> publish(int? index) async {
        select(index);
        await pumpEventQueue();
        expect(
          web.document.querySelectorAll('[role=menu]').length,
          lessThanOrEqualTo(1),
        );
      }

      expect(popup()!.textContent, contains('Paste'));
      await publish(0);
      expect(popup()!.textContent, contains('Create'));
      await publish(1);
      expect(popup()!.textContent, contains('Paste'));
      enabled = false;
      await publish(1);
      expect(popup(), isNull);
      enabled = true;
      await publish(1);
      expect(popup()!.textContent, contains('Paste'));
      await publish(null);
      expect(popup(), isNull);
      expect(events, isEmpty);
      await driver.press('File');
      expect(events, ['menu 0']);
      await publish(0);
      final current = version;
      await driver.press('Create');
      expect(popup(), isNull);
      expect(events, ['menu 0', 'menu null', 'create $current']);
      await driver.press('Edit');
      final choice = web.document.activeElement!;
      expect(choice.textContent, contains('Paste'));
      choice.dispatchEvent(
        web.KeyboardEvent(
          'keydown',
          web.KeyboardEventInit(key: 'Escape', bubbles: true),
        ),
      );
      await pumpEventQueue();
      expect(popup(), isNull);
      expect(web.document.activeElement!.textContent, contains('Edit'));
      await driver.press('File');
      web.document
          .querySelector('button[aria-expanded="false"]')!
          .dispatchEvent(
            web.PointerEvent(
              'pointerdown',
              web.PointerEventInit(bubbles: true),
            ),
          );
      await pumpEventQueue();
      expect(popup(), isNull);
      expect(events.skip(3), ['menu 1', 'menu null', 'menu 0', 'menu null']);
    },
  );

  for (final control in ['combobox', 'select dialog']) {
    testClient(
      'delayed choices in $control keep the latest search and select its match',
      (tester) async {
        final events = <Object?>[];
        final combo = control == 'combobox';
        late void Function(String) publish;
        tester.pumpComponent(
          ArcaneApp(
            services: memoryServices(),
            child: ArcaneFormProvider(
              builder: (form) {
                publish = (query) => form.setValue('query', query);
                final term = form.values['query'] as String? ?? '';
                if (combo) {
                  return ArcaneCombobox<int>(
                    placeholder: 'Pick color',
                    options: [
                      term.isEmpty
                          ? const ComboboxOption(value: 1, label: 'Red')
                          : ComboboxOption(value: 2, label: term),
                    ],
                    externalFilter: true,
                    resultsQuery: term,
                    onSearch: events.add,
                    onChanged: events.add,
                  );
                }
                return ArcaneSelectDialog<int>(
                  isOpen: true,
                  searchable: true,
                  searchQuery: term,
                  options: const [ComboboxOption(value: 1, label: 'Red')],
                  filteredOptions: [ComboboxOption(value: 2, label: term)],
                  onSearchChange: events.add,
                  onSelect: events.add,
                  onToggle: () {},
                );
              },
            ),
          ),
        );
        await pumpEventQueue();
        final driver = BrowserDriver();
        if (combo) await driver.press('Pick color');
        final input =
            web.document.querySelector('dialog input')! as web.HTMLInputElement;
        input.focus();
        for (final query in ['B', 'Blue']) {
          input.value = query;
          input.dispatchEvent(web.InputEvent('input'));
          await pumpEventQueue();
        }
        expect(
          web.document.querySelector('dialog')!.textContent,
          isNot(contains('Red')),
        );
        publish('B');
        await pumpEventQueue();
        expect(web.document.activeElement, input);
        expect(input.value, 'Blue');
        expect(
          web.document.querySelector('dialog')!.textContent,
          contains('Loading...'),
        );
        publish('Blue');
        await pumpEventQueue();
        await driver.press('Blue');
        expect(events, ['B', 'Blue', 2, if (combo) '']);
      },
    );
  }

  testClient(
    'external commands retain the input while replacing grouped results',
    (tester) async {
      final events = <String>[];
      var term = 'summary';
      late void Function(String) publish;
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneFormProvider(
            builder: (form) {
              publish = (q) {
                term = q;
                form.setValue('query', q);
              };
              final version = term;
              return ArcaneCommand.controlled(
                isOpen: true,
                searchQuery: term,
                externalFilter: true,
                animate: false,
                onSearch: events.add,
                onClose: () => events.add('unexpected close'),
                onSelectItem: (item) {
                  events.add('choose');
                  item.onSelect!();
                },
                groups: [
                  CommandGroup(
                    heading: 'Suggestions',
                    items: [
                      CommandItem(
                        label: 'Details',
                        disabled: true,
                        onSelect: () => events.add('disabled'),
                      ),
                      CommandItem(
                        label: 'Details',
                        onSelect: () => events.add(version),
                      ),
                    ],
                  ),
                ],
                filteredItems: const [CommandItem(label: 'Details')],
              );
            },
          ),
        ),
      );
      await pumpEventQueue();
      final input =
          web.document.querySelector('dialog input')! as web.HTMLInputElement;
      expect(input.value, 'summary');
      expect(web.document.activeElement, input);
      void enter() => input.dispatchEvent(
        web.KeyboardEvent('keydown', web.KeyboardEventInit(key: 'Enter')),
      );
      input.value = 'ne';
      input.dispatchEvent(web.InputEvent('input'));
      input.value = 'new';
      input.dispatchEvent(web.InputEvent('input'));
      enter();
      await pumpEventQueue();
      expect(
        web.document.querySelector('dialog')!.textContent,
        isNot(contains('Details')),
      );
      enter();
      publish('ne');
      await pumpEventQueue();
      expect(input.value, 'new');
      expect(web.document.activeElement, input);
      expect(
        web.document.querySelector('dialog')!.textContent,
        isNot(contains('Details')),
      );
      enter();
      expect(events, ['ne', 'new']);
      publish('new');
      await pumpEventQueue();
      expect(web.document.querySelector('dialog input'), input);
      expect(web.document.activeElement, input);
      expect(
        web.document.querySelector('dialog')!.textContent,
        contains('Details'),
      );
      publish('published');
      await pumpEventQueue();
      expect(input.value, 'published');
      enter();
      await pumpEventQueue();
      expect(events, ['ne', 'new', 'choose', 'published']);
    },
  );

  testClient('a required select validates and submits its chosen value', (
    tester,
  ) async {
    String? value;
    tester.pumpComponent(
      jaspr.StatefulBuilder(
        builder: (_, setState) => dom.form([
          ArcaneApp(
            child: ArcaneSelect(
              id: 'region',
              name: 'region',
              ariaLabel: 'Region',
              required: true,
              value: value,
              options: const [ArcaneSelectOption(label: 'West', value: 'west')],
              onChanged: (choice) => setState(() => value = choice),
            ),
          ),
        ]),
      ),
    );
    await pumpEventQueue();
    final trigger =
        web.document.querySelector('#region')! as web.HTMLButtonElement;
    final form = trigger.form!;
    expect(form.querySelector('select'), isNull);
    expect(form.checkValidity(), isFalse);
    await pumpEventQueue();
    expect(web.document.activeElement, trigger);
    expect(trigger.getAttribute('aria-invalid'), 'true');
    await chooseOption(trigger, 'west');
    expect(trigger.textContent, 'West');
    expect(trigger.hasAttribute('aria-invalid'), isFalse);
    expect(form.checkValidity(), isTrue);
    expect(web.FormData(form).get('region').dartify(), 'west');
  });

  testClient(
    'switch labels activate their input and stale validation links clear',
    (tester) async {
      var invalid = true;
      late void Function() clear;
      final changes = <String>[];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneFormProvider(
            builder: (form) {
              clear = () {
                invalid = false;
                form.setValue('clear', true);
              };
              return Collection(
                children: [
                  ArcaneFormField(
                    controlId: 'field',
                    children: [
                      const ArcaneFieldLabel('Share'),
                      ArcaneToggleSwitch.primary(
                        id: 'logical',
                        controlId: 'share',
                        value: false,
                        invalid: invalid,
                        describedBy: invalid ? 'help' : null,
                        onChanged: (v) => changes.add('$v'),
                      ),
                      const ArcaneFieldDescription('Visible to everyone'),
                    ],
                  ),
                  ArcaneSelect(
                    id: 'team',
                    ariaLabel: 'Team',
                    options: const [
                      ArcaneSelectOption(label: 'Blue', value: 'blue'),
                    ],
                    invalid: invalid,
                    describedBy: invalid ? 'help' : null,
                    onChanged: changes.add,
                  ),
                  const ArcaneFieldDescription('Check access', id: 'help'),
                ],
              );
            },
          ),
        ),
      );
      await pumpEventQueue();
      final input =
          web.document.querySelector('#share')! as web.HTMLInputElement;
      final select =
          web.document.querySelector('#team')! as web.HTMLButtonElement;
      final label =
          web.document.querySelector('label[for=share]')!
              as web.HTMLLabelElement;
      expect(label.control, input);
      expect(input.getAttribute('aria-describedby'), 'share-description help');
      expect(select.getAttribute('aria-describedby'), 'help');
      for (final el in [input, select]) {
        expect(el.getAttribute('aria-invalid'), 'true');
      }
      label.click();
      await chooseOption(select, 'blue');
      expect(changes, ['true', 'blue']);
      clear();
      await pumpEventQueue();
      expect(web.document.querySelector('#share'), input);
      expect(web.document.querySelector('#team'), select);
      expect(input.getAttribute('aria-describedby'), 'share-description');
      expect(select.hasAttribute('aria-describedby'), isFalse);
      for (final el in [input, select]) {
        expect(el.hasAttribute('aria-invalid'), isFalse);
      }
    },
  );

  testClient('scroll targets reveal only within their own document', (
    tester,
  ) async {
    final first = ScrollTargetController();
    final second = ScrollTargetController();
    final scroll = web.document.scrollingElement!;
    final previous = scroll.scrollTop;
    addTearDown(() => scroll.scrollTop = previous);

    Widget section(ScrollTargetController controller, String label) =>
        ScrollTargets(
          controller: controller,
          child: ScrollTarget(
            id: 'overview',
            child: Card(ariaLabel: label, child: Text(label)),
          ),
        );

    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: Column(
          children: [
            section(first, 'First overview'),
            const SizedBox(height: 3000),
            section(second, 'Second overview'),
            const SizedBox(height: 3000),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    scroll.scrollTop = 0;
    final top = web.document.querySelector('[aria-label="First overview"]')!;
    final bottom = web.document.querySelector(
      '[aria-label="Second overview"]',
    )!;
    expect(
      bottom.getBoundingClientRect().top,
      greaterThan(web.window.innerHeight),
    );

    second.reveal('missing');
    expect(scroll.scrollTop, 0);
    second.reveal('overview');
    await pumpEventQueue();
    expect(bottom.getBoundingClientRect().top, closeTo(0, 1));
    expect(top.getBoundingClientRect().bottom, lessThan(0));

    first.reveal('overview');
    await pumpEventQueue();
    expect(top.getBoundingClientRect().top, closeTo(0, 1));
    expect(
      bottom.getBoundingClientRect().top,
      greaterThan(web.window.innerHeight),
    );
  });

  testClient(
    'virtual lists retain the DOM node and report only actual offset changes',
    (tester) async {
      final events = <double>[];
      var top = 2500.0;
      var count = 10000;
      var height = 100.0;
      var edits = 0;
      late void Function() update;
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneFormProvider(
            builder: (form) {
              update = () => form.setValue('edit', ++edits);
              return ArcaneVirtualScroll<int>(
                items: List.generate(count, (i) => i),
                itemHeight: 25,
                height: height,
                scrollTop: top,
                overscan: 2,
                onScroll: events.add,
                itemBuilder: (_, item, _) => Text('Row $item'),
              );
            },
          ),
        ),
      );
      await pumpEventQueue();
      final list =
          web.document.querySelector('[role=list]')! as web.HTMLElement;
      Future<void> refresh() async {
        update();
        await pumpEventQueue();
        expect(web.document.querySelector('[role=list]'), list);
        expect(
          list.querySelectorAll('[role=listitem]').length,
          lessThanOrEqualTo(10),
        );
      }

      expect(list.scrollTop, 2500);
      expect(list.textContent, contains('Row 100'));
      expect(
        list.firstElementChild!.getBoundingClientRect().top -
            list.getBoundingClientRect().top,
        closeTo(-2500, 1),
      );
      expect(events, isEmpty);
      list.scrollTop = 2501;
      list.dispatchEvent(web.Event('scroll'));
      list.dispatchEvent(web.Event('scroll'));
      await refresh();
      expect(list.scrollTop, 2501);
      expect(events, [2501]);
      top = 2501;
      await refresh();
      top = 1500;
      await refresh();
      expect(list.scrollTop, 1500);
      expect(list.textContent, contains('Row 60'));
      expect(events, [2501]);
      count = 10;
      await refresh();
      expect(list.scrollTop, 150);
      height = 150;
      await refresh();
      expect(list.scrollTop, 100);
      count = 0;
      await refresh();
      count = 10000;
      await refresh();
      expect(list.scrollTop, 0);
      expect(events, [2501, 150, 100, 0]);
      top = double.infinity;
      await refresh();
      expect(list.scrollTop, list.scrollHeight - list.clientHeight);
      expect(list.textContent, contains('Row 9999'));
      top = -15;
      await refresh();
      expect(list.scrollTop, 0);
      expect(events, [2501, 150, 100, 0]);
    },
  );

  testClient('parent accepts or declines slider and sidebar edits', (
    tester,
  ) async {
    final events = <Object>[];
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: ArcaneFormProvider(
          builder: (form) {
            final range = form.values['range'] == true;
            return Collection(
              children: [
                ArcaneSidebar.controlled(
                  isCollapsed: range,
                  children: const [],
                  onToggleCollapse: () => events.add('toggle'),
                  onCollapseChanged: events.add,
                ),
                Button(
                  label: 'Switch mode',
                  onPressed: () => form.setValue('range', !range),
                ),
                ArcaneSlider.controlled(
                  id: 'hours',
                  min: 2,
                  max: 9,
                  isRange: range,
                  rangeMax: form.values['high'] as double?,
                  onChanged: events.add,
                  onRangeChanged: (low, high) {
                    events.add((low, high));
                    if (low == 2) form.setValue('high', high);
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
    await pumpEventQueue();
    web.HTMLInputElement input(String id) =>
        web.document.getElementById(id)! as web.HTMLInputElement;
    Future<void> edit(String id, String value) async {
      final field = input(id);
      field.value = value;
      field.dispatchEvent(web.Event('input'));
      await pumpEventQueue();
    }

    final driver = BrowserDriver();
    await driver.press('Collapse sidebar');
    expect(web.document.body!.textContent, contains('Collapse sidebar'));
    await edit('hours', '5');
    expect(input('hours').valueAsNumber, 2);
    await driver.press('Switch mode');
    expect(input('hours-max').valueAsNumber, 9);
    await edit('hours-min', '6');
    expect(input('hours-min').valueAsNumber, 2);
    await edit('hours-max', '7');
    expect(input('hours-max').valueAsNumber, 7);
    await driver.press('Expand sidebar');
    await driver.press('Switch mode');
    expect(web.document.getElementById('hours-min'), isNull);
    expect(events, ['toggle', 5, (6, 9), (2, 7), 'toggle']);
  });
  testClient(
    'field labels dispatch to one button and range inputs keep independent identities',
    (tester) async {
      final calls = <String>[];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: Collection(
            children: [
              ArcaneFormField(
                controlId: 'outer',
                children: [
                  const ArcaneFieldLabel('Pin settings'),
                  ArcaneToggleButton(
                    id: 'pin',
                    value: false,
                    label: 'Pin',
                    onChanged: (v) => calls.add('pin $v'),
                  ),
                  const ArcaneFieldDescription('Keep this open'),
                ],
              ),
              ArcaneFormField(
                disabled: true,
                children: [
                  const ArcaneFieldLabel('Amount'),
                  ArcaneSlider(
                    id: 'hours',
                    value: 2,
                    onChanged: (_) => calls.add('disabled'),
                  ),
                ],
              ),
              ArcaneFormField(
                children: [
                  const ArcaneFieldLabel('Budget'),
                  ArcaneSlider.range(
                    id: 'limits',
                    minValue: 1,
                    maxValue: 5,
                    onRangeChanged: (a, b) => calls.add('$a $b'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      await pumpEventQueue();
      final label =
          web.document.querySelector('label[for=pin]')! as web.HTMLLabelElement;
      expect(label.control, web.document.querySelector('#pin'));
      label.click();
      await pumpEventQueue();
      expect(
        label.control?.getAttribute('aria-describedby'),
        'pin-description',
      );
      expect(
        (web.document.querySelector('#hours')! as web.HTMLInputElement)
            .disabled,
        isTrue,
      );
      final disabled =
          web.document.querySelector('#hours')! as web.HTMLInputElement;
      disabled.value = '6';
      disabled.dispatchEvent(web.Event('input'));
      expect(disabled.valueAsNumber, 2);
      final low =
          web.document.querySelector('#limits-min')! as web.HTMLInputElement;
      final high =
          web.document.querySelector('#limits-max')! as web.HTMLInputElement;
      expect(low.getAttribute('aria-label'), 'Budget minimum');
      expect(high.getAttribute('aria-label'), 'Budget maximum');
      low.value = '3';
      low.dispatchEvent(web.Event('input'));
      high.value = '7';
      high.dispatchEvent(web.Event('input'));
      await pumpEventQueue();
      expect(calls, ['pin true', '3 5', '1 7']);
    },
  );

  testClient(
    'disclosure branch changes preserve the editor and follow text direction',
    (tester) async {
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneFormProvider(
            builder: (form) => Collection(
              children: [
                Button(
                  label: 'Toggle branch',
                  onPressed: () => form.setValue('branch', false),
                ),
                ArcaneDisclosure(
                  open: true,
                  showTreeLines: form.values['branch'] != false,
                  summary: const Text('Notes'),
                  child: TextInput(label: 'Draft', onChanged: (_) {}),
                ),
              ],
            ),
          ),
        ),
      );
      await pumpEventQueue();
      final branch =
          web.document.querySelector('[data-disclosure-branch]')!
              as web.HTMLElement;
      final container = branch.parentElement! as web.HTMLElement;
      expect(branch.getAttribute('aria-hidden'), 'true');
      final editor =
          web.document.querySelector('input')! as web.HTMLInputElement;
      editor.value = 'Keep me';
      editor.dispatchEvent(web.InputEvent('input'));
      final initial = branch.getBoundingClientRect().left;
      container.dir = 'rtl';
      expect(branch.getBoundingClientRect().left, greaterThan(initial));
      container.dir = 'ltr';
      await BrowserDriver().press('Toggle branch');
      expect(web.document.querySelector('[data-disclosure-branch]'), isNull);
      expect(web.document.querySelector('input'), editor);
      expect(editor.value, 'Keep me');
    },
  );

  testClient(
    'menu links preserve modified clicks, Space, dismissal and trigger focus',
    (tester) async {
      final log = <String>[];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneDropdownMenu(
            id: 'actions',
            trigger: const Button(label: 'Options'),
            items: [
              const MenuItemAction(
                label: 'Unavailable',
                disabled: true,
                href: '/inactive',
              ),
              MenuItemAction(
                label: 'Dashboard',
                href: '#/dashboard',
                onNavigate: (uri) => log.add('$uri'),
              ),
              MenuItemAction(
                label: 'Override',
                href: '/ignore',
                onSelect: () => log.add('override'),
              ),
            ],
          ),
        ),
      );
      await pumpEventQueue();
      final driver = BrowserDriver();
      await driver.press('Options');
      final anchor =
          web.document.querySelector('a[role=menuitem]')!
              as web.HTMLAnchorElement;
      expect(anchor.getAttribute('href'), '#/dashboard');
      expect(web.document.activeElement, anchor);
      expectModifiedLink(anchor);
      await pumpEventQueue();
      expect(log, isEmpty);
      expect(web.document.querySelector('[role=menu]'), isNotNull);
      anchor.dispatchEvent(
        web.KeyboardEvent(
          'keydown',
          web.KeyboardEventInit(key: ' ', bubbles: true, cancelable: true),
        ),
      );
      await pumpEventQueue();
      expect(log, ['#/dashboard']);
      expect(web.document.querySelector('[role=menu]'), isNull);
      expect(web.document.activeElement?.id, 'actions-trigger');
      await driver.press('Options');
      await driver.press('Override');
      expect(log, ['#/dashboard', 'override']);
    },
  );

  testClient(
    'typed buttons route once, validate, and restore the form provider',
    (tester) async {
      final log = <String>[];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneFormProvider(
            initialValues: const {'title': 'Original'},
            validator: (values) => {
              'title': values['title'] == '' ? 'Title missing' : null,
            },
            onSubmit: (values) => log.add(values['title'] as String),
            builder: (form) => ArcaneForm(
              showActions: false,
              children: [
                Text(form.errors['title'] ?? 'Ready'),
                Button(
                  id: 'guide',
                  label: 'Guide',
                  href: '/guide',
                  onNavigate: (uri) => log.add('$uri'),
                ),
                Button(
                  label: 'Edit',
                  onPressed: () => form.setValue('title', ''),
                ),
                const Button.primary(type: ButtonType.submit, label: 'Save'),
                const Button.secondary(
                  type: ButtonType.reset,
                  label: 'Restore',
                ),
                Button(
                  label: 'Override',
                  type: ButtonType.submit,
                  onPressed: () => log.add('override'),
                ),
              ],
            ),
          ),
        ),
      );
      await pumpEventQueue();
      final driver = BrowserDriver();
      (web.document.querySelector('a#guide')! as web.HTMLAnchorElement).click();
      await driver.press('Edit');
      await driver.press('Save');
      await driver.expectText('Title missing');
      await driver.press('Restore');
      await driver.expectText('Ready');
      await driver.press('Save');
      await driver.press('Override');
      expect(log, ['/guide', 'Original', 'override']);
    },
  );

  testClient(
    'bounded text areas keep the draft on resize and stay inside narrow parents',
    (tester) async {
      final changes = <String>[];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: Theme(
            data: ArcaneTheme.shadcn,
            child: TextArea(
              label: 'Notes',
              id: 'memo',
              minWidth: 210,
              maxWidth: 300,
              minHeight: 110,
              maxHeight: 160,
              rows: 12,
              onChanged: changes.add,
            ),
          ),
        ),
      );
      await pumpEventQueue();
      final area =
          web.document.querySelector('#memo')! as web.HTMLTextAreaElement;
      final parent = area.parentElement! as web.HTMLElement;
      parent.style.width = '480px';
      expect(area.offsetWidth, 300);
      expect(area.offsetHeight, 160);
      area.focus();
      area.value = 'Draft';
      area.dispatchEvent(web.InputEvent('input'));
      area.setSelectionRange(1, 3);
      parent.style.width = '180px';
      area.style.height = '50px';
      await pumpEventQueue();
      expect(area.offsetWidth, 180);
      expect(area.offsetHeight, 110);
      expect(area.value, 'Draft');
      expect(area.selectionStart, 1);
      expect(area.selectionEnd, 3);
      expect(changes, ['Draft']);
      expect(web.document.activeElement, area);
    },
  );

  testClient(
    'table sorting, checkboxes and embedded actions stay independent',
    (tester) async {
      final events = <String>[];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: Theme(
            data: ArcaneTheme.shadcn,
            child: DataTable<String>(
              items: const ['Beta', 'Alpha', 'Gamma', 'Delta'],
              selectable: true,
              rowLabel: (item) => item,
              stickyHeader: true,
              maxHeight: 160,
              onRowTap: (item) => events.add('open $item'),
              columns: [
                DataColumn(
                  header: 'Task',
                  sortable: true,
                  builder: (item) => Text(item),
                ),
                DataColumn(
                  header: 'Edit',
                  builder: (item) => Button(
                    label: 'Edit $item',
                    onPressed: () => events.add('edit $item'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await pumpEventQueue();
      final driver = BrowserDriver();
      web.HTMLInputElement check(String label) =>
          web.document.querySelector('input[aria-label="Select $label"]')!
              as web.HTMLInputElement;
      check('Beta').click();
      await pumpEventQueue();
      expect(check('all').indeterminate, isTrue);
      expect(check('Beta').checked, isTrue);
      await driver.press('Sort by Task, ascending');
      expect(
        web.document.querySelector('th[aria-sort]')!.getAttribute('aria-sort'),
        'ascending',
      );
      expect(
        web.document.querySelector('tbody tr')!.textContent,
        contains('Alpha'),
      );
      expect(check('Beta').checked, isTrue);
      expect(check('Alpha').checked, isFalse);
      check('all').click();
      await pumpEventQueue();
      expect(check('all').indeterminate, isFalse);
      expect(check('all').checked, isTrue);
      await driver.press('Edit Alpha');
      await driver.press('Open Beta');
      (web.document.querySelector('tbody tr td:nth-child(2)')!
              as web.HTMLElement)
          .click();
      expect(events, ['edit Alpha', 'open Beta', 'open Alpha']);
      final scroller = web.document.querySelector(
        '[aria-label="Data table scroll area"]',
      )!;
      final header = scroller.querySelector('th')!;
      final top = header.getBoundingClientRect().top;
      scroller.scrollTop = scroller.scrollHeight;
      await pumpEventQueue();
      expect(scroller.scrollTop, greaterThan(0));
      expect(header.getBoundingClientRect().top, closeTo(top, 1));
    },
  );

  testClient('table checkboxes revert when the parent declines selection', (
    tester,
  ) async {
    final requests = <int>[];
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: DataTable<int>.controlled(
          items: const [1, 2],
          selectedItems: const {1},
          selectable: true,
          columns: [DataColumn(header: 'ID', builder: (i) => Text('$i'))],
          onToggleSelection: requests.add,
          onToggleSelectAll: () => requests.add(0),
        ),
      ),
    );
    await pumpEventQueue();
    final all =
        web.document.querySelector('thead input')! as web.HTMLInputElement;
    final first =
        web.document.querySelector('tbody input')! as web.HTMLInputElement;
    all.click();
    first.click();
    await pumpEventQueue();
    expect(requests, [0, 1]);
    expect(all.indeterminate, isTrue);
    expect(first.checked, isTrue);
  });

  testClient('keyboard moves a sheet without resetting its focused input', (
    tester,
  ) async {
    final resize = _viewport();
    final height = web.window.innerHeight.toDouble();
    late BoxConstraints bounds;
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: LayoutBuilder(
          builder: (_, value) {
            bounds = value;
            return const ArcaneSheet.bottom(
              id: 'editable',
              isOpen: true,
              size: SheetSize.md,
              child: TextInput(label: 'Notes'),
            );
          },
        ),
      ),
    );
    await pumpEventQueue();
    final sheet =
        web.document.getElementById('editable')! as web.HTMLDialogElement;
    final field = sheet.querySelector('input')! as web.HTMLInputElement;
    field.focus();
    field.value = 'Keep writing';
    field.dispatchEvent(web.InputEvent('input'));
    await pumpEventQueue();
    for (final (visible, top) in [
      (height * .6, 0.0),
      (height * .6, 40.0),
      (height, 0.0),
    ]) {
      await resize(visible, top, 1);
      expect(bounds.keyboardInset, closeTo(height - visible, 1));
      final rect = sheet.getBoundingClientRect();
      expect(rect.bottom, closeTo(top + visible, 1));
      expect(rect.height, closeTo(visible / 2, 1));
      expect(sheet.open, isTrue);
      expect(web.document.activeElement, field);
      expect(field.value, 'Keep writing');
    }
    await resize(height / 2, 20, 2);
    expect(
      bounds.keyboardInset,
      0,
      reason: 'Pinch zoom alone is not a keyboard',
    );
    expect(sheet.getBoundingClientRect().height, closeTo(height / 2, 1));
  });

  for (final rtl in [false, true]) {
    testClient(
      'checklist wraps in reading direction and features describe availability, rtl=$rtl',
      (tester) async {
        final root = web.document.documentElement! as web.HTMLElement;
        final previous = root.style.fontSize;
        addTearDown(() => root.style.fontSize = previous);
        root.style.fontSize = '32px';
        tester.pumpComponent(
          ArcaneApp(
            services: memoryServices(),
            child: SizedBox(
              width: 320,
              child: ArcaneDirection(
                value: rtl
                    ? ArcaneDirectionValue.rtl
                    : ArcaneDirectionValue.ltr,
                children: const [
                  ArcaneCheckList(
                    items: [
                      'Review the project notes before sharing the summary',
                      'Done',
                    ],
                    icon: CheckStyle.star,
                    itemGap: 11,
                    listGap: 15,
                    fontSize: 16,
                    textColor: Color(0xff224466),
                  ),
                  ArcaneFeatureRow(feature: 'Files'),
                  ArcaneFeatureRow(feature: 'Archive', included: false),
                  ArcaneFeatureRow(
                    feature: 'Reports',
                    included: false,
                    circularIcon: false,
                    strikethrough: false,
                  ),
                  ArcaneCheckList(items: []),
                ],
              ),
            ),
          ),
        );
        await pumpEventQueue();
        final lists = web.document.querySelectorAll('ul[role=list]');
        expect(lists.length, 1);
        final list = lists.item(0)! as web.HTMLElement;
        expect(list.scrollWidth, lessThanOrEqualTo(320));
        expect(list.children.length, 2);
        final first = list.children.item(0)!;
        final last = list.children.item(1)!;
        expect(first.localName, 'li');
        final label = first.querySelector('span:not([aria-hidden])')!;
        final marker = first.querySelector('[aria-hidden=true]')!;
        expect(marker.textContent, ArcaneIcon.star().character);
        expect(web.window.getComputedStyle(label).fontSize, '32px');
        expect(web.window.getComputedStyle(label).color, 'rgb(34, 68, 102)');
        final start = first.getBoundingClientRect();
        final end = last.getBoundingClientRect();
        expect(start.height, greaterThan(end.height));
        expect(end.top - start.bottom, closeTo(15, 1));
        expect(
          marker.getBoundingClientRect().left >
              label.getBoundingClientRect().left,
          rtl,
        );
        expect(
          web.document
              .querySelectorAll('[role=img][aria-label=Included]')
              .length,
          1,
        );
        final excluded = web.document.querySelectorAll(
          '[role=img][aria-label=Excluded]',
        );
        expect(excluded.length, 2);
        for (var i = 0; i < 2; i++) {
          final icon = excluded.item(i)! as web.HTMLElement;
          final text = icon.parentElement!.querySelector('span:not([role])')!;
          expect(
            web.window.getComputedStyle(text).textDecorationLine ==
                'line-through',
            i == 0,
          );
          expect(icon.style.borderRadius == '50%', i == 0);
        }
      },
    );
  }

  testClient('drawer math tracks the visual viewport and root text size', (
    tester,
  ) async {
    final resize = _viewport();
    final height = web.window.innerHeight.toDouble();
    final root = web.document.documentElement! as web.HTMLElement;
    final previous = root.style.fontSize;
    addTearDown(() => root.style.fontSize = previous);
    root.style.fontSize = '16px';
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: const ArcaneDrawer.right(
          id: 'reports',
          isOpen: true,
          focusTrap: false,
          width: 'clamp(120px, 100% - 2rem, 100vw)',
          height: 'min(100vh, calc(100% - 1rem))',
          child: Text('Reports'),
        ),
      ),
    );
    await pumpEventQueue();
    final element = web.document.getElementById('reports')!;
    for (final (visible, top, rem) in [
      (height, 0.0, 16),
      (height * .55, 32.0, 24),
      (height, 0.0, 32),
    ]) {
      root.style.fontSize = '${rem}px';
      await resize(visible, top, 1);
      final rect = element.getBoundingClientRect();
      expect(rect.width, closeTo(root.clientWidth - 2 * rem, 1));
      expect(rect.height, closeTo(visible - rem, 1));
      expect(rect.top, closeTo(top + rem / 2, 1));
    }
  });

  testClient(
    'the visible window bounds notifications and a viewport-sized drawer',
    (tester) async {
      final resize = _viewport();
      final height = web.window.innerHeight.toDouble();
      final manager = ToastManager();
      addTearDown(manager.dispose);
      manager.info('Saved', duration: 0);
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: Column(
            children: [
              const ArcaneDrawer.left(
                id: 'tall',
                isOpen: true,
                focusTrap: false,
                height: '100vh',
                child: Text('Details'),
              ),
              const ArcaneToast(
                message: 'First',
                position: ToastPosition.bottomLeft,
                duration: 0,
              ),
              ArcaneSonner(manager: manager),
            ],
          ),
        ),
      );
      await pumpEventQueue();
      web.DOMRect rect(String selector) =>
          web.document.querySelector(selector)!.getBoundingClientRect();
      for (final (visible, top) in [(height * .55, 32.0), (height, 0.0)]) {
        await resize(visible, top, 1);
        final drawer =
            web.document.getElementById('tall')! as web.HTMLDialogElement;
        expect(drawer.open, isTrue, reason: drawer.style.cssText);
        expect(
          rect('#tall').top,
          closeTo(top, 1),
          reason: drawer.style.cssText,
        );
        expect(rect('#tall').height, closeTo(visible, 1));
        expect(
          rect('[data-toast="bottomLeft"]').bottom,
          closeTo(top + visible - 12, 1),
        );
        expect(
          rect('[data-toast-stack="bottom"]').bottom,
          closeTo(top + visible - 20, 1),
        );
      }
    },
  );

  testClient('a popup follows visual viewport shifts without a window resize', (
    tester,
  ) async {
    final resize = _viewport();
    final height = web.window.innerHeight.toDouble();
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: Column(
          children: [
            SizedBox(height: height * .4),
            const ArcanePopover(
              trigger: Button(label: 'Options'),
              position: FloatingPosition.bottom,
              content: Text('Apply'),
            ),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    await BrowserDriver().press('Options');
    final trigger = web.document.querySelector('button')!;
    final popup = web.document.querySelector('[popover]')!;
    final anchor = trigger.getBoundingClientRect();
    expect(
      popup.getBoundingClientRect().top,
      greaterThanOrEqualTo(anchor.bottom),
    );
    await resize(anchor.bottom + 12, 0, 1);
    expect(popup.getBoundingClientRect().bottom, lessThanOrEqualTo(anchor.top));
    await resize(height, 0, 1);
    expect(
      popup.getBoundingClientRect().top,
      greaterThanOrEqualTo(anchor.bottom),
    );
  });

  testClient('loading and status animations pause outside the viewport', (
    tester,
  ) async {
    var width = 160.0;
    late void Function() resize;
    tester.pumpComponent(
      jaspr.StatefulBuilder(
        builder: (_, setState) {
          resize = () => setState(() => width = 200);
          return ArcaneApp(
            child: Theme(
              data: ArcaneTheme.shadcn,
              child: Column(
                children: [
                  const SizedBox(height: 3000),
                  ArcaneSkeleton(width: width, height: 20),
                  const ArcaneAvatarBadge.online(pulse: true),
                  const ArcaneSpinner(label: 'Fetching'),
                  const ProgressBar(
                    value: 0,
                    indeterminate: true,
                    label: 'Importing',
                  ),
                  AsciiFrame(
                    motif: '·',
                    alternateMotif: '✦',
                    child: SizedBox(width: width, height: 100),
                  ),
                  const SizedBox(height: 3000),
                ],
              ),
            ),
          );
        },
      ),
    );
    await pumpEventQueue();
    final scroll = web.document.scrollingElement!;
    final previous = scroll.scrollTop;
    addTearDown(() => scroll.scrollTop = previous);
    final nodes = web.document.querySelectorAll(
      '.arcane-pulse,.busy-spinner,.busy-bar,[data-motif]',
    );
    expect(nodes.length, 6);
    final all = [
      for (var i = 0; i < nodes.length; i++) nodes.item(i)! as web.Element,
    ];
    expect(all.map((node) => web.window.getComputedStyle(node).animationName), [
      'arcane-pulse',
      'arcane-avatar-pulse',
      'arcane-spin',
      'arcane-busy',
      'arcane-motif-fade',
      'arcane-motif-fade',
    ]);
    final reverse = web.window.getComputedStyle(all.last, '::before');
    expect(reverse.animationName, 'arcane-motif-swap');
    expect(reverse.animationDelay, '-2.5s');
    Future<void> verify(String state) async {
      List<String> states() => [
        for (final element in all)
          web.window.getComputedStyle(element).animationPlayState,
      ];
      for (int i = 0; i < 40 && !states().every((v) => v == state); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
      expect(states(), everyElement(state));
      expect(reverse.animationPlayState, state);
      expect(
        web.document.querySelector('[role=status][aria-label="Fetching"]'),
        isNotNull,
      );
      expect(
        web.document.querySelector('[role=progressbar][aria-busy=true]'),
        isNotNull,
      );
    }

    scroll.scrollTop = 0;
    expect(
      all.first.getBoundingClientRect().top,
      greaterThan(web.window.innerHeight),
    );
    await verify('paused');
    all.first.scrollIntoView();
    await verify('running');
    resize();
    await pumpEventQueue();
    expect(all.first.getBoundingClientRect().width, 200);
    expect(all.last.isConnected, isTrue);
    await verify('running');
    final badge = all[1];
    expect(badge.hasAttribute('data-avatar-badge'), isTrue);
    final animation = badge.getAnimations().toDart.single;
    animation.pause();
    animation.currentTime = 1000.toJS;
    final style = web.window.getComputedStyle(badge);
    expect(style.opacity, '1');
    expect(style.transform, isNot('none'));
    animation.play();
    scroll.scrollTop = 0;
    expect(
      all.first.getBoundingClientRect().top,
      greaterThan(web.window.innerHeight),
    );
    await verify('paused');
    all.first.scrollIntoView();
    await verify('running');
  });

  testClient('clipped text starts revealing only on entry', (tester) async {
    const label = 'Visible after scrolling';
    tester.pumpComponent(
      const ArcaneApp(
        child: AsciiMotionScope(
          intensity: .5,
          child: Column(
            children: [
              SizedBox(height: 3000),
              AsciiText(label),
              SizedBox(height: 600),
            ],
          ),
        ),
      ),
    );
    await pumpEventQueue();
    final element = web.document.querySelector(
      '[aria-label="Visible after scrolling"]',
    )!;
    expect(
      element.getBoundingClientRect().top,
      greaterThan(web.window.innerHeight),
    );
    await Future<void>.delayed(const Duration(milliseconds: 1250));
    expect(element.textContent, label);
    final scroll = web.document.scrollingElement!;
    final previous = scroll.scrollTop;
    addTearDown(() {
      scroll.scrollTop = previous;
    });
    element.scrollIntoView();
    for (var i = 0; i < 50 && element.textContent == label; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    expect(element.textContent, isNot(label));
    expect(element.getAttribute('aria-label'), label);
    for (var i = 0; i < 100 && element.textContent != label; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    expect(element.textContent, label);
  });

  testClient('scoped motion pauses and resumes the same clock', (tester) async {
    final samples = <double>[];
    final field = AsciiFieldController();
    tester.pumpComponent(
      ArcaneApp(services: memoryServices(), child: MotionProbe(samples, field)),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    Future<void> until(bool Function() ready) async {
      for (var n = 0; n < 100 && !ready(); n++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(ready(), isTrue, reason: 'samples $samples');
    }

    web.Element text() =>
        web.document.querySelector('[aria-label="Character reveal"]')!;
    text().scrollIntoView();
    await until(() => field.capture().isNotEmpty);
    final original = field.capture();
    expect(samples, [0]);
    await driver.press('Toggle effects');
    await until(
      () => samples.length >= 3 && text().textContent != 'Character reveal',
    );
    expect(samples[1], inInclusiveRange(.025, .0625));
    await until(() => field.capture() != original);
    await driver.press('Full intensity');
    final count = samples.length;
    await until(() => samples.length > count + 1);
    expect(samples.last - samples[samples.length - 2], greaterThan(.09));
    expect(samples.where((value) => value == 0), hasLength(1));
    await driver.press('Toggle effects');
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final stopped = samples.length;
    final paused = field.capture();
    await Future<void>.delayed(const Duration(milliseconds: 230));
    expect(samples, hasLength(stopped));
    expect(field.capture(), paused);
    expect(
      web.document
          .querySelector('[aria-label="Character reveal"]')!
          .textContent,
      'Character reveal',
    );
    await driver.press('Toggle effects');
    await until(() => samples.length > stopped);
  });

  testClient(
    'typed selector searches, clears and waits for parent acceptance',
    (tester) async {
      final events = <int?>[];
      tester.pumpComponent(
        ArcaneApp(services: memoryServices(), child: SelectorProbe(events)),
      );
      await pumpEventQueue();
      final driver = BrowserDriver();
      web.Element trigger() => web.document.querySelector('#stage-trigger')!;
      await driver.press('Choose a stage');
      expect(trigger().getAttribute('aria-expanded'), 'true');
      expect(trigger().getAttribute('aria-controls'), 'stage');
      web.HTMLInputElement search() =>
          web.document.querySelector('#stage input[type=search]')!
              as web.HTMLInputElement;
      search().value = 'REV';
      search().dispatchEvent(web.InputEvent('input'));
      await pumpEventQueue();
      web.NodeList options() =>
          web.document.querySelectorAll('#stage button[aria-pressed]');
      expect(options().length, 2);
      (options().item(1)! as web.HTMLButtonElement).click();
      await pumpEventQueue();
      expect(trigger().textContent, 'Review');
      expect(trigger().getAttribute('aria-expanded'), 'false');
      await driver.press('Stage, Review');
      expect(search().value, isEmpty);
      expect(
        (options().item(1)! as web.Element).getAttribute('aria-pressed'),
        'true',
      );
      await driver.press('Done');
      expect(trigger().textContent, 'Review');
      await driver.press('Clear Stage');
      expect(trigger().textContent, 'Choose a stage');
      expect(events, [12, 13, null]);
    },
  );

  testClient('external choices and notification actions stay parent-owned', (
    tester,
  ) async {
    final events = <String>[];
    tester.pumpComponent(
      ArcaneApp(services: memoryServices(), child: ChoiceProbe(events)),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    await driver.press('Morning');
    final search =
        web.document.querySelector('dialog input[type=search]')!
            as web.HTMLInputElement;
    search.value = 'pm';
    search.dispatchEvent(web.InputEvent('input'));
    await pumpEventQueue();
    await driver.expectText('Late shift');
    expect(web.document.body!.textContent, isNot(contains('Overnight')));
    final field =
        web.document.querySelector('dialog input[type=checkbox]')!
            as web.HTMLInputElement;
    field.click();
    await pumpEventQueue();
    await driver.press('Close');
    await driver.press('2 selected');
    await driver.press('Close');
    await driver.press('Clear selection');
    final stack = web.document.querySelector('[data-toast-stack=bottom]')!;
    expect(stack.textContent, isNot(contains('Deferred')));
    expect(
      stack.textContent!.indexOf('Waiting'),
      lessThan(stack.textContent!.indexOf('Cleared')),
    );
    await driver.press('Inspect');
    await driver.expectText('Cleared');
    await driver.press('Dismiss');
    expect(web.document.querySelector('[data-toast-stack]'), isNull);
    expect(events, ['option 2', 'clear', 'action', 'dismiss']);
  });

  testClient('parent-owned pickers navigate, cancel, confirm and clear', (
    tester,
  ) async {
    final events = <String>[];
    tester.pumpComponent(
      ArcaneApp(services: memoryServices(), child: PickerProbe(events)),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    await driver.press('Review day 7');
    await driver.press('Next');
    await driver.expectText('2026 / 5');
    await driver.press('12');
    await driver.press('Clear date');
    await driver.expectText('Choose review');
    for (final action in ['Cancel', 'Confirm']) {
      await driver.press('12:15 AM');
      final fields = web.document.querySelectorAll(
        'dialog [data-select-trigger]',
      );
      expect(fields.length, 3);
      final period = fields.item(2)! as web.HTMLButtonElement;
      expect(period.value, 'AM');
      await chooseOption(period, 'PM');
      await driver.press(action);
    }
    await driver.expectText('12:15 PM');
    await driver.press('Clear time');
    await driver.expectText('Choose hour');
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
  });

  testClient(
    'indexed FAQ waits for the parent and keeps the requested rows open',
    (tester) async {
      final requests = <(int, bool)>[];
      tester.pumpComponent(
        ArcaneApp(services: memoryServices(), child: AccordionProbe(requests)),
      );
      await pumpEventQueue();
      final press = BrowserDriver().press;
      web.HTMLButtonElement row(int index) =>
          web.document.querySelectorAll('button[aria-expanded]').item(index)!
              as web.HTMLButtonElement;
      void expanded(bool first, bool second) {
        expect(row(0).getAttribute('aria-expanded'), '$first');
        expect(row(1).getAttribute('aria-expanded'), '$second');
        for (final (name, visible) in [('First', first), ('Second', second)]) {
          expect(
            web.document.body!.textContent!.contains('$name answer'),
            visible,
          );
        }
      }

      expanded(true, false);
      for (final (index, color) in [
        (0, 'rgb(119, 51, 17)'),
        (1, 'rgb(17, 68, 119)'),
      ]) {
        final badge = row(index).querySelector('[data-badge]')!;
        expect(badge.textContent, index == 0 ? 'A' : 'B');
        expect(
          web.window.getComputedStyle(row(index).lastElementChild!).color,
          color,
        );
      }
      row(1).click();
      await pumpEventQueue();
      expanded(true, false);
      await press('Apply request');
      expanded(true, true);
      row(0).click();
      await pumpEventQueue();
      await press('Apply request');
      expanded(false, true);
      expect(requests, [(1, true), (0, false)]);
    },
  );

  testClient('physical gaps and keyed state survive wrap direction changes', (
    tester,
  ) async {
    final log = <String>[];
    tester.pumpComponent(
      ArcaneApp(services: memoryServices(), child: WrapProbe(log)),
    );
    await pumpEventQueue();
    final press = BrowserDriver().press;
    await press('A 0 ShadCN');
    for (final rtl in [false, true]) {
      for (final reverse in [false, true]) {
        for (final vertical in [false, true]) {
          final cells = web.document
              .querySelector('div[style*="flex-wrap"]')!
              .children;
          expect(cells.length, 3);
          final origin = cells.item(0)!.getBoundingClientRect();
          (num, num) offset(int i) {
            final rect = cells.item(i)!.getBoundingClientRect();
            return (rect.x - origin.x, rect.y - origin.y);
          }

          final dx = rtl ? -157 : 157;
          final dy = reverse ? -65 : 65;
          expect(offset(1), vertical ? (0, dy) : (reverse ? -dx : dx, 0));
          expect(offset(2), vertical ? (dx, 0) : (0, 65));
          expect(web.document.body!.textContent, contains('A 1 ShadCN'));
          await press('Next layout');
        }
      }
    }
    expect(log.where((entry) => entry == 'init A'), hasLength(1));
  });

  testClient('controlled tabs keep the parent selection until accepted', (
    tester,
  ) async {
    final requests = <int>[];
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: ControlledTabsProbe(requests),
      ),
    );
    await pumpEventQueue();
    final press = BrowserDriver().press;
    void panel(String? label) {
      expect(
        web.document.querySelector('[role=tabpanel]')?.textContent,
        label == null ? null : '$label panel',
      );
      final selected = web.document.querySelector(
        '[role=tab][aria-selected=true]',
      );
      expect(selected?.textContent, label);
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
    expect(
      web.document.querySelector('[role=tab][tabindex="0"]')!.textContent,
      'Last',
    );
    await press('Clear');
    panel(null);
    expect(requests, [0, 2]);
  });

  testClient('short buttons and links honor the theme target in both axes', (
    tester,
  ) async {
    const theme = ArcaneTheme(
      'Large targets',
      columns: Adaptive(compact: 1),
      targetSize: 64,
      controls: ControlConfig(paddingX: 2),
    );
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: Theme(
          data: theme,
          child: Row(
            children: [
              Button(label: 'X', size: ButtonSize.sm, onPressed: () {}),
              const Button(label: 'Y', size: ButtonSize.sm, href: '/gallery'),
            ],
          ),
        ),
      ),
    );
    await pumpEventQueue();
    for (final selector in ['button', 'a']) {
      final element = web.document.querySelector(selector)!;
      final bounds = element.getBoundingClientRect();
      expect(bounds.width, greaterThanOrEqualTo(64), reason: selector);
      expect(bounds.height, greaterThanOrEqualTo(64), reason: selector);
    }
  });
  testClient(
    'control sizes, focus, labels and seeded semantic colors reach the DOM',
    (tester) async {
      final theme = ArcaneTheme(
        'Sample',
        columns: const Adaptive(compact: 1),
        colors: Palette.fromSeed(const ThemeSeed(primary: 0xff2563eb)),
        controls: const ControlConfig(
          heightMd: 56,
          heightLg: 64,
          paddingX: 19,
          fontSize: 18,
          labelGap: 13,
        ),
        motion: const MotionConfig(
          base: MotionTiming(Duration(milliseconds: 250), Easing.easeInOut),
        ),
      );
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: Theme(
            data: theme,
            child: Collection(
              children: [
                Button(
                  label: 'Apply',
                  variant: ButtonVariant.success,
                  onPressed: () {},
                ),
                const ArcaneFormField(
                  children: [ArcaneFieldLabel('Name'), TextInput()],
                ),
                const ArcaneSelect(
                  label: 'Team',
                  size: ComponentSize.lg,
                  options: [],
                ),
              ],
            ),
          ),
        ),
      );
      await pumpEventQueue();
      web.CSSStyleDeclaration style(String selector) =>
          web.window.getComputedStyle(web.document.querySelector(selector)!);
      for (final selector in ['button', 'input', '[data-select-trigger]']) {
        final css = style(selector);
        expect(css.fontSize, '18px');
        expect(css.paddingLeft, '19px');
        expect(
          css.minHeight,
          selector == '[data-select-trigger]' ? '64px' : '56px',
        );
      }
      expect(style('.field-layout').gap, '13px');
      expect(style('button').backgroundColor, 'rgb(34, 197, 94)');
      expect(style('button').transitionDuration, contains('0.25s'));
      expect(style('button').transitionTimingFunction, contains('ease-in-out'));
      (web.document.querySelector('input')! as web.HTMLInputElement).focus();
      expect(style('input').outlineColor, 'rgb(37, 99, 235)');
    },
  );
  testClient('Enter accepts the last command edit before repaint', (
    tester,
  ) async {
    final events = <String>[];
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: ArcaneCommand(
          isOpen: true,
          onClose: () => events.add('close'),
          groups: [
            CommandGroup(
              items: [
                CommandItem(
                  label: 'Overview',
                  onSelect: () => events.add('overview'),
                ),
                CommandItem(
                  label: 'Details',
                  onSelect: () => events.add('details'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    final field =
        web.document.querySelector('dialog input')! as web.HTMLInputElement;
    field.value = 'det';
    field.dispatchEvent(web.InputEvent('input'));
    field.dispatchEvent(
      web.KeyboardEvent('keydown', web.KeyboardEventInit(key: 'Enter')),
    );
    await pumpEventQueue();
    expect(events, ['details', 'close']);
  });

  for (final mode in ['animated', 'disabled', 'reduced']) {
    testClient('command entrance $mode preserves search focus', (tester) async {
      const theme = ArcaneTheme(
        'Sample',
        columns: Adaptive(compact: 1),
        motion: MotionConfig(
          slow: MotionTiming(Duration(milliseconds: 400), Easing.linear),
        ),
      );
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: Theme(
            data: theme.preferences(reduceMotion: mode == 'reduced'),
            child: ArcaneCommand(
              isOpen: true,
              animate: mode != 'disabled',
              groups: const [],
            ),
          ),
        ),
      );
      await pumpEventQueue();
      final dialog = web.document.querySelector('dialog')!;
      expect(web.document.activeElement, dialog.querySelector('input'));
      final style = web.window.getComputedStyle(dialog);
      expect(
        style.animationName,
        mode == 'animated' ? 'arcane-panel-in' : 'none',
      );
      expect(style.animationDuration, mode == 'animated' ? '0.4s' : '0s');
    });
  }

  for (final rtl in [false, true]) {
    testClient(
      'wrapped and scrolling counters keep both ends reachable, rtl=$rtl',
      (tester) async {
        tester.pumpComponent(
          ArcaneApp(
            services: memoryServices(),
            child: SizedBox(
              width: 120,
              child: ArcaneDirection(
                value: rtl
                    ? ArcaneDirectionValue.rtl
                    : ArcaneDirectionValue.ltr,
                children: const [
                  ArcaneSlotCounterRow(
                    counters: [
                      ArcaneSlotCounter(label: 'First', fixedValue: 12345),
                      ArcaneSlotCounter(label: 'Second', fixedValue: 12345),
                    ],
                    gap: 24,
                  ),
                  ArcaneSlotCounterRow(
                    wrap: false,
                    counters: [
                      ArcaneSlotCounter(label: 'Start', fixedValue: 12345),
                      ArcaneSlotCounter(label: 'End', fixedValue: 67890),
                    ],
                    gap: 24,
                  ),
                ],
              ),
            ),
          ),
        );
        await pumpEventQueue();
        web.Element reading(String label) =>
            web.document.querySelector('[aria-label^="$label "]')!;
        final first = reading('First').getBoundingClientRect();
        final second = reading('Second').getBoundingClientRect();
        expect(second.top - first.bottom, closeTo(24, 1));
        final start = reading('Start');
        final end = reading('End');
        final viewport = start.closest('[style*="overflow-x: auto"]')!;
        final bounds = viewport.getBoundingClientRect();
        expect(viewport.scrollWidth, greaterThan(viewport.clientWidth));
        expect(
          start.getBoundingClientRect().left,
          greaterThanOrEqualTo(bounds.left - 1),
        );
        expect(
          start.getBoundingClientRect().right,
          lessThanOrEqualTo(bounds.right + 1),
        );
        viewport.scrollLeft = (rtl ? -1 : 1) * viewport.scrollWidth.toDouble();
        expect(
          end.getBoundingClientRect().left,
          greaterThanOrEqualTo(bounds.left - 1),
        );
        expect(
          end.getBoundingClientRect().right,
          lessThanOrEqualTo(bounds.right + 1),
        );
        expect(
          end.getBoundingClientRect().top,
          closeTo(start.getBoundingClientRect().top, 1),
        );
      },
    );
  }

  testClient(
    'expanding cards respond to pointer, focus, Escape and independent actions',
    (tester) async {
      var calls = 0;
      final routes = <Uri>[];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: SizedBox(
            width: 680,
            child: ArcaneFlexiCards(
              transitionDuration: 0,
              gap: 20,
              items: [
                FlexiCardItem(
                  icon: ArcaneIcon.save(),
                  shortText: 'Notes',
                  longText: 'Keep a draft',
                ),
                FlexiCardItem(
                  icon: ArcaneIcon.house(),
                  shortText: 'Home',
                  longText: 'Open workspace',
                  href: '/home',
                  onNavigate: routes.add,
                  onTap: () => calls++,
                  footer: Button(label: 'Help', onPressed: () => calls++),
                ),
              ],
            ),
          ),
        ),
      );
      await pumpEventQueue();
      web.HTMLElement tile(int index) =>
          web.document.querySelector('[data-flexi-card="$index"]')!
              as web.HTMLElement;
      double width(int index) => tile(index).getBoundingClientRect().width;
      final toggle = tile(0).querySelector('button')! as web.HTMLButtonElement;
      expect(width(0), closeTo(width(1), 1));
      void enter(String type) => tile(0).dispatchEvent(
        web.PointerEvent(
          'pointerenter',
          web.PointerEventInit(pointerType: type),
        ),
      );
      enter('touch');
      await pumpEventQueue();
      expect(tile(0).hasAttribute('data-active'), isFalse);
      enter('mouse');
      await pumpEventQueue();
      expect(width(0), greaterThan(width(1)));
      tile(0).dispatchEvent(web.PointerEvent('pointerleave'));
      await pumpEventQueue();
      expect(width(0), closeTo(width(1), 1));
      toggle.click();
      await pumpEventQueue();
      expect(toggle.getAttribute('aria-pressed'), 'true');
      final link = tile(1).querySelector('a')! as web.HTMLAnchorElement;
      link.focus();
      await pumpEventQueue();
      expect(web.document.activeElement, link);
      expect(width(1), greaterThan(width(0)));
      link.click();
      await pumpEventQueue();
      expect(routes.map((uri) => uri.path), ['/home']);
      expect(calls, 0);
      final help = tile(1).querySelector('button')! as web.HTMLButtonElement;
      help.focus();
      help.click();
      await pumpEventQueue();
      expect(calls, 1);
      expect(routes, hasLength(1));
      help.dispatchEvent(
        web.KeyboardEvent(
          'keydown',
          web.KeyboardEventInit(key: 'Escape', bubbles: true),
        ),
      );
      await pumpEventQueue();
      expect(width(0), closeTo(width(1), 1));
      expect(toggle.getAttribute('aria-pressed'), 'false');
    },
  );

  testClient('NeuComic flexi cards keep one full-height action when expanded', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: Theme(
          data: ArcaneTheme.neuComic,
          child: SizedBox(
            width: 520,
            child: ArcaneFlexiCards(
              transitionDuration: 0,
              items: [
                FlexiCardItem(
                  icon: ArcaneIcon.house(),
                  shortText: 'Structure',
                  longText: 'Group sections.',
                ),
                FlexiCardItem(
                  icon: ArcaneIcon.save(),
                  shortText: 'Details',
                  longText: 'Adjust alignment and spacing across each section.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await pumpEventQueue();
    final tile = web.document.querySelector('[data-flexi-card="0"]')!;
    tile.dispatchEvent(
      web.PointerEvent(
        'pointerenter',
        web.PointerEventInit(pointerType: 'mouse'),
      ),
    );
    await pumpEventQueue();
    final action = tile.querySelector('button')!;
    expect(tile.hasAttribute('data-active'), isTrue);
    expect(
      action.getBoundingClientRect().height,
      closeTo(tile.clientHeight, 1),
    );
    // Synthetic pointer events expand the tile without triggering CSS :hover.
    final style = web.window.getComputedStyle(action);
    expect(style.getPropertyValue('--control-hover').trim(), 'none');
  });

  testClient(
    'card locks, equal widths and motion preferences survive narrow parents',
    (tester) async {
      final items = [
        for (final name in ['One', 'Two'])
          FlexiCardItem(
            icon: ArcaneIcon.save(),
            shortText: name,
            longText: 'Review the notes',
          ),
      ];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: Theme(
            data: ArcaneTheme.shadcn.preferences(reduceMotion: true),
            child: Collection(
              children: [
                SizedBox(
                  width: 320,
                  child: ArcaneFlexiCards(
                    items: items,
                    scaleHeight: true,
                    widthPreLock: 275,
                    widthPostLock: 400,
                    heightPreLock: 152,
                    heightPostLock: 210,
                  ),
                ),
                SizedBox(
                  width: 600,
                  child: ArcaneFlexiCardsSimple(items: items),
                ),
              ],
            ),
          ),
        ),
      );
      await pumpEventQueue();
      web.HTMLElement card(int index) =>
          web.document.querySelectorAll('[data-flexi-card]').item(index)!
              as web.HTMLElement;
      expect(card(0).getBoundingClientRect().width, 275);
      expect(
        card(1).getBoundingClientRect().top,
        greaterThan(card(0).getBoundingClientRect().bottom),
      );
      (card(0).querySelector('button')! as web.HTMLButtonElement).click();
      (card(2).querySelector('button')! as web.HTMLButtonElement).click();
      await pumpEventQueue();
      expect(card(0).getBoundingClientRect().width, 320);
      expect(card(0).getBoundingClientRect().height, 210);
      final style = web.window.getComputedStyle(card(0));
      expect(style.transitionDuration, '0s');
      expect(style.transform, 'none');
      expect(
        card(2).getBoundingClientRect().width,
        card(3).getBoundingClientRect().width,
      );
    },
  );

  testClient('counter announces settled values and honors reduced motion', (
    tester,
  ) async {
    final changes = <int>[];
    final reduced = <int>[];
    ArcaneSlotCounter counter(String title, List<int> events) =>
        ArcaneSlotCounter(
          minValue: 5,
          maxValue: 9,
          label: title,
          suffix: 'ms',
          basePauseSeconds: 0,
          randomPauseSeconds: 0,
          spinDurationMs: 80,
          spinIntervalMs: 20,
          onValueChange: events.add,
        );
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: Collection(
          children: [
            counter('Active', changes),
            Theme(
              data: ArcaneTheme.shadcn.preferences(reduceMotion: true),
              child: counter('Reduced', reduced),
            ),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    // Earlier interactions can leave the test viewport scrolled. Offscreen
    // counters deliberately suspend their animation and announcements.
    final active = web.document.querySelector('[aria-label^="Active "]')!;
    active.scrollIntoView();
    final rect = active.getBoundingClientRect();
    expect(rect.bottom, greaterThan(0));
    expect(rect.top, lessThan(web.window.innerHeight));
    for (int i = 0; i < 80 && changes.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    expect(changes, isNotEmpty);
    expect(reduced, isEmpty);
    expect(web.document.querySelector('[aria-label="Reduced 5ms"]'), isNotNull);
    expect(
      web.document.querySelector('[aria-label="Active ${changes.last}ms"]'),
      isNotNull,
    );
  });

  testClient('account changes rebuild guards and replace the typed route', (
    tester,
  ) async {
    final account = _BrowserAccount();
    final history = MemoryHistory(Uri.parse('/reports'));
    final visits = <String>[];
    final router = Router<String>(
      history: history,
      initial: '/reports',
      parse: (uri) => uri.path,
      encode: Uri.parse,
      onChanged: visits.add,
    );
    addTearDown(() async {
      router.dispose();
      history.dispose();
      await account.updates.close();
    });
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: ArcaneAuthProvider(
          source: account,
          router: router,
          child: Collection(
            children: [
              AuthGuard(
                loadingIndicator: const Text('Checking profile'),
                child: Builder(
                  builder: (c) => Text(c.currentUser!.displayName!),
                ),
              ),
              const GuestGuard(child: Text('Register here')),
            ],
          ),
        ),
      ),
    );
    await pumpEventQueue();
    String body() => web.document.body!.textContent ?? "";
    expect(body(), contains('Checking profile'));
    expect(body(), isNot(contains('Register here')));
    expect(visits, isEmpty);
    account.updates.add(const AuthState.unauthenticated());
    await pumpEventQueue();
    expect(body(), contains('Register here'));
    expect(router.current, '/login');
    const user = AuthUser(uid: 'same', displayName: 'First name');
    account.updates.add(const AuthState.authenticated(user));
    await pumpEventQueue();
    expect(body(), contains('First name'));
    expect(body(), isNot(contains('Register here')));
    account.updates.add(
      AuthState.authenticated(user.copyWith(displayName: 'New name')),
    );
    await pumpEventQueue();
    expect(body(), contains('New name'));
    expect(visits, ['/login', '/dashboard']);
    expect(history.snapshot(), ['/dashboard']);
  });

  testClient(
    'breadcrumb routing preserves modified links and explicit actions',
    (tester) async {
      final visits = <String>[];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: Theme(
            data: ArcaneTheme.shadcn,
            child: Collection(
              children: [
                ArcaneBreadcrumbs(
                  showHomeIcon: true,
                  size: BreadcrumbSize.lg,
                  customSeparator: const Text('·'),
                  onNavigate: (uri) => visits.add(uri.toString()),
                  items: const [
                    BreadcrumbItem(label: 'Home', href: '#/home'),
                    BreadcrumbItem(label: 'Current', href: '/ignored'),
                  ],
                ),
                ArcaneBreadcrumbs(
                  label: 'Document path',
                  showHomeIcon: true,
                  onNavigate: (uri) => visits.add('unexpected'),
                  onItemClick: (item, index) =>
                      visits.add('$index ${item.label}'),
                  items: [
                    BreadcrumbItem(
                      label: 'Parent',
                      href: '#/parent',
                      icon: ArcaneIcon.layers(),
                    ),
                    const BreadcrumbItem(label: 'Folder'),
                    const BreadcrumbItem(label: 'Here'),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await pumpEventQueue();
      final nav = web.document.querySelector('nav[aria-label="Breadcrumb"]')!;
      final link = nav.querySelector('a')! as web.HTMLAnchorElement;
      expect(link.getAttribute('href'), '#/home');
      expect(link.textContent, contains(ArcaneIcon.house().character));
      expect(link.getBoundingClientRect().height, greaterThanOrEqualTo(44));
      expect(web.window.getComputedStyle(link).fontSize, '16px');
      expect(
        nav.querySelector('[aria-current="page"]')!.textContent,
        'Current',
      );
      expect(nav.querySelector('[inert]')!.textContent, '·');
      expectModifiedLink(link);
      expect(visits, isEmpty);
      link.click();
      final path = web.document.querySelector(
        'nav[aria-label="Document path"]',
      )!;
      final parent = path.querySelector('a')! as web.HTMLAnchorElement;
      expect(parent.textContent, contains(ArcaneIcon.layers().character));
      expect(parent.textContent, isNot(contains(ArcaneIcon.house().character)));
      parent.click();
      (path.querySelector('button')! as web.HTMLButtonElement).click();
      (path.querySelector('[aria-current]')! as web.HTMLElement).click();
      expect(visits, ['#/home', '0 Parent', '1 Folder']);
    },
  );

  testClient(
    'local card navigation preserves modified clicks and external links',
    (tester) async {
      final routes = <Uri>[];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: Collection(
            children: [
              Card.interactive(
                href: '#reports',
                onNavigate: routes.add,
                child: const Text('Reports'),
              ),
              Card.elevated(
                href: 'https://example.org',
                isExternal: true,
                onNavigate: routes.add,
                child: const Text('External'),
              ),
            ],
          ),
        ),
      );
      await pumpEventQueue();
      final link =
          web.document.querySelector('a[href="#reports"]')!
              as web.HTMLAnchorElement;
      final other =
          web.document.querySelector('a[target="_blank"]')!
              as web.HTMLAnchorElement;
      expect(other.rel, contains('noopener'));
      expectModifiedLink(link);
      expect(routes, isEmpty);
      link.click();
      expect(routes.single.fragment, 'reports');
    },
  );

  testClient('custom pages expose only the supplied destinations', (
    tester,
  ) async {
    final changes = <int>[];
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: ArcanePagination(
          currentPage: 4,
          totalPages: 9,
          pageNumbers: const [2, null, 4, 8],
          showFirstLast: false,
          showPrevNext: false,
          onPageChange: changes.add,
        ),
      ),
    );
    await pumpEventQueue();
    final doc = web.document;
    expect(doc.querySelectorAll('button').length, 3);
    expect(doc.querySelector('[aria-current=page]')!.textContent, '4');
    expect(doc.body!.textContent, contains('…'));
    await BrowserDriver().press('Page 4');
    await BrowserDriver().press('Page 8');
    expect(changes, [8]);
  });

  testClient(
    'control names, form associations and current page survive rendering',
    (tester) async {
      final calls = <bool>[];
      final pages = <int>[];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: Collection(
            children: [
              ArcaneCheckbox.warning(
                id: 'mark',
                checked: true,
                group: 'jobs',
                value: 'daily',
                ariaLabel: 'Mark task',
                description: 'Runs daily',
                onChanged: calls.add,
              ),
              ArcaneToggleSwitch.success(
                id: 'notify',
                value: false,
                labelLeft: true,
                label: 'Notify team',
                group: 'alerts',
                itemValue: 'push',
                onChanged: calls.add,
              ),
              ArcaneFormField(
                disabled: true,
                invalid: true,
                children: [
                  const ArcaneFieldLabel('Private'),
                  ArcaneFieldContent(
                    children: [
                      ArcaneToggleSwitch.destructive(
                        id: 'private',
                        value: true,
                        onChanged: calls.add,
                      ),
                      const ArcaneFieldDescription('Owners only'),
                    ],
                  ),
                ],
              ),
              ArcanePagination(
                currentPage: 10,
                totalPages: 30,
                onPageChange: pages.add,
              ),
              ArcanePagination.simple(
                currentPage: 4,
                totalPages: 4,
                onPageChange: pages.add,
              ),
            ],
          ),
        ),
      );
      await pumpEventQueue();
      web.HTMLInputElement input(String id) =>
          web.document.getElementById(id)! as web.HTMLInputElement;
      final mark = input('mark');
      expect((mark.name, mark.value, mark.checked), ('jobs', 'daily', true));
      expect(mark.getAttribute('aria-label'), 'Mark task');
      expect(
        web.document
            .getElementById(mark.getAttribute('aria-describedby')!)!
            .textContent,
        'Runs daily',
      );
      final toggle = input('notify');
      expect(
        (toggle.name, toggle.value, toggle.getAttribute('role')),
        ('alerts', 'push', 'switch'),
      );
      expect(toggle.previousSibling!.textContent, 'Notify team');
      final locked = input('private');
      expect(locked.disabled, isTrue);
      expect(locked.getAttribute('aria-invalid'), 'true');
      expect(locked.getAttribute('aria-describedby'), 'private-description');
      expect(
        web.document.querySelector('label[for="private"]')!.textContent,
        'Private',
      );
      mark.click();
      toggle.click();
      locked.click();
      expect(calls, [false, true]);
      expect(
        web.document.querySelector('[aria-current=page]')!.textContent,
        '10',
      );
      expect(web.document.body!.textContent, contains('Page 4 of 4'));
      await BrowserDriver().press('Last page');
      await BrowserDriver().press('← Previous');
      await BrowserDriver().press('Next →');
      expect(pages, [30, 3]);
    },
  );

  for (final rtl in [false, true]) {
    testClient('sheet direction and drawer geometry, rtl=$rtl', (tester) async {
      const content = Text('Details');
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneDirection(
            value: rtl ? ArcaneDirectionValue.rtl : ArcaneDirectionValue.ltr,
            children: const [
              ArcaneSheet.end(
                id: 'end',
                isOpen: true,
                maxWidth: 280,
                child: content,
                title: 'Changes',
                titleTrailing: Text('Details link'),
              ),
              ArcaneSheet(
                id: 'start',
                isOpen: true,
                position: SheetPosition.start,
                size: SheetSize.sm,
                child: content,
              ),
              ArcaneSheet(
                id: 'physical-left',
                isOpen: true,
                position: SheetPosition.left,
                size: SheetSize.sm,
                maxWidth: 228,
                child: content,
              ),
              ArcaneSheet(
                id: 'physical-right',
                isOpen: true,
                position: SheetPosition.right,
                size: SheetSize.sm,
                maxWidth: 228,
                child: content,
              ),
              ArcaneDrawer.left(
                id: 'left',
                isOpen: true,
                width: '40%',
                child: content,
              ),
              ArcaneDrawer.right(
                id: 'right',
                isOpen: true,
                width: '240px',
                child: content,
              ),
              ArcaneDrawer.right(
                id: 'formula',
                isOpen: true,
                width: 'clamp(240px, 50vw + .5rem, 480px)',
                height: 'calc(100% - min(50vh, 12rem))',
                child: content,
              ),
              ArcaneDrawer.left(
                id: 'viewport',
                isOpen: true,
                width: '50vh',
                height: '25vw',
                child: content,
              ),
              ArcaneDrawer.right(
                id: 'clamped',
                isOpen: true,
                width: '200vmax',
                height: '50vmin',
                child: content,
              ),
              ArcaneDrawer.bottom(
                id: 'lower',
                isOpen: true,
                height: '25%',
                child: content,
              ),
              ArcaneSheet.top(
                id: 'top',
                isOpen: true,
                size: SheetSize.md,
                child: content,
              ),
              ArcaneSheet.bottom(
                id: 'bottom',
                isOpen: true,
                size: SheetSize.sm,
                showBackdrop: false,
                child: content,
              ),
            ],
          ),
        ),
      );
      await pumpEventQueue();
      web.Element element(String id) => web.document.getElementById(id)!;
      web.DOMRect rect(String id) => element(id).getBoundingClientRect();
      final width = web.document.documentElement!.clientWidth;
      final height = web.document.documentElement!.clientHeight;
      expect(rect('end').width, closeTo(280, 1));
      expect(element('end').textContent, contains('Details link'));
      expect(rect('start').width, closeTo(320, 1));
      expect(rect(rtl ? 'end' : 'start').left, closeTo(0, 1));
      expect(rect(rtl ? 'start' : 'end').right, closeTo(width, 1));
      expect(rect('physical-left').left, closeTo(0, 1));
      expect(rect('physical-right').right, closeTo(width, 1));
      for (final id in ['physical-left', 'physical-right']) {
        expect(rect(id).width, closeTo(228, 1));
        expect(element(id).querySelector('[data-sheet-handle]'), isNull);
      }
      expect(rect('left').left, closeTo(0, 1));
      expect(rect('left').width, closeTo(width * .4, 1));
      expect(rect('right').right, closeTo(width, 1));
      expect(rect('right').width, closeTo(240, 1));
      expect(rect('formula').right, closeTo(width, 1));
      expect(
        rect('formula').width,
        closeTo((web.window.innerWidth * .5 + 8).clamp(240, 480), 1),
      );
      expect(
        rect('formula').height,
        closeTo(height - (web.window.innerHeight * .5).clamp(0, 192), 1),
      );
      expect(rect('viewport').width, closeTo(web.window.innerHeight * .5, 1));
      expect(rect('viewport').height, closeTo(web.window.innerWidth * .25, 1));
      expect(rect('clamped').width, closeTo(width, 1));
      final shortest = web.window.innerHeight < web.window.innerWidth
          ? web.window.innerHeight
          : web.window.innerWidth;
      expect(rect('clamped').height, closeTo(shortest * .5, 1));
      expect(rect('lower').top, closeTo(height * .75, 1));
      expect(rect('top').top, closeTo(0, 1));
      expect(rect('top').height, closeTo(height * .5, 1));
      expect(rect('bottom').bottom, closeTo(height, 1));
      expect(rect('bottom').height, closeTo(height * .3, 1));
      expect(element('bottom').querySelector('[data-sheet-handle]'), isNotNull);
      expect(element('top').querySelector('[data-sheet-handle]'), isNull);
      expect(element('bottom').querySelector('button'), isNull);
      expect(
        web.window
            .getComputedStyle(element('bottom'), '::backdrop')
            .backgroundColor,
        'rgba(0, 0, 0, 0)',
      );
    });
  }
  for (final trap in [false, true]) {
    for (final restore in [false, true]) {
      for (final conditional in [false, true]) {
        testClient('command trap=$trap restore=$restore removed=$conditional', (
          tester,
        ) async {
          tester.pumpComponent(
            ArcaneApp(
              services: memoryServices(),
              child: _PanelDemo(
                trap: trap,
                restore: restore,
                conditional: conditional,
              ),
            ),
          );
          await pumpEventQueue();
          final buttons = web.document.querySelectorAll('button');
          final trigger = buttons.item(0)! as web.HTMLElement;
          final outside = buttons.item(1)! as web.HTMLElement;
          trigger.focus();
          trigger.click();
          await pumpEventQueue();
          final dialog =
              web.document.querySelector('#find')! as web.HTMLDialogElement;
          expect(dialog.open, isTrue);
          expect(dialog.matches(':modal'), trap);
          expect(dialog.textContent, isNot(contains('Esc Close')));
          final search =
              dialog.querySelector('input[type=search]')!
                  as web.HTMLInputElement;
          expect(web.document.activeElement, search);
          search.value = 'test';
          search.dispatchEvent(web.InputEvent('input'));
          await pumpEventQueue();
          expect(web.document.activeElement, search);
          final escape = web.KeyboardEvent(
            'keydown',
            web.KeyboardEventInit(
              key: 'Escape',
              bubbles: true,
              cancelable: true,
            ),
          );
          search.dispatchEvent(escape);
          expect(escape.defaultPrevented, isTrue);
          final cancel = web.Event('cancel', web.EventInit(cancelable: true));
          dialog.dispatchEvent(cancel);
          await pumpEventQueue();
          expect(cancel.defaultPrevented, isTrue);
          expect(search.value, 'test');
          expect(dialog.open, isTrue);
          outside.focus();
          expect(web.document.activeElement == outside, !trap);
          search.focus();
          await BrowserDriver().press('Close');
          expect(web.document.querySelector('#find[open]'), isNull);
          expect(web.document.activeElement == trigger, restore);
          if (!trap) {
            trigger.click();
            await pumpEventQueue();
            outside.focus();
            outside.click();
            await pumpEventQueue();
            expect(web.document.querySelector('#find[open]'), isNull);
            expect(web.document.activeElement, outside);
          }
        });
      }
    }
  }
  testClient(
    'gallery clears the preview on failure and accepts a replacement',
    (tester) async {
      tester.pumpComponent(
        ArcaneApp(services: memoryServices(), child: const _Cover()),
      );
      final driver = BrowserDriver();
      await pumpEventQueue();
      for (final valid in [false, true, false]) {
        web.HTMLImageElement? image;
        for (var i = 0; i < 60; i++) {
          image = web.document.querySelector(
            'img[data-thumbhash]',
          ) as web.HTMLImageElement?;
          image?.scrollIntoView();
          if (image != null &&
              image.complete &&
              image.style.backgroundImage.isEmpty &&
              (image.naturalWidth > 0) == valid) {
            break;
          }
          await Future<void>.delayed(const Duration(milliseconds: 16));
        }
        expect(image!.complete, isTrue);
        expect(image.style.backgroundImage, isEmpty);
        expect(image.alt, valid ? reviewCover.alt : 'Unavailable');
        expect(image.naturalWidth > 0, valid);
        expect(web.document.querySelectorAll('img[data-thumbhash]').length, 1);
        await driver.press('Swap photo');
      }
    },
  );

  testClient('gallery captions fit above media on a measured board', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: const Theme(
          data: ArcaneTheme.ascii,
          child: SizedBox(
            width: 260,
            child: ArcaneGallery(
              ariaLabel: 'Artwork',
              draggableTiles: true,
              packing: true,
              tiles: [
                ArcaneGalleryTile(
                  dragId: 'one',
                  title: 'Lake',
                  meta: 'A winter sunset with a long caption that wraps onto several lines',
                  media: ArcaneGalleryMedia(aspectRatio: 3),
                  mediaChild: Text('Cover photo'),
                ),
                ArcaneGalleryTile(
                  dragId: 'two',
                  title: '  ',
                  media: ArcaneGalleryMedia(aspectRatio: 3, alt: 'Falls'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await pumpEventQueue();
    final tiles = web.document.querySelectorAll('[data-gallery-tile]');
    final first = tiles.item(0)! as web.HTMLElement;
    final second = tiles.item(1)! as web.HTMLElement;
    for (var i = 0; i < 30 && second.style.top.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    final captioned = first.querySelector('section[aria-label="Lake"]')!;
    expect(captioned.textContent, contains('winter sunset'));
    expect(
      captioned.textContent!.indexOf('winter sunset'),
      lessThan(captioned.textContent!.indexOf('Cover photo')),
    );
    expect(second.querySelector('button[aria-label="Move Falls"]'), isNotNull);
    expect(
      second.getBoundingClientRect().top,
      greaterThanOrEqualTo(first.getBoundingClientRect().bottom - 1),
    );
  });

  testClient('measured gallery retains its button while moving and resetting', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: const SizedBox(
          width: 320,
          child: ArcaneGallery(
            ariaLabel: 'Photos',
            draggableTiles: true,
            dragKeyboardStep: 19,
            tiles: [
              ArcaneGalleryTile(
                dragId: 'one',
                media: ArcaneGalleryMedia(aspectRatio: 2, alt: 'Lake'),
              ),
              ArcaneGalleryTile(
                dragId: 'two',
                media: ArcaneGalleryMedia(aspectRatio: 2, alt: 'Falls'),
              ),
            ],
          ),
        ),
      ),
    );
    await pumpEventQueue();
    final tile =
        web.document.querySelector('[data-gallery-tile]')! as web.HTMLElement;
    for (var i = 0; i < 30 && tile.style.top.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    expect(tile.offsetTop, 4);
    final handle = tile.querySelector('button')!;
    final driver = BrowserDriver();
    await driver.press('Move Lake');
    await driver.press('Move Lake down');
    expect(tile.offsetTop, 23);
    expect(tile.querySelector('button'), handle);
    await driver.press('Reset positions');
    expect(tile.offsetTop, 4);
    expect(tile.querySelector('button'), handle);
  });
  testClient(
    'looping controls preserve DOM identity and exclude hidden slides',
    (tester) async {
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: Theme(
            data: ArcaneTheme.shadcn.preferences(reduceMotion: true),
            child: SizedBox(
              width: 320,
              child: ArcaneInfiniteCarousel(
                children: [
                  for (var i = 0; i < 4; i++)
                    Button(label: 'Step $i', onPressed: () {}),
                ],
              ),
            ),
          ),
        ),
      );
      await pumpEventQueue();
      final track = web.document.querySelector('[data-carousel-track]')!;
      final first = track.querySelector('button')! as web.HTMLButtonElement;
      expect(track.querySelectorAll('button').length, 4);
      expect(track.querySelectorAll('[inert]').length, 3);
      expect(web.document.body!.textContent, isNot(contains('Pause slides')));
      first.focus();
      expect(web.document.activeElement, first);
      final driver = BrowserDriver();
      await driver.press('Previous slide');
      expect(
        track.querySelector(':scope > :not([inert])')!.textContent,
        contains('Step 3'),
      );
      expect(first.closest('[inert]'), isNotNull);
      await driver.press('Next slide');
      expect(track.querySelector('button'), first);
      expect(first.closest('[inert]'), isNull);
    },
  );
  testClient('hover callbacks respect focus boundaries and pointer routing', (
    tester,
  ) async {
    final events = <Object>[];
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: ArcaneFormProvider(
          builder: (form) => Collection(
            gap: 0,
            children: [
              ArcaneHoverCard.controlled(
                id: 'hover-preview',
                trigger: Button(
                  label: 'Preview',
                  onPressed: () => events.add('trigger'),
                ),
                position: FloatingPosition.bottom,
                offset: 0,
                content: Collection(
                  gap: 0,
                  children: [
                    const Text('Explanation'),
                    Button(
                      label: 'Inside',
                      onPressed: () => events.add('inside'),
                    ),
                  ],
                ),
                isOpen: true,
                passThrough: form.values['solid'] != true,
                closeOnOutsideClick: false,
                onMouseEnter: () => events.add('enter'),
                onMouseLeave: () => events.add('leave'),
                onFocus: () => events.add('focus'),
                onBlur: () => events.add('blur'),
                onPress: () => events.add('press'),
                onToggle: () => events.add('unexpected toggle'),
                onOpenChange: events.add,
              ),
              Button(
                label: 'Behind',
                fullWidth: true,
                onPressed: () {
                  events.add('behind');
                  form.setValue('solid', true);
                },
              ),
            ],
          ),
        ),
      ),
    );
    await pumpEventQueue();
    final popup =
        web.document.getElementById('hover-preview')! as web.HTMLElement;
    final trigger =
        web.document.querySelector('[aria-describedby="hover-preview"]')!
            as web.HTMLButtonElement;
    final root = trigger.parentElement!;
    final inside = popup.querySelector('button')! as web.HTMLButtonElement;
    final behind =
        web.document.querySelectorAll('button').item(2)!
            as web.HTMLButtonElement;
    expect(web.window.getComputedStyle(popup).pointerEvents, 'none');
    expect(web.window.getComputedStyle(inside).pointerEvents, 'auto');
    void hover(String event, String type) => root.dispatchEvent(
      web.PointerEvent(event, web.PointerEventInit(pointerType: type)),
    );
    hover('pointerenter', 'touch');
    hover('pointerleave', 'touch');
    hover('pointerenter', 'mouse');
    trigger.focus(web.FocusOptions(focusVisible: true));
    inside.focus();
    inside.dispatchEvent(
      web.PointerEvent('pointerdown', web.PointerEventInit(bubbles: true)),
    );
    inside.click();
    hover('pointerleave', 'mouse');
    behind.focus();
    expect(events, ['enter', 'focus', 'press', 'inside', 'leave', 'blur']);
    final rect = popup.getBoundingClientRect();
    final x = rect.left + 6, y = rect.top + 10;
    final target = web.document.elementFromPoint(x, y)! as web.HTMLElement;
    expect(behind.contains(target), isTrue);
    target.click();
    await pumpEventQueue();
    expect(web.window.getComputedStyle(popup).pointerEvents, 'auto');
    expect(popup.contains(web.document.elementFromPoint(x, y)), isTrue);
    trigger.dispatchEvent(
      web.KeyboardEvent(
        'keydown',
        web.KeyboardEventInit(key: 'Escape', bubbles: true),
      ),
    );
    await pumpEventQueue();
    expect(events, [
      'enter',
      'focus',
      'press',
      'inside',
      'leave',
      'blur',
      'behind',
      false,
    ]);
    expect(popup.isConnected, isTrue);
  });

  testClient(
    'click requests wait for the parent and follow replacement callbacks',
    (tester) async {
      final events = <String>[];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneFormProvider(
            builder: (form) {
              final open = form.values['open'] == true;
              return Collection(
                children: [
                  ArcaneHoverCard.controlled(
                    id: 'request',
                    trigger: Button(
                      label: 'Details',
                      id: 'detail-toggle',
                      onPressed: () => events.add('trigger'),
                    ),
                    content: const Text('Current preview'),
                    triggerType: FloatingTrigger.click,
                    isOpen: open,
                    onToggle: () => events.add('toggle'),
                    onOpenChange: (next) => events.add('dismiss $next'),
                  ),
                  Button(
                    label: 'Accept',
                    onPressed: () => form.setValue('open', true),
                  ),
                ],
              );
            },
          ),
        ),
      );
      await pumpEventQueue();
      final driver = BrowserDriver();
      await driver.press('Details');
      expect(events, ['trigger', 'toggle']);
      expect(web.document.getElementById('request'), isNull);
      await driver.press('Accept');
      expect(
        web.document
            .getElementById('detail-toggle')!
            .getAttribute('aria-expanded'),
        'true',
      );
      await driver.press('Details');
      expect(events, ['trigger', 'toggle', 'trigger', 'toggle']);
      expect(web.document.getElementById('request'), isNotNull);
      web.document.body!.dispatchEvent(
        web.PointerEvent('pointerdown', web.PointerEventInit(bubbles: true)),
      );
      await pumpEventQueue();
      expect(events.last, 'dismiss false');
    },
  );

  testClient(
    'popover flips, returns focus on Escape and responds to outside presses',
    (tester) async {
      final changes = <bool>[];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: Theme(
            data: ArcaneTheme.shadcn,
            child: ArcanePopover(
              id: 'popup',
              trigger: const Button(label: 'Details'),
              position: FloatingPosition.top,
              content: const Text('Popup contents'),
              onOpenChange: changes.add,
            ),
          ),
        ),
      );
      await pumpEventQueue();
      final trigger = web.document.querySelector(
        '[aria-haspopup=dialog]',
      ) as web.HTMLButtonElement;
      trigger.click();
      await pumpEventQueue();
      final popup = web.document.querySelector('#popup') as web.HTMLElement;
      expect(
        popup.getBoundingClientRect().top,
        greaterThan(trigger.getBoundingClientRect().bottom),
      );
      expect(trigger.getAttribute('aria-controls'), 'popup');
      expect(web.document.activeElement, popup);
      popup.dispatchEvent(
        web.KeyboardEvent(
          'keydown',
          web.KeyboardEventInit(key: 'Escape', bubbles: true),
        ),
      );
      await pumpEventQueue();
      expect(web.document.activeElement, trigger);
      expect(web.document.querySelector('#popup'), isNull);
      trigger.click();
      await pumpEventQueue();
      web.document.body!.dispatchEvent(
        web.PointerEvent('pointerdown', web.PointerEventInit(bubbles: true)),
      );
      await pumpEventQueue();
      expect(changes, [true, false, true, false]);
      expect(web.document.querySelector('#popup'), isNull);
    },
  );

  testClient(
    'tooltip describes its button on keyboard focus and leaves the action intact',
    (tester) async {
      var actions = 0;
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneTooltip(
            text: 'Remove a row',
            child: Button(label: 'Remove', onPressed: () => actions++),
          ),
        ),
      );
      await pumpEventQueue();
      final trigger =
          web.document.querySelector('button') as web.HTMLButtonElement;
      trigger.focus(web.FocusOptions(focusVisible: true));
      await pumpEventQueue();
      final tooltip = web.document.querySelector('[role=tooltip]')!;
      expect(trigger.getAttribute('aria-describedby'), tooltip.id);
      trigger.dispatchEvent(
        web.PointerEvent('pointerdown', web.PointerEventInit(bubbles: true)),
      );
      trigger.click();
      await pumpEventQueue();
      expect(actions, 1);
      expect(web.document.querySelector('[role=tooltip]'), isNull);
    },
  );

  testClient('indexed code retains gaps, paste focus and parent edits', (
    tester,
  ) async {
    final events = <(int, String)>[];
    var digits = ['0', '', '7'];
    var version = 0;
    late void Function() refresh;
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: ArcaneFormProvider(
          builder: (form) {
            refresh = () => form.setValue('version', ++version);
            return ArcaneOtpInput.indexed(
              length: 4,
              digits: digits,
              obscure: true,
              label: 'Access code',
              separator: '-',
              separatorPosition: 2,
              disabled: version == 2,
              onInput: (i, text) => events.add((i, text)),
            );
          },
        ),
      ),
    );
    await pumpEventQueue();
    web.HTMLInputElement field(int i) =>
        web.document.querySelector('[data-digit="$i"]')!
            as web.HTMLInputElement;
    List<String> values() => List.generate(4, (i) => field(i).value);
    Future<void> type(int i, String text) async {
      field(i).focus();
      field(i).value = text;
      field(i).dispatchEvent(web.InputEvent('input'));
      await pumpEventQueue();
    }

    expect(values(), ['0', '', '7', '']);
    expect(field(1).type, 'password');
    field(1).dispatchEvent(
      web.InputEvent('input', web.InputEventInit(isComposing: true)),
    );
    expect(events, isEmpty);
    await type(1, '2');
    expect(web.document.activeElement, field(2));
    expect(field(2).selectionStart, 0);
    expect(field(2).selectionEnd, 1);
    final clipboard = web.DataTransfer()..setData('text/plain', '02-71');
    field(2).dispatchEvent(
      web.ClipboardEvent(
        'paste',
        web.ClipboardEventInit(clipboardData: clipboard, cancelable: true),
      ),
    );
    await pumpEventQueue();
    expect(values(), ['0', '2', '7', '1']);
    expect(web.document.activeElement, field(3));
    await type(1, '');
    expect(values(), ['0', '', '7', '1']);
    field(1).dispatchEvent(
      web.KeyboardEvent('keydown', web.KeyboardEventInit(key: 'Backspace')),
    );
    expect(web.document.activeElement, field(0));
    field(0).dispatchEvent(
      web.KeyboardEvent('keydown', web.KeyboardEventInit(key: 'ArrowRight')),
    );
    expect(web.document.activeElement, field(1));
    final active = field(1);
    digits = ['', '9'];
    refresh();
    await pumpEventQueue();
    expect(values(), ['', '9', '', '']);
    expect(field(1), active);
    expect(web.document.activeElement, active);
    refresh();
    await pumpEventQueue();
    expect(field(1).disabled, isTrue);
    field(1).dispatchEvent(web.InputEvent('input'));
    expect(events, [(1, '2'), (2, '0271'), (1, '')]);
  });

  testClient(
    'one-time code edits normalize before completion and preserve the caret',
    (tester) async {
      final complete = <String>[], changed = <String>[];
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: ArcaneOtpInput.fourDigit(
            value: '04',
            onChanged: changed.add,
            onComplete: complete.add,
          ),
        ),
      );
      await pumpEventQueue();
      final field = web.document.querySelector(
        'input[autocomplete=one-time-code]',
      ) as web.HTMLInputElement;
      expect(field.value, '04');
      field.value = '04-23 11';
      field.setSelectionRange(4, 4);
      field.dispatchEvent(web.InputEvent('input'));
      await pumpEventQueue();
      expect(field.value, '0423');
      expect(field.selectionStart, 3);
      field.dispatchEvent(web.InputEvent('input'));
      expect(changed, ['0423']);
      expect(complete, ['0423']);
    },
  );

  testClient(
    'long press cancels on movement and supports keyboard activation',
    (tester) async {
      var count = 0;
      tester.pumpComponent(
        ArcaneApp(
          services: memoryServices(),
          child: OnGesture.longPress(
            action: () => count++,
            child: const Text('Hold here'),
          ),
        ),
      );
      await pumpEventQueue();
      final target = web.document.querySelector('[role=button]')!;
      void pointer(String name, int x) => target.dispatchEvent(
        web.PointerEvent(
          name,
          web.PointerEventInit(
            pointerId: 1,
            isPrimary: true,
            button: 0,
            clientX: x,
          ),
        ),
      );
      pointer('pointerdown', 5);
      pointer('pointermove', 40);
      await Future<void>.delayed(const Duration(milliseconds: 540));
      expect(count, 0);
      pointer('pointerdown', 5);
      await Future<void>.delayed(const Duration(milliseconds: 540));
      expect(count, 1);
      target.dispatchEvent(
        web.KeyboardEvent('keydown', web.KeyboardEventInit(key: 'Enter')),
      );
      expect(count, 2);
    },
  );

  testClient('screen resizing preserves edits and the recovery action', (
    tester,
  ) async {
    final visits = <Uri>[];
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: Screen(
          sidebar: Logo(title: 'Notes', href: '/notes', onNavigate: visits.add),
          header: const Text('Editor'),
          footer: const Text('Footer'),
          foreground: const Text('Overlay'),
          fab: Fab(
            icon: ArcaneIcon.plus(),
            label: 'Create',
            onPressed: () => visits.add(Uri.parse('/new')),
          ),
          child: Collection(
            children: [
              const TextInput(label: 'Draft'),
              ArcaneNotFoundPage(standalone: false, onNavigate: visits.add),
            ],
          ),
        ),
      ),
    );
    await pumpEventQueue();
    final screen =
        web.document.querySelector('.arcane-screen') as web.HTMLElement;
    final field = screen.querySelector('input') as web.HTMLInputElement;
    field.value = 'Kept';
    field.dispatchEvent(web.InputEvent('input'));
    field.focus();
    for (final width in [320, 768, 375, 1024]) {
      screen.style.width = '${width}px';
      await pumpEventQueue();
      final side = screen.querySelector('aside')!.getBoundingClientRect();
      final main = screen
          .querySelector('.arcane-screen-main')!
          .getBoundingClientRect();
      if (width < 600) {
        expect(main.top, greaterThanOrEqualTo(side.bottom));
      } else {
        expect(main.left, greaterThanOrEqualTo(side.right));
      }
      expect(web.document.activeElement, field);
      expect(field.value, 'Kept');
      expect(
        screen
            .querySelector('.arcane-screen-action')!
            .getBoundingClientRect()
            .bottom,
        lessThanOrEqualTo(
          screen.querySelector('footer')!.getBoundingClientRect().top,
        ),
      );
    }
    expect(
      screen.querySelector('section[aria-label="Page not found"]'),
      isNotNull,
    );
    (screen.querySelector('aside a') as web.HTMLAnchorElement).click();
    final driver = BrowserDriver();
    final home = screen.querySelector('a[href="/"]')! as web.HTMLAnchorElement;
    expect(home.textContent, 'Return home');
    home.click();
    await driver.press('Create');
    expect(visits.map((uri) => uri.path), ['/notes', '/', '/new']);
  });

  testClient('form scope and bound fields follow replacement and submission', (
    tester,
  ) async {
    final p = ArcaneFieldMapProvider<String>(
      storage: {'a': 'first', 'b': 'second'},
      defaultValue: '',
    );
    addTearDown(p.dispose);
    final accepted = <String>[];
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: ArcaneFormProvider(
          initialValues: const {'row': 'a'},
          onSubmit: (values) => accepted.add(values['row'] as String),
          builder: (form) => Builder(
            builder: (context) {
              final scope = ArcaneFormScope.of(context)!;
              return Column(
                children: [
                  ArcaneStringField(
                    name: scope.values['row'] as String,
                    provider: p,
                  ),
                  Button(
                    label: 'Next row',
                    onPressed: () => form.setValue('row', 'b'),
                  ),
                  Button(label: 'Accept', onPressed: scope.submit),
                ],
              );
            },
          ),
        ),
      ),
    );
    await pumpEventQueue();
    String value() =>
        (web.document.querySelector('input') as web.HTMLInputElement).value;
    expect(value(), 'first');
    final driver = BrowserDriver();
    await driver.press('Next row');
    await p.setValue('a', 'old');
    await pumpEventQueue();
    expect(value(), 'second');
    await driver.press('Accept');
    expect(accepted, ['b']);
  });

  testClient('avatar replaces failed photos and handles subsequent errors', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(services: memoryServices(), child: const _Photo()),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    final face = web.document.querySelector('button[data-avatar]')!;
    expect(face.textContent, 'MC');
    expect(face.querySelector('.arcane-pulse'), isNotNull);
    for (final valid in [false, true, false]) {
      bool loaded() {
        final img = face.querySelector('img') as web.HTMLImageElement?;
        return valid
            ? img != null && img.complete && img.naturalWidth == 1
            : img == null;
      }

      for (var i = 0; i < 60 && !loaded(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 16));
      }
      expect(loaded(), isTrue, reason: face.outerHTML.toString());
      expect(face.getAttribute('aria-label'), 'Mira, Online');
      if (!valid) expect(face.textContent, 'MC');
      await driver.press('Mira, Online');
    }
  });

  testClient('every stopped scene matches the shared grid after switching', (
    tester,
  ) async {
    final style = web.document.createElement('style')
      ..textContent = 'pre[data-scene]{width:2400px!important}';
    web.document.head!.appendChild(style);
    addTearDown(() => style.remove());
    final controller = AsciiFieldController();
    tester.pumpComponent(
      ArcaneApp(services: memoryServices(), child: SceneProbe(controller)),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    final scene = web.document.querySelector('pre[data-scene]')!;
    for (final effect in [...AsciiEffect.values, AsciiEffect.values.first]) {
      final expected = SceneProbe.expected(effect);
      for (var i = 0; i < 30 && controller.capture() != expected; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(scene.getAttribute('aria-label'), effect.name);
      expect(controller.capture(), expected, reason: effect.name);
      final layers = AsciiGrid(160, 56).layers(effect, 0);
      for (final (i, layer) in layers.indexed) {
        expect(
          scene.children.item(i)!.textContent,
          layer.isEmpty ? ' ' : layer,
          reason: '${effect.name} ink $i',
        );
      }
      await driver.press('Advance');
    }
  });

  testClient('queued notices preserve siblings, update in place and reopen', (
    tester,
  ) async {
    final manager = ToastManager();
    final first = manager.info('Hidden', title: 'Old', duration: 0);
    late String id;
    id = manager.info(
      'Archived',
      duration: 0,
      position: ToastPosition.bottomRight,
      action: ToastAction(
        label: 'Undo',
        onPressed: () {
          manager.update(
            id,
            (item) => ToastData(
              id: id,
              message: 'Restored',
              position: ToastPosition.bottomRight,
              duration: 0,
            ),
          );
        },
      ),
    );
    manager.success('Newest', title: 'New', duration: 500);
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: ArcaneSonner(
          manager: manager,
          position: ToastPosition.topLeft,
          maxVisible: 2,
        ),
      ),
    );
    await pumpEventQueue();
    String? edge(String name) =>
        web.document.querySelector('[data-toast-stack="$name"]')?.textContent;
    expect(edge('top'), contains('Newest'));
    expect(edge('bottom'), contains('Archived'));
    expect(web.document.querySelector('[data-toast-id="$first"]'), isNull);
    final dismiss = web.document.querySelector(
      '[aria-label="Dismiss New"]',
    ) as web.HTMLElement;
    dismiss.focus();
    await BrowserDriver().press('Undo');
    await Future<void>.delayed(const Duration(milliseconds: 650));
    expect(edge('bottom'), contains('Restored'));
    expect(web.document.activeElement, dismiss);
    await BrowserDriver().press('Dismiss New');
    expect(edge('top'), contains('Hidden'));
    manager.dismissAll();
    await pumpEventQueue();
    expect(web.document.querySelector('[data-toast-stack]'), isNull);
    manager.info('Again', duration: 0);
    manager.info('Last', duration: 0);
    await pumpEventQueue();
    final entries = web.document.querySelectorAll('[data-toast]');
    expect(entries.length, 2);
    expect(entries.item(0)!.textContent, contains('Last'));
    expect(entries.item(1)!.textContent, contains('Again'));
    manager.dispose();
    await pumpEventQueue();
    expect(web.document.querySelector('[data-toast]'), isNull);
  });

  testClient('independent hosts can reuse a logical ID', (tester) async {
    final one = ToastManager(), two = ToastManager();
    one.info('First', title: 'First', duration: 0);
    two.info('Second', title: 'Second', duration: 0);
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: Column(
          children: [
            ArcaneToast.container(manager: one),
            ArcaneSonner(manager: two, position: ToastPosition.topLeft),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    expect(
      web.document.querySelectorAll('[data-toast-id="toast_0"]').length,
      2,
    );
    expect(web.document.getElementById('toast_0'), isNull);
    await BrowserDriver().press('Dismiss First');
    expect(one.toasts, isEmpty);
    expect(two.toasts.single.message, 'Second');
    expect(web.document.querySelectorAll('[data-toast]').length, 1);
    two.dismissAll();
    await pumpEventQueue();
  });

  testClient('controlled toast hover, dismissal and pointer routing', (
    tester,
  ) async {
    final events = <String>[];
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: ArcaneToastRegion(
          passThrough: true,
          toasts: [
            ArcaneToast.controlled(
              message: 'Saved',
              isHovered: true,
              onMouseEnter: () => events.add('enter'),
              onMouseLeave: () => events.add('leave'),
              onDismiss: () => events.add('close'),
              action: ToastAction(
                label: 'Undo',
                onPressed: () => events.add('undo'),
              ),
            ),
            const ArcaneToast.controlled(message: 'Leaving', isExiting: true),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    final root = web.document.querySelector('[data-toast][data-hovered]')!;
    final body = root.firstElementChild! as web.HTMLElement;
    final closing = web.document.querySelector(
      '[data-toast][data-state="closed"]',
    )!;
    expect(closing.hasAttribute('inert'), isTrue);
    expect(
      web.window.getComputedStyle(closing.firstElementChild!).opacity,
      '0',
    );
    expect(web.window.getComputedStyle(body).pointerEvents, 'none');
    final rect = body.getBoundingClientRect();
    expect(rect.width, greaterThan(20));
    expect(
      body.contains(web.document.elementFromPoint(rect.left + 6, rect.top + 6)),
      isFalse,
    );
    body.dispatchEvent(web.MouseEvent('mouseenter'));
    final action = body.querySelector('button')! as web.HTMLButtonElement;
    expect(web.window.getComputedStyle(action).pointerEvents, 'auto');
    final buttonRect = action.getBoundingClientRect();
    expect(
      action.contains(
        web.document.elementFromPoint(
          buttonRect.left + buttonRect.width / 2,
          buttonRect.top + buttonRect.height / 2,
        ),
      ),
      isTrue,
    );
    action.click();
    body.dispatchEvent(web.MouseEvent('mouseleave'));
    action.dispatchEvent(
      web.KeyboardEvent(
        'keydown',
        web.KeyboardEventInit(key: 'Escape', bubbles: true),
      ),
    );
    await pumpEventQueue();
    expect(events, ['enter', 'undo', 'leave', 'close']);
    expect(root.isConnected, isTrue);
  });

  testClient('toast focus pauses timeout and Escape returns to the trigger', (
    tester,
  ) async {
    var closed = 0;
    tester.pumpComponent(
      ArcaneApp(
        services: memoryServices(),
        child: Column(
          children: [
            Button(label: 'Create', onPressed: () {}),
            ArcaneToast(
              title: 'Update',
              message: 'Created',
              duration: 500,
              onClose: () => closed++,
            ),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    final source = web.document.querySelector('button') as web.HTMLElement;
    source.focus();
    final button = web.document.querySelector(
      '[aria-label="Dismiss Update"]',
    ) as web.HTMLElement;
    button.focus();
    await Future<void>.delayed(const Duration(milliseconds: 650));
    expect(closed, 0);
    button.dispatchEvent(
      web.KeyboardEvent(
        'keydown',
        web.KeyboardEventInit(key: 'Escape', bubbles: true),
      ),
    );
    await pumpEventQueue();
    expect(closed, 1);
    expect(web.document.querySelector('[data-toast]'), isNull);
    expect(web.document.activeElement, source);
  });

  testClient('an open menu tracks new choices, callbacks and disposal', (
    tester,
  ) async {
    final log = <String>[];
    final driver = BrowserDriver();
    tester.pumpComponent(
      ArcaneApp(services: memoryServices(), child: _PersistentMenu(log)),
    );
    await pumpEventQueue();
    await driver.press('Actions');
    for (final checked in ['true', 'false']) {
      await driver.press('Pin');
      expect(
        web.document
            .querySelector('[role=menuitemcheckbox]')!
            .getAttribute('aria-checked'),
        checked,
      );
    }
    await driver.press('Layout Grid');
    await driver.press('List');
    expect(
      web.document.querySelector('[role=menu]')!.getAttribute('aria-label'),
      'Layout List',
    );
    await driver.press('Grid');
    await driver.press('Grid');
    expect(log, ['pin true', 'pin false', 'Grid to List', 'List to Grid']);
    await driver.press('Back to Actions');
    expect(
      web.document.activeElement!.getAttribute('aria-label'),
      'Layout Grid',
    );
    await driver.press('Finish');
    expect(web.document.querySelector('[role=menu]'), isNull);
    web.window.dispatchEvent(web.Event('resize'));
    await driver.expectText('Done');
  });

  testClient('disabling the fieldset dismisses its open menu', (tester) async {
    final driver = BrowserDriver();
    tester.pumpComponent(
      ArcaneApp(services: memoryServices(), child: const _PersistentMenu([])),
    );
    await pumpEventQueue();
    await driver.press('Actions');
    await driver.press('Lock');
    expect(web.document.querySelector('[role=menu]'), isNull);
    expect(
      web.document.querySelector('#actions-trigger')!.matches(':disabled'),
      isTrue,
    );
  });

  testClient('keyed state survives reorder and is disposed once', (
    tester,
  ) async {
    final log = <String>[];
    final driver = BrowserDriver();
    tester.pumpComponent(
      ArcaneApp(services: memoryServices(), child: _Reorder(log)),
    );
    await pumpEventQueue();
    await driver.press('A 0 ShadCN');
    await driver.press('Swap');
    await driver.expectText('A 1 Ascii');
    expect(log.where((event) => event == 'init A'), hasLength(1));
    expect(log, contains('update A'));
    expect(
      log.where((event) => event == 'dependencies A').length,
      greaterThan(1),
    );
    await driver.press('Remove');
    expect(log.where((event) => event == 'dispose A'), hasLength(1));
  });

  test('file cache round trip and secured storage fallback', () async {
    final services = webServices();
    final device = await services.call(Operation.device, null);
    expect(device.value, isNotEmpty, reason: device.error.toString());
    final online = await services.call(Operation.online, null);
    expect(online.value, isA<bool>(), reason: online.error.toString());
    final data = SharedFile.memory(
      'round-trip.bin',
      Uint8List.fromList([8, 9]),
    );
    expect((await services.call(Operation.store, data)).ok, isTrue);
    for (final length in [1, 3]) {
      final bad = SharedFile(data.name, length, () => Stream.value([0, 1]));
      expect(
        (await services.call(Operation.store, bad)).status,
        ServiceStatus.failure,
      );
    }
    final restored = await services.call(Operation.load, data.name);
    expect(await restored.value!.bytes(), [8, 9]);
    expect(
      (await services.call(Operation.secureRead, 'key')).status,
      ServiceStatus.unavailable,
    );
  });
  testClient(
    'dashboard restores independent fields without undoing newer input',
    (tester) async {
      final sessions = Completer<Result<String?>>();
      final project = Completer<Result<String?>>();
      final queue = Completer<Result<String?>>();
      final savedCounts = <String>[];
      final writes = <WriteEntry>[];
      final services = memoryServices()
        ..register(Operation.restoreSnapshot, (_) => sessions.future)
        ..register(Operation.writeSnapshot, (entry) {
          savedCounts.add(entry.value);
          return const Result<void>.success(null);
        })
        ..register(Operation.read, (key) async {
          if (key == 'project') return project.future;
          if (key == 'queue') return queue.future;
          return const Result<String?>.success(null);
        })
        ..register(Operation.write, (entry) {
          writes.add(entry);
          return const Result<void>.success(null);
        });
      tester.pumpComponent(
        ArcaneApp(services: services, child: const Showcase()),
      );
      await pumpEventQueue();
      final driver = BrowserDriver();
      await driver.expectText('Loading work queue');
      expect(web.document.body!.textContent, isNot(contains('Reverse order')));
      await driver.edit('Project name', 'Revised project');
      await driver.press('Save project');
      await driver.press('Add session');
      await driver.press('Reset sessions');
      await driver.press('Reset count');
      queue.complete(
        const Result.success('[["Intake",true],["Review",false]]'),
      );
      await pumpEventQueue();
      await driver.expectText('Intake');
      expect(writes, [(key: 'project', value: 'Revised project')]);
      await driver.press('Reverse order');
      expect(writes.last, (
        key: 'queue',
        value: '[["Review",false],["Intake",true]]',
      ));
      sessions.complete(const Result.success('6'));
      project.complete(const Result.success('Stale project'));
      await pumpEventQueue();
      await driver.expectText('0 completed');
      await driver.expectText('Revised project');
      expect(web.document.body!.textContent, isNot(contains('Stale project')));
      expect(savedCounts, ['1', '0']);
      await driver.press('Edit Intake');
      final field =
          web.document.querySelector('dialog input')! as web.HTMLInputElement;
      expect(field.value, 'Intake');
    },
  );

  testClient(
    'dashboard retries queue reads and ignores an obsolete write failure',
    (tester) async {
      final first = Completer<Result<void>>();
      final restored = Completer<Result<String?>>();
      var reads = 0;
      final values = <String>[];
      final services = memoryServices()
        ..register(Operation.read, (key) {
          if (key != 'queue') return const Result<String?>.success(null);
          if (++reads == 1) {
            return const Result<String?>.success('[["Broken",null]]');
          }
          return restored.future;
        })
        ..register(Operation.write, (entry) async {
          values.add(entry.value);
          if (values.length == 1) return first.future;
          if (values.length == 3) {
            return const Result<void>.problem(ServiceStatus.permissionDenied);
          }
          return const Result<void>.success(null);
        });
      tester.pumpComponent(
        ArcaneApp(services: services, child: const Showcase()),
      );
      await pumpEventQueue();
      final driver = BrowserDriver();
      await driver.expectText('Could not restore the work queue');
      expect(web.document.body!.textContent, isNot(contains('Add task')));
      driver.button('Retry loading queue').focus();
      await driver.press('Retry loading queue');
      expect(web.document.activeElement, driver.button('Loading queue…'));
      await driver.press('Loading queue…');
      expect(reads, 2);
      restored.complete(
        const Result.success('[["Alpha",true],["Beta",false]]'),
      );
      await pumpEventQueue();
      expect(web.document.activeElement, driver.button('Add task'));
      await driver.expectText('Alpha');
      await driver.press('Reverse order');
      await driver.press('Reverse order');
      expect(values, hasLength(1));
      first.complete(const Result.problem(ServiceStatus.failure));
      await pumpEventQueue();
      expect(values, [
        '[["Beta",false],["Alpha",true]]',
        '[["Alpha",true],["Beta",false]]',
      ]);
      expect(
        web.document.body!.textContent,
        isNot(contains('Queue not saved')),
      );
      driver.button('Reverse order').focus();
      await driver.press('Reverse order');
      expect(web.document.activeElement, driver.button('Reverse order'));
      await driver.expectText(
        'Queue not saved. Allow storage access and try again.',
      );
      driver.button('Retry saving queue').focus();
      await driver.press('Retry saving queue');
      expect(web.document.activeElement, driver.button('Add task'));
      expect(values, hasLength(4));
      expect(values[3], values[2]);
      expect(
        web.document.body!.textContent,
        isNot(contains('Queue not saved')),
      );
    },
  );

  testClient('shared dashboard', (tester) async {
    tester.pumpComponent(
      ArcaneApp(services: memoryServices(), child: const Showcase()),
    );
    await pumpEventQueue();
    final driver = BrowserDriver();
    // The scenario starts in light mode even on a dark desktop.
    if (web.window.matchMedia('(prefers-color-scheme: dark)').matches) {
      await driver.press('Light mode');
    }
    await dashboardScenario(driver);
  });
}
