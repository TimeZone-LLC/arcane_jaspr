import 'dart:async';
import 'dart:typed_data';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

class Counter extends StatefulWidget {
  const Counter({super.key});
  @override
  State<Counter> createState() => CounterState();
}

class CounterState extends State<Counter> {
  int n = 0;
  @override
  Widget build(BuildContext context) => Text('$n');
}

void main() {
  test(
    'layout slots render shared children and respect registration order',
    () {
      const slot = Slot<Widget>('title');
      const region = PlatformSlot(
        slot,
        Text('Title'),
        fallback: Text('Default'),
      );
      final registry = SlotRegistry<String>();
      String render(Widget child) => (child as Text).data;
      expect(registry.build(region, render), 'Default');
      registry.register(slot, (_) => 'leaf');
      registry.registerLayout(
        slot,
        (child, render) => '<h1>${render(child)}</h1>',
      );
      expect(registry.build(region, render), '<h1>Title</h1>');
      registry.register(slot, (_) => 'new leaf');
      expect(registry.build(region, render), 'new leaf');
    },
  );

  test('FAQ identities survive reordering, repeated rows and answer edits', () {
    final context = BuildContext(
      (_) => null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    const first = (question: 'Where?', answer: 'Here');
    const second = (question: 'Where?', answer: 'There');
    const other = (question: '["Where?","Here",0]', answer: 'Before');
    const edited = (question: '["Where?","Here",0]', answer: 'After');
    List<String> keys(ArcaneFaqAccordion faq) =>
        (faq.build(context) as ArcaneAccordion).items
            .map((item) => item.openKey)
            .toList();
    final before = keys(
      const ArcaneFaqAccordion(faqs: [first, second, first, other]),
    );
    expect(before.toSet(), hasLength(4));
    expect(
      keys(const ArcaneFaqAccordion(faqs: [edited, second, first, first])),
      [before[3], before[1], before[0], before[2]],
    );
  });

  test(
    'theme scopes report the requested brightness and resolve preferences',
    () {
      BuildContext context([Theme? theme]) => BuildContext(
        (type) => type == Theme ? theme : null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      );
      const label = Text('First');
      final root = context();
      expect(root.isDark, isTrue);
      expect(ArcaneThemeProvider.of(root), isNull);
      const provider = ArcaneThemeProvider(
        theme: ArcaneTheme.shadcn,
        child: label,
      );
      final dark = provider.build(root) as Theme;
      expect(context(dark).theme.colors, same(Palette.dark));
      expect(ArcaneThemeProvider.of(context(dark)), same(provider));
      const high = ArcaneThemeProvider(
        theme: ArcaneTheme.shadcn,
        brightness: Brightness.light,
        highContrast: true,
        reduceMotion: true,
        child: label,
      );
      final light = high.build(context(dark)) as Theme;
      final inner = context(light);
      expect(inner.isLight, isTrue);
      expect(inner.brightnessClass, 'light');
      expect(inner.theme.colors, same(Palette.contrast));
      expect(inner.theme.motionDuration, Duration.zero);
      expect(light.updateShouldNotify(dark), isTrue);
      expect(inner.theme.inset.at(640), 28);
      expect(ThemeMode.system.resolve(Brightness.dark), Brightness.dark);
      expect(ThemeMode.light.resolve(Brightness.dark), Brightness.light);
      expect(ThemeMode.dark.resolve(Brightness.light), Brightness.dark);
      expect(
        context(const Theme(data: ArcaneTheme.shadcn, child: label)).isLight,
        isTrue,
      );
      expect(
        context(const Theme(data: ArcaneTheme.neon, child: label)).isDark,
        isTrue,
      );
      void checkRows(NullableIndexedWidgetBuilder row) {
        expect((row(inner, 0) as Text).data, 'light');
        expect(row(inner, 1), isNull);
      }

      checkRows((c, index) => index == 0 ? Text(c.brightnessClass) : null);
    },
  );

  test('disclosure branches follow widget settings and stay off in groups', () {
    const title = Text('Summary'), body = Text('Body');
    final context = BuildContext(
      (_) => null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    final binding = StateBinding(
      const ArcaneDisclosure(summary: title, child: body),
      context,
      (change) => change(),
    );
    addTearDown(binding.dispose);
    List<Widget> parts() => (binding.build() as Collection).children;
    expect(parts(), hasLength(1));
    (parts().first as DisclosureTrigger).onPressed();
    expect((parts().last as DisclosureContent).showTreeLines, isTrue);
    binding.update(
      const ArcaneDisclosure.filled(
        summary: title,
        child: body,
        showTreeLines: false,
      ),
    );
    final content = parts().last as DisclosureContent;
    expect(content.showTreeLines, isFalse);
    expect(content.child, same(body));
    const group = ArcaneDisclosureGroup(
      items: [ArcaneDisclosureItem(summary: title, content: body)],
    );
    expect(
      ((group.build(context) as Collection).children.single as ArcaneDisclosure)
          .showTreeLines,
      isFalse,
    );
    for (final item in const [
      ArcaneDisclosure.minimal(summary: title, child: body),
      ArcaneDisclosure.bordered(summary: title, child: body),
      ArcaneDisclosure.filled(summary: title, child: body),
    ]) {
      expect(item.showTreeLines, isTrue);
    }
  });

  test('Ascii settings belong to the nearest scope and respect the theme', () {
    const slowed = AsciiMotionScope(intensity: .25, child: Text('Slow'));
    const paused = AsciiMotionScope(enabled: false, child: Text('Paused'));
    AsciiMotionSettings read(AsciiMotionScope? scope, {bool reduce = false}) {
      final theme = Theme(
        data: ArcaneTheme.ascii.preferences(reduceMotion: reduce),
        child: const Text('Theme'),
      );
      return AsciiMotionScope.of(
        BuildContext(
          (type) => type == Theme ? theme : scope,
          services: PlatformServices(),
          confirm: (_, _) async => false,
          notify: (_) {},
        ),
      );
    }

    expect(read(null), (enabled: true, intensity: 1.0));
    expect(read(slowed), (enabled: true, intensity: .25));
    expect(read(paused), (enabled: false, intensity: 1.0));
    expect(read(slowed, reduce: true), (enabled: false, intensity: .25));
    expect(slowed.updateShouldNotify(paused), isTrue);
    expect(
      slowed.updateShouldNotify(
        const AsciiMotionScope(intensity: .25, child: Text('Other')),
      ),
      isFalse,
    );
  });
  test(
    'a character reveal preserves progress across speed changes and stops',
    () {
      final reveal = AsciiReveal();
      expect(reveal.advance(100, .5), isFalse);
      expect(reveal.advance(50, 1), isTrue);
      expect(reveal.step, 1);
      expect(reveal.advance(0, 1), isFalse);
      expect(reveal.advance(900, 1), isTrue);
      expect(reveal.complete, isTrue);
      expect(reveal.advance(50, 1), isFalse);
      expect(reveal.step, 10);
    },
  );
  test('a transition clears its outgoing frame when paused or finished', () {
    final grid = AsciiGrid(20, 12);
    final change = AsciiTransition();
    change.update(grid, AsciiEffect.wave, 0, moving: true);
    grid.frame(AsciiEffect.wave, 0);
    change.update(grid, AsciiEffect.nebula, 16, moving: true);
    expect(change.previous, isNotNull);
    change.update(grid, AsciiEffect.nebula, 170, moving: true);
    expect(change.progress, .5);
    change.update(grid, AsciiEffect.nebula, 170, moving: true);
    expect(change.previous, isNull);
    change.update(grid, AsciiEffect.wave, 16, moving: true);
    change.update(grid, AsciiEffect.wave, 0, moving: false);
    expect(change.previous, isNull);
    expect(change.progress, 1);
  });
  test(
    'accordion remembers IDs through reordering and resets removed items',
    () {
      const a = ArcaneAccordionItem(title: 'First', id: 'a');
      const b = ArcaneAccordionItem(
        title: 'Second',
        id: 'b',
        defaultOpen: true,
      );
      final context = BuildContext(
        (_) => null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      );
      final binding = StateBinding(
        const ArcaneAccordion(items: [a, b]),
        context,
        (change) => change(),
      );
      addTearDown(binding.dispose);
      List<ArcaneDisclosure> views() =>
          (binding.build() as Collection).children.cast<ArcaneDisclosure>();
      expect(views().last.open, isTrue);
      views().first.onOpenChange!(true);
      binding.update(const ArcaneAccordion(items: [b, a]));
      expect(views().map((v) => v.open), [false, true]);
      binding.update(const ArcaneAccordion(items: [b]));
      binding.update(const ArcaneAccordion(items: [a, b]));
      expect(views().map((v) => v.open), [false, false]);
    },
  );
  test(
    'indexed rows switch owners and reconcile removals and mutable sets',
    () {
      const item = ArcaneAccordionItem(title: 'Same title');
      final open = {0, 1, 8};
      final requests = <(int, bool)>[];
      ArcaneAccordion rows({bool controlled = true, int length = 2}) =>
          ArcaneAccordion.indexed(
            items: List.filled(length, item),
            openItems: open,
            onToggle: controlled
                ? (index, next) => requests.add((index, next))
                : null,
          );
      final binding = StateBinding(
        rows(),
        BuildContext(
          (_) => null,
          services: PlatformServices(),
          confirm: (_, _) async => false,
          notify: (_) {},
        ),
        (change) => change(),
      );
      addTearDown(binding.dispose);
      List<ArcaneDisclosure> views() =>
          (binding.build() as Collection).children.cast<ArcaneDisclosure>();
      List<bool> expanded() => views().map((row) => row.open).toList();
      expect(expanded(), [true, true]);
      final removed = views().last.onOpenChange!;
      views().first.onOpenChange!(false);
      expect(expanded(), [true, true]);
      expect(requests, [(0, false)]);
      open.remove(0);
      binding.update(rows(length: 1));
      removed(false);
      expect(requests, [(0, false)]);
      expect(expanded(), [false]);
      binding.update(rows(controlled: false));
      expect(expanded(), [false, true]);
      views().first.onOpenChange!(true);
      expect(open, {1, 8});
      binding.update(rows(controlled: false));
      expect(expanded(), [true, false]);
      open.clear();
      binding.update(rows(controlled: false));
      expect(expanded(), [false, false]);
      open.add(1);
      binding.update(rows());
      expect(expanded(), [false, true]);
      binding.update(
        const ArcaneAccordion(
          items: [ArcaneAccordionItem(title: 'New', defaultOpen: true)],
        ),
      );
      expect(expanded(), [true]);
    },
  );

  test(
    'disclosure chevrons fall back to readable ink across theme preferences',
    () {
      for (final theme in ArcaneTheme.presets) {
        for (final palette in [
          theme.colors,
          theme.darkColors,
          theme.highContrastColors,
        ]) {
          for (final color in [
            0x00000000,
            0xffffffff,
            0xff114477,
            palette.surface,
          ]) {
            final trigger = DisclosureTrigger(
              summary: const Text('More'),
              expanded: true,
              onPressed: () {},
              variant: DisclosureVariant.bordered,
              showChevron: true,
              chevronColor: Color(color),
            );
            final ink = trigger.chevronInk(palette);
            expect(
              contrastRatio(ink, palette.surface),
              greaterThanOrEqualTo(4.5),
            );
            expect(
              contrastRatio(ink, palette.background),
              greaterThanOrEqualTo(4.5),
            );
          }
        }
      }
    },
  );

  test('select accepts only enabled options', () {
    final chosen = <String>[];
    final select = ArcaneSelect(
      options: const [
        ArcaneSelectOption(label: 'Open', value: 'a'),
        ArcaneSelectOption(label: 'Closed', value: 'b', disabled: true),
      ],
      onChanged: chosen.add,
    );
    for (final item in ['a', 'b', 'c']) {
      select.select(item);
    }
    expect(chosen, ['a']);
  });
  test('build failures go to the closest error boundary', () {
    final fallback = ErrorBoundary(
      fallback: (error, stack) => Text(error.toString()),
      child: const Counter(),
    );
    final context = BuildContext(
      (type) => type == ErrorBoundary ? fallback : null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    final view = context.guard(() => throw StateError('build failed'));
    expect((view as Text).data, contains('build failed'));
  });
  test('unsafe theme dimensions, insets and empty icons are rejected', () {
    const broken = ArcaneTheme(
      'Example',
      columns: ArcaneTheme.grid,
      radius: double.nan,
      inset: Adaptive(compact: -4),
      icons: ThemeIcons(expand: ''),
      reducedMotion: true,
    );
    expect(broken.motionDuration, Duration.zero);
    expect(
      validateTheme(broken),
      containsAll([
        'Non-finite theme dimension',
        'Invalid layout at 320',
        'Provide legible expansion indicators',
      ]),
    );
  });
  test('invalid layout and low contrast are rejected', () {
    const theme = ArcaneTheme(
      'invalid',
      columns: Adaptive(compact: 0),
      colors: Palette(
        0xffffffff,
        0xffffffff,
        0xffffffff,
        0xffffffff,
        0xffffffff,
        0xffffffff,
      ),
    );
    expect(
      validateTheme(theme),
      containsAll(['Invalid layout at 320', 'Insufficient text contrast']),
    );
    for (final preset in ArcaneTheme.presets) {
      for (final dark in [true, false]) {
        for (final contrast in [true, false]) {
          final variant = preset.preferences(
            dark: dark,
            highContrast: contrast,
            reduceMotion: true,
          );
          expect(validateTheme(variant), isEmpty, reason: preset.name);
          expect(variant.duration, Duration.zero);
        }
      }
    }
  });
  test('dark themes retain distinct surfaces and prioritize accessibility palettes', () {
    final backgrounds = <int>{};
    for (final theme in ArcaneTheme.presets) {
      final dark = theme.preferences(dark: true);
      expect(dark.colors, same(theme.darkColors));
      expect(dark.surfaceStyle, theme.surfaceStyle);
      expect(
        backgrounds.add(dark.colors.background),
        isTrue,
        reason: theme.name,
      );
      expect(
        theme.preferences(dark: true, highContrast: true).colors,
        same(theme.highContrastColors),
      );
    }
    const custom = ArcaneTheme(
      'Test',
      columns: ArcaneTheme.grid,
      darkColors: Palette(
        0xff101010,
        0xff101010,
        0xff101010,
        0xff101010,
        0xff101010,
        0xff101010,
      ),
    );
    expect(validateThemes([custom]), contains(contains('dark')));
  });
  test('host invalidation and late async completion', () async {
    final context = BuildContext(
      (_) => null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    var marks = 0;
    final owner = StateBinding(const Counter(), context, (change) {
      marks++;
      change();
    });
    final state = owner.state as CounterState;
    state.setState(() => state.n++);
    expect(marks, 1);
    expect((owner.build() as Text).data, '1');
    expect(
      () => owner.update(const Counter(key: Key('new'))),
      throwsStateError,
    );
    final pending = Completer<int>();
    final future = state.updateAsync(pending.future, (v) => state.n = v);
    owner.dispose();
    pending.complete(2);
    await future;
    expect(state.mounted, isFalse);
    expect(state.n, 1);
    expect(() => state.setState(() {}), throwsStateError);
  });
  test('typed routes restore and reject guarded history entries', () {
    final history = MemoryHistory(Uri.parse('/item/4'));
    final router = Router<int>(
      history: history,
      initial: 0,
      parse: (u) => int.tryParse(u.pathSegments.last),
      encode: (i) => Uri.parse('/item/$i'),
      guard: (i) => i >= 0,
      onChanged: (_) {},
    );
    expect(router.current, 4);
    expect(router.go(-1), isFalse);
    router.go(8);
    router.back();
    expect(router.current, 4);
    history.open(Uri.parse('/item/-1'));
    expect(history.location.path, '/item/4');
    router.dispose();
    history.dispose();
  });
  test('nested routes preserve query data and restore the stack', () async {
    final root = MemoryHistory();
    final branch = NestedHistory(root, ['projects', 'a b']);
    final changes = <Uri>[];
    final subscription = branch.changes.listen(changes.add);
    branch.write(Uri.parse('/notes?sort=asc'), replace: false);
    expect(root.location.toString(), '/projects/a%20b/notes?sort=asc');
    expect(branch.location.toString(), '/notes?sort=asc');
    final snapshot = root.snapshot();
    root.back();
    expect(changes, isEmpty);
    root.restore(snapshot);
    expect(changes.single.toString(), '/notes?sort=asc');
    expect(() => root.restore(['https://example.com']), throwsFormatException);
    await subscription.cancel();
    root.dispose();
  });
  test('named and aliased icons retain their meaning across sizes', () {
    final plus = ArcaneIcon.plus();
    final add = ArcaneIcon.add(size: IconSize.xl);
    expect(add.character, plus.character);
    expect(add.size.pixels, 32);
    expect(add.sized(IconSize.sm).size.pixels, 16);
    expect(Button(icon: ArcaneIcon.arrowRight()).accessibleName, 'arrow right');
    expect(Button(icon: plus, loading: true).accessibleName, 'Loading…');
  });
  test('theme coverage and breakpoints', () {
    expect(
      [
        599,
        600,
        1023,
        1024,
        1439,
        1440,
      ].map((w) => WidthClass.at(w.toDouble()).index),
      [0, 1, 1, 2, 2, 3],
    );
    for (final t in ArcaneTheme.presets) {
      expect(validateTheme(t), isEmpty, reason: t.name);
    }
  });
  test(
    'platform cancellation, missing capability and streaming limit',
    () async {
      final s = PlatformServices();
      expect(
        (await s.call(Operation.camera, null)).status,
        ServiceStatus.unavailable,
      );
      s.register(
        Operation.camera,
        (_) => const Result.problem(ServiceStatus.cancelled),
      );
      expect(
        (await s.call(Operation.camera, null)).status,
        ServiceStatus.cancelled,
      );
      s.register(Operation.camera, (_) => throw StateError('offline'));
      expect(
        (await s.call(Operation.camera, null)).status,
        ServiceStatus.failure,
      );
      expect(() => safeName('../image.png'), throwsArgumentError);
      final file = SharedFile('stream', 3, () => Stream.value([1, 2, 3]));
      await expectLater(file.bytes(limit: 2), throwsStateError);
    },
  );
  test('only complete streams can be previewed or stored', () async {
    SharedFile sample(int length) => SharedFile(
      'file.bin',
      length,
      () => Stream.fromIterable([
        [1],
        [2, 3],
      ]),
    );
    await expectLater(sample(3).bytes(limit: 3), completion([1, 2, 3]));
    for (final length in [-1, 2, 4]) {
      await expectLater(sample(length).bytes(), throwsFormatException);
    }
  });
  test('every Ascii scene is deterministic and bounded', () {
    for (final effect in AsciiEffect.values) {
      String render() {
        final grid = AsciiGrid(40, 16, seed: 405)
          ..frame(effect, 7, pointerX: .4, pointerY: .2);
        return grid.text;
      }

      final text = render();
      expect(render(), text);
      expect(text.split('\n'), hasLength(16));
      expect(
        text.split('\n').every((r) => r.length <= 40),
        isTrue,
        reason: effect.name,
      );
    }
    expect(asciiBanner('Arcane'), isNotEmpty);
    expect(asciiWaveform([0, .5, 1]), contains('\n'));
    expect(
      AsciiRaster(
        1,
        1,
        Uint8List.fromList([255, 255, 255, 255]),
      ).convert(columns: 1).text,
      isNotEmpty,
    );
  });
}
