import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('external choices enforce limits, preserve typed values and ignore old searches', () {
    final ctx = BuildContext(
      (_) => null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    const options = [
      ComboboxOption(value: 1, label: 'Review', subtitle: 'Early'),
      ComboboxOption(value: 2, label: 'Review', subtitle: 'Late'),
      ComboboxOption(value: 3, label: 'Unavailable', disabled: true),
    ];
    final events = <Object>[];
    ArcaneSelectDialog<int> picker({
      String query = '',
      bool loading = false,
      bool multi = true,
      bool disabled = false,
    }) => ArcaneSelectDialog<int>(
      options: options,
      values: const [1],
      value: 2,
      multiSelect: multi,
      searchable: true,
      isOpen: true,
      maxSelections: 1,
      clearable: true,
      disabled: disabled,
      loading: loading,
      onSelect: events.add,
      onToggle: () => events.add('toggle'),
      onSearchChange: events.add,
      searchQuery: query,
      filteredOptions: query == 'none' ? [] : [options[1]],
      onClear: () => events.add('clear'),
    );
    final binding = StateBinding(picker(), ctx, (change) => change());
    addTearDown(binding.dispose);
    Collection view() => binding.build() as Collection;
    ArcaneDialog dialog() => view().children.last as ArcaneDialog;
    final checks = dialog().children!.whereType<Checkbox>().toList();
    expect(checks.first.value, isTrue);
    expect(checks[1].onChanged, isNull);
    expect(checks.last.onChanged, isNull);
    checks.first.onChanged!(false);
    final input = dialog().children!.first as TextInput;
    input.onChanged!('late');
    binding.update(picker(query: 'late', multi: false));
    final choice = dialog().children!.whereType<Button>().single;
    expect(choice.pressed, isTrue);
    choice.onPressed!();
    expect(dialog().isOpen, isTrue);
    (view().children[1] as Button).onPressed!();
    binding.update(picker(query: 'late', loading: true));
    expect(dialog().children!.whereType<Text>().single.data, 'Loading...');
    binding.update(picker(query: 'none'));
    expect(
      dialog().children!.whereType<Text>().single.data,
      'No options found',
    );
    binding.update(picker(disabled: true));
    expect(dialog().isOpen, isFalse);
    choice.onPressed!();
    input.onChanged!('old');
    checks.first.onChanged!(false);
    expect(events, [1, 'late', 2, 'clear']);
  });

  test('named checkboxes and switches keep their intent and form data', () {
    final ctx = BuildContext(
      (_) => null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    const checks = [
      ArcaneCheckbox.primary(checked: false),
      ArcaneCheckbox.success(
        checked: true,
        value: 'approved',
        group: 'review',
        ariaLabel: 'Approve',
      ),
      ArcaneCheckbox.warning(checked: false),
      ArcaneCheckbox.destructive(checked: true),
    ];
    const toggles = [
      ArcaneToggleSwitch.primary(value: false),
      ArcaneToggleSwitch.success(
        value: true,
        labelLeft: true,
        itemValue: 'push',
        group: 'alerts',
      ),
      ArcaneToggleSwitch.warning(value: false),
      ArcaneToggleSwitch.destructive(value: true),
    ];
    const colors = [
      ColorVariant.primary,
      ColorVariant.success,
      ColorVariant.warning,
      ColorVariant.destructive,
    ];
    expect(checks.map((c) => (c.build(ctx) as Checkbox).color), colors);
    expect(toggles.map((t) => (t.build(ctx) as ToggleSwitch).color), colors);
    final check = checks[1].build(ctx) as Checkbox;
    final toggle = toggles[1].build(ctx) as ToggleSwitch;
    expect(
      (check.value, check.itemValue, check.group, check.ariaLabel, check.label),
      (true, 'approved', 'review', 'Approve', ''),
    );
    expect(
      (toggle.value, toggle.itemValue, toggle.group, toggle.labelLeft),
      (true, 'push', 'alerts', true),
    );
    expect(
      (ArcaneCheckbox(
        checked: true,
        disabled: true,
        onChanged: (_) {},
      ).build(ctx) as Checkbox).onChanged,
      isNull,
    );
    for (final theme in ArcaneTheme.presets) {
      for (final p in [
        theme.colors,
        theme.darkColors,
        theme.highContrastColors,
      ]) {
        for (final color in ColorVariant.values) {
          expect(
            contrastRatio(color.ink(p), p.surface),
            greaterThanOrEqualTo(4.5),
          );
        }
      }
    }
  });

  test('pagination retains both edges and bounds work on large lists', () {
    List<int?> pages(int page, int count, {int siblings = 1}) =>
        ArcanePagination(
          currentPage: page,
          totalPages: count,
          siblingCount: siblings,
        ).pageNumbers;
    expect(pages(1, 7), [1, 2, 3, 4, 5, 6, 7]);
    expect(pages(1, 8), [1, 2, 3, 4, 5, null, 8]);
    expect(pages(9, 10), [1, null, 6, 7, 8, 9, 10]);
    expect(pages(7, 14, siblings: 0), [1, null, 7, null, 14]);
    expect(pages(10, 1000000000), [1, null, 9, 10, 11, null, 1000000000]);
    for (var n = 1; n < 24; n++) {
      for (var i = 1; i <= n; i++) {
        for (var s = 0; s <= 4; s++) {
          final items = pages(i, n, siblings: s);
          final visible = items.whereType<int>().toList();
          expect(visible, containsAll({1, i, n}));
          expect(visible, visible.toSet().toList()..sort());
          expect(items.length, lessThanOrEqualTo(5 + 2 * s));
        }
      }
    }
  });

  test('explicit pagination preserves gaps and skips unavailable actions', () {
    final ctx = BuildContext(
      (_) => null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    final changes = <int>[];
    Wrap render(List<int?> pages) => ArcanePagination(
      currentPage: 2,
      totalPages: 3,
      variant: PaginationStyle.simple,
      pageNumbers: pages,
      showPageCount: true,
      onPageChange: changes.add,
    ).build(ctx) as Wrap;
    final bar = render([0, 2, null, 3, 5]);
    final buttons = bar.children.whereType<PageButton>().toList();
    expect(buttons.map((b) => b.label), [
      '«',
      '←',
      '0',
      '2',
      '3',
      '5',
      '→',
      '»',
    ]);
    expect(buttons.where((b) => b.current).single.label, '2');
    expect(buttons.where((b) => !b.enabled).map((b) => b.label), [
      '0',
      '2',
      '5',
    ]);
    expect(bar.children.whereType<Text>().map((t) => t.data), [
      '…',
      'Page 2 of 3',
    ]);
    buttons[4].onPressed!();
    expect(changes, [3]);
    final empty = render([]);
    expect(empty.children.whereType<PageButton>().map((b) => b.label), [
      '«',
      '←',
      '→',
      '»',
    ]);
    expect(empty.children.whereType<Text>().single.data, 'Page 2 of 3');
  });

  test('simple pagination only exposes available actions and a count', () {
    final ctx = BuildContext(
      (_) => null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    final changes = <int>[];
    final pager = ArcanePagination.simple(
      currentPage: 1,
      totalPages: 5,
      onPageChange: changes.add,
      size: PaginationSize.lg,
    );
    expect(pager.pageNumbers, isEmpty);
    expect(
      (pager.showFirstLast, pager.showPageCount, pager.siblingCount),
      (false, true, 0),
    );
    final buttons = (pager.build(ctx) as Wrap).children.whereType<Button>();
    expect(buttons.map((b) => b.label), ['← Previous', 'Next →']);
    expect(buttons.first.enabled, isFalse);
    expect(buttons.last.size, ButtonSize.lg);
    buttons.last.onPressed!();
    expect(changes, [2]);
  });

  test(
    'theme validation rejects ambiguous names and unreadable alpha values',
    () {
      expect(validateThemes(ArcaneTheme.presets), isEmpty);
      expect(validateThemes([]), isNotEmpty);
      const duplicate = ArcaneTheme('shadcn', columns: ArcaneTheme.grid);
      expect(
        validateThemes([ArcaneTheme.shadcn, duplicate]),
        contains('Duplicate theme name shadcn'),
      );
      const faded = ArcaneTheme(
        'Transparent',
        columns: ArcaneTheme.grid,
        colors: Palette(
          0xffffffff,
          0xffffffff,
          0x00000000,
          0xff101010,
          0xff020202,
          0xffffffff,
        ),
      );
      expect(
        validateTheme(faded),
        contains('Palette colors must be opaque ARGB for contrast validation'),
      );
    },
  );

  test(
    'slider modes preserve raw inputs and dispatch only active requests',
    () {
      final events = <Object>[];
      ArcaneSlider slider(bool range, {bool disabled = false}) =>
          ArcaneSlider.controlled(
            isRange: range,
            min: 2,
            max: 12,
            step: 2,
            rangeMax: 10,
            disabled: disabled,
            onChanged: events.add,
            onRangeChanged: (low, high) => events.add((low, high)),
          );
      final single = slider(false);
      expect(single.value, 0);
      expect(single.effectiveValue, 2);
      single.change(5);
      single.changeRange(2, 4);
      final range = slider(true);
      expect(range.rangeMin, isNull);
      expect(range.effectiveMin, 2);
      expect(range.effectiveMax, 10);
      range.change(4);
      range.changeRange(12, 10);
      range.changeRange(2, 8.5);
      slider(true, disabled: true).changeRange(4, 6);
      slider(false, disabled: true).change(8);
      expect(events, [6, (10, 10), (2, 8)]);
      expect(
        const ArcaneSlider.controlled(
          isRange: true,
          min: 3,
          max: 9,
          value: -1,
        ).effectiveMax,
        9,
      );
      expect(
        const ArcaneSlider.controlled(
          rangeMin: 20,
          rangeMax: 10,
        ).effectiveValue,
        0,
      );
      expect(
        () =>
            ArcaneSlider.controlled(isRange: true, rangeMin: 20, rangeMax: 10),
        throwsA(isA<AssertionError>()),
      );
    },
  );
  test('stepped sliders use their own base and never cross bounds', () {
    final pairs = <(double, double)>[];
    final track = ArcaneSlider.range(
      min: -2,
      max: 9,
      step: 2,
      minValue: 0,
      maxValue: 6,
      onRangeChanged: (l, h) => pairs.add((l, h)),
    );
    track.changeRange(-2.3, 5.8);
    track.changeRange(9, 6);
    track.changeRange(0, -1);
    expect(pairs, [(-2, 6), (6, 6), (0, 0)]);
    expect(track.snap(9), 8);
    expect(track.divisions, isNull);
    expect(const ArcaneSlider.primary(value: 2, step: 2).divisions, 50);
    expect(
      const ArcaneSlider.warning(
        value: 2,
        valuePrefix: '~',
        valueSuffix: 'ms',
        valueDecimals: 1,
      ).format(2),
      '~2.0ms',
    );
  });

  final context = BuildContext(
    (_) => null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );

  test('a reopened combobox ignores the prior dialog and its choices', () {
    final events = <Object?>[];
    final binding = StateBinding(
      ArcaneCombobox<int>(
        options: const [ComboboxOption(value: 1, label: 'Red')],
        onSearch: events.add,
        onChanged: events.add,
      ),
      context,
      (change) => change(),
    );
    addTearDown(binding.dispose);
    Collection view() => binding.build() as Collection;
    void open() =>
        view().children.whereType<ChoiceTrigger>().single.onPressed!();
    ArcaneDialog dialog() => view().children.whereType<ArcaneDialog>().single;
    open();
    final previous = dialog();
    previous.onClose!();
    open();
    previous.children!.whereType<TextInput>().single.onChanged!('stale');
    previous.children!.whereType<Button>().single.onPressed!();
    previous.onClose!();
    expect(dialog().isOpen, isTrue);
    expect(events, isEmpty);
    dialog().children!.whereType<Button>().single.onPressed!();
    expect(events, [1]);
  });

  test('external combobox waits for results before accepting a choice', () {
    final events = <Object?>[];
    ArcaneCombobox<int> picker(int value) => ArcaneCombobox<int>(
      options: [
        ComboboxOption(value: value, label: value == 1 ? 'Red' : 'Blue'),
      ],
      onSearch: events.add,
      onChanged: events.add,
      externalFilter: true,
    );
    final binding = StateBinding(picker(1), context, (change) => change());
    addTearDown(binding.dispose);
    Collection view() => binding.build() as Collection;
    ArcaneDialog dialog() => view().children.whereType<ArcaneDialog>().single;
    view().children.whereType<ChoiceTrigger>().single.onPressed!();
    final prior = dialog().children!.whereType<Button>().single;
    dialog().children!.whereType<TextInput>().single.onChanged!('Blue');
    prior.onPressed!();
    expect(events, ['Blue']);
    expect(dialog().children!.whereType<Button>(), isEmpty);
    expect(dialog().children!.whereType<Text>().single.data, 'Loading...');
    binding.update(picker(2));
    expect(dialog().children!.whereType<TextInput>().single.value, 'Blue');
    dialog().children!.whereType<Button>().single.onPressed!();
    expect(events, ['Blue', 2, '']);
  });

  test('a delayed combobox response cannot replace a newer result', () {
    final events = <Object?>[];
    ArcaneCombobox<String> picker(String term) => ArcaneCombobox<String>(
      options: [ComboboxOption(value: term, label: 'Choice $term')],
      onSearch: events.add,
      onChanged: events.add,
      externalFilter: true,
      resultsQuery: term,
      loadingText: 'Searching',
    );
    final binding = StateBinding(picker(''), context, (change) => change());
    addTearDown(binding.dispose);
    Collection view() => binding.build() as Collection;
    ArcaneDialog dialog() => view().children.whereType<ArcaneDialog>().single;
    Iterable<Button> rows() => dialog().children!.whereType<Button>();
    void open() =>
        view().children.whereType<ChoiceTrigger>().single.onPressed!();
    open();
    final field = dialog().children!.whereType<TextInput>().single;
    field.onChanged!('B');
    field.onChanged!('Blue');
    binding.update(picker('B'));
    expect(rows(), isEmpty);
    expect(dialog().children!.whereType<Text>().single.data, 'Searching');
    binding.update(picker('Blue'));
    final current = rows().single;
    expect(current.label, 'Choice Blue');
    binding.update(picker('B'));
    current.onPressed!();
    expect(rows(), isEmpty);
    expect(events, ['B', 'Blue']);
    binding.update(picker('Blue'));
    rows().single.onPressed!();
    expect(events, ['B', 'Blue', 'Blue', '']);
    open();
    expect(rows(), isEmpty);
    binding.update(picker(''));
    expect(rows().single.label, 'Choice ');
  });

  test(
    'controlled choices wait for the latest query and discard it on close',
    () {
      final events = <Object>[];
      ArcaneSelectDialog<int> picker(String term, {bool open = true}) =>
          ArcaneSelectDialog<int>(
            isOpen: open,
            searchable: true,
            onSearchChange: events.add,
            onSelect: events.add,
            options: const [ComboboxOption(value: 1, label: 'Red')],
            searchQuery: term,
            filteredOptions: [ComboboxOption(value: 2, label: term)],
          );
      final binding = StateBinding(picker(''), context, (change) => change());
      addTearDown(binding.dispose);
      ArcaneDialog dialog() => (binding.build() as Collection).children
          .whereType<ArcaneDialog>()
          .single;
      TextInput input() => dialog().children!.whereType<TextInput>().single;
      final old = dialog().children!.whereType<Button>().single;
      input().onChanged!('B');
      input().onChanged!('Blue');
      old.onPressed!();
      expect(events, ['B', 'Blue']);
      binding.update(picker('B'));
      expect(input().value, 'Blue');
      expect(dialog().children!.whereType<Button>(), isEmpty);
      expect(dialog().children!.whereType<Text>().single.data, 'Loading...');
      binding.update(picker('Blue'));
      dialog().children!.whereType<Button>().single.onPressed!();
      expect(events, ['B', 'Blue', 2]);
      input().onChanged!('Red');
      binding.update(picker('', open: false));
      binding.update(picker('Green'));
      expect(input().value, 'Green');
      expect(dialog().children!.whereType<Button>().single.label, 'Green');
    },
  );

  test(
    'selector preserves typed values across duplicate labels and filtering',
    () {
      final changes = <int?>[];
      ArcaneCombobox<int> picker({
        int? selected,
        bool readOnly = false,
        bool clear = true,
      }) => Selector<int>(
        values: const [11, 12, 13],
        labelBuilder: (i) => i == 13 ? 'Done' : 'Review',
        value: selected,
        label: 'Stage',
        id: 'stage',
        placeholder: 'Choose a stage',
        onChanged: readOnly ? null : changes.add,
        canUnselect: clear,
      ).build(context) as ArcaneCombobox<int>;
      final binding = StateBinding(picker(), context, (change) => change());
      addTearDown(binding.dispose);
      Collection view() => binding.build() as Collection;
      ChoiceTrigger trigger() =>
          view().children.whereType<ChoiceTrigger>().single;
      ArcaneDialog dialog() => view().children.whereType<ArcaneDialog>().single;
      List<Button> options() => dialog().children!.whereType<Button>().toList();
      TextInput search() => dialog().children!.whereType<TextInput>().single;
      expect(trigger().id, 'stage-trigger');
      expect(trigger().label, 'Choose a stage');
      trigger().onPressed!();
      expect(dialog().id, 'stage');
      expect(trigger().expanded, isTrue);
      final hidden = options().last;
      search().onChanged!('REV');
      hidden.onPressed!();
      expect(changes, isEmpty);
      expect(options().map((b) => b.label), ['Review', 'Review']);
      options().last.onPressed!();
      expect(changes, [12]);
      expect(trigger().expanded, isFalse);
      expect(trigger().label, 'Choose a stage');
      binding.update(picker(selected: 12));
      final clear = view().children.whereType<Button>().last;
      expect(clear.label, 'Clear');
      expect(clear.accessibleName, 'Clear Stage');
      trigger().onPressed!();
      expect(search().value, '');
      expect(options().map((b) => b.pressed), [false, true, false]);
      final oldChoice = options().first;
      dialog().onClose!();
      clear.onPressed!();
      expect(changes, [12, null]);
      expect(trigger().label, 'Review');
      binding.update(picker(selected: 11, clear: false));
      expect(view().children.whereType<Button>(), hasLength(1));
      trigger().onPressed!();
      oldChoice.onPressed!();
      clear.onPressed!();
      expect(trigger().expanded, isTrue);
      binding.update(picker(selected: 11, readOnly: true));
      expect(trigger().expanded, isFalse);
      expect(trigger().enabled, isFalse);
      expect(changes, [12, null]);
    },
  );

  test(
    'simple string menus keep their labels, option values and full width',
    () {
      final changes = <String>[];
      final menu = ArcaneSelect.strings(
        options: const ['Red', 'Blue'],
        value: 'Red',
        label: 'Color',
        onChanged: changes.add,
      );
      expect(menu.selection, 'Red');
      expect(menu.fullWidth, isTrue);
      expect(menu.options.map((item) => item.label), ['Red', 'Blue']);
      menu.select('Blue');
      menu.select('Other');
      expect(changes, ['Blue']);
    },
  );

  test('radio values are typed and read-only options cannot dispatch', () {
    final changed = <int>[];
    final group = ArcaneRadioGroup<int>(
      value: 14,
      options: const [
        RadioOption(value: 14, label: 'A'),
        RadioOption(value: 29, label: 'B', disabled: true),
        RadioOption(value: 42, label: 'C'),
      ],
      onChanged: changed.add,
    );
    expect(group.selectedIndex, 0);
    for (final index in [null, -1, 0, 1, 3, 2]) {
      group.select(index);
    }
    expect(changed, [42]);
  });

  test('toggle groups use only the active mode and its callback', () {
    final single = <String?>[];
    final multiple = <Set<String>>[];
    final items = [
      ToggleGroupItem.text('a'),
      ToggleGroupItem.text('b'),
      ToggleGroupItem.text('c', disabled: true),
    ];
    ArcaneToggleGroup group(ToggleGroupType type, {bool active = true}) =>
        ArcaneToggleGroup.controlled(
          type: type,
          items: items,
          value: 'a',
          values: const {'b'},
          onChanged: !active && type == ToggleGroupType.single
              ? null
              : single.add,
          onMultiChanged: !active && type == ToggleGroupType.multiple
              ? null
              : multiple.add,
        );
    for (final mode in ToggleGroupType.values) {
      final readOnly = group(mode, active: false);
      expect(readOnly.enabled, isFalse);
      readOnly.toggle('b');
      final wrapper = readOnly.build(context) as ControlGroup;
      final row = wrapper.child as Wrap;
      expect(
        row.children.cast<Button>().every((item) => !item.enabled),
        isTrue,
      );
    }
    expect(single, isEmpty);
    expect(multiple, isEmpty);
    final one = group(ToggleGroupType.single);
    expect(one.selected('a'), isTrue);
    expect(one.selected('b'), isFalse);
    one.toggle('c');
    one.toggle('a');
    one.toggle('b');
    final many = group(ToggleGroupType.multiple);
    expect(many.selected('a'), isFalse);
    expect(many.selected('b'), isTrue);
    many.toggle('a');
    many.toggle('c');
    many.toggle('b');
    expect(single, [null, 'b']);
    expect(multiple, [
      {'b', 'a'},
      <String>{},
    ]);
    expect(many.values, {'b'});
  });

  test('controlled toggles make fresh sets and respect disabled options', () {
    const original = {'a'};
    final changes = <Set<String>>[];
    final items = [
      ToggleGroupItem.text('a'),
      ToggleGroupItem.text('b'),
      ToggleGroupItem.text('c', disabled: true),
    ];
    final group = ArcaneToggleGroup.multiple(
      items: items,
      values: original,
      onMultiChanged: changes.add,
    );
    group.toggle('b');
    group.toggle('c');
    group.toggle('unknown');
    group.toggle('a');
    expect(changes, [
      {'a', 'b'},
      <String>{},
    ]);
    expect(group.values, {'a'});
    final single = <String?>[];
    final choice = ArcaneToggleGroup(
      items: items,
      value: 'a',
      onChanged: single.add,
    );
    choice.toggle('a');
    choice.toggle('b');
    expect(single, [null, 'b']);
  });

  test('cycle wraps to the first value, and empty choices stay inert', () {
    final changes = <int>[];
    final cycle = ArcaneCycleButton<int>(
      options: const [CycleOption(value: 4), CycleOption(value: 7)],
      value: 7,
      onChanged: changes.add,
    );
    (cycle.build(context) as Button).onPressed!();
    expect(changes, [4]);
    expect(
      const ArcaneCycleButton<int>(options: [], value: 1).build(context),
      isA<SizedBox>(),
    );
  });

  test(
    'search supports aliases, a custom predicate and external filtering',
    () {
      const options = [
        ComboboxOption(value: 10, label: 'Mira', keywords: ['Art']),
        ComboboxOption(value: 20, label: 'Lee'),
      ];
      expect(
        const ArcaneCombobox(options: options).filtered('ARt').single.value,
        10,
      );
      expect(
        ArcaneCombobox(
          options: options,
          filterFn: (item, q) => item.value.toString() == q,
        ).filtered('20').single.label,
        'Lee',
      );
      expect(
        const ArcaneCombobox(
          options: options,
          externalFilter: true,
        ).filtered('absent'),
        same(options),
      );
    },
  );

  test(
    'week numbers and selection use calendar dates across year boundaries',
    () {
      expect(isoWeek(DateTime(2021, 1, 1)), 53);
      expect(isoWeek(DateTime(2021, 1, 4)), 1);
      expect(isoWeek(DateTime(2025, 12, 31)), 1);
      final range = DateRange.ordered(
        DateTime(2027, 1, 2),
        DateTime(2026, 12, 31, 22),
      );
      expect(range.start.day, 31);
      expect(range.contains(DateTime.utc(2026, 12, 31)), isTrue);
      expect(range.contains(DateTime(2027, 1, 2, 20)), isTrue);
      expect(range.contains(DateTime(2027, 1, 3)), isFalse);
    },
  );
}
