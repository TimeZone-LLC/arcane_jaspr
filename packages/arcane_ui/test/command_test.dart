import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('controlled commands keep the draft while waiting and dispatch only the current item', () {
    final events = <String>[];
    void close() => events.add('close');
    ArcaneCommand palette(String query, String key, {bool open = true}) =>
        ArcaneCommand.controlled(
          isOpen: open,
          externalFilter: true,
          searchQuery: query,
          groups: [
            CommandGroup(
              heading: 'Files',
              items: [
                CommandItem(
                  label: 'Open',
                  disabled: true,
                  onSelect: () => events.add('disabled'),
                ),
                CommandItem(label: 'Open', onSelect: () => events.add(key)),
              ],
            ),
          ],
          filteredItems: const [CommandItem(label: 'Open')],
          onSearch: (q) => events.add('search $q'),
          onClose: close,
          onSelectItem: (item) {
            events.add('parent');
            item.onSelect!();
            close();
          },
        );
    final binding = StateBinding(
      palette('summary', 'old'),
      BuildContext(
        (_) => null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      ),
      (change) => change(),
    );
    addTearDown(binding.dispose);
    List<Widget> rows() =>
        (((binding.build() as ArcaneDialog).child as CommandRegion).child
                as Collection)
            .children;
    TextInput input() => rows().first as TextInput;
    expect(input().value, 'summary');
    final buttons = rows().whereType<Button>().toList();
    expect(buttons.map((b) => b.enabled), [false, true]);
    final previous = input();
    final oldClose = (binding.build() as ArcaneDialog).onClose!;
    previous.onChanged!('no');
    previous.onChanged!('notes');
    previous.onSubmitted!('notes');
    buttons.last.onPressed!();
    expect(rows().whereType<Button>(), isEmpty);
    binding.update(palette('no', 'intermediate'));
    expect(input().value, 'notes');
    expect(rows().whereType<Button>(), isEmpty);
    input().onSubmitted!('notes');
    binding.update(palette('summary', 'stale'));
    expect(input().value, 'notes');
    input().onSubmitted!('notes');
    expect(events, ['search no', 'search notes']);
    binding.update(palette('notes', 'new'));
    previous.onSubmitted!('notes');
    buttons.last.onPressed!();
    final current = input();
    current.onSubmitted!('summary');
    expect(events, ['search no', 'search notes']);
    current.onSubmitted!('notes');
    current.onSubmitted!('notes');
    expect(events, ['search no', 'search notes', 'parent', 'new', 'close']);
    expect((binding.build() as ArcaneDialog).isOpen, isFalse);
    binding.update(palette('notes', 'new', open: false));
    binding.update(palette('other', 'reopened'));
    expect(input().value, 'other');
    oldClose();
    expect((binding.build() as ArcaneDialog).isOpen, isTrue);
    (binding.build() as ArcaneDialog).onClose!();
    expect(events.last, 'close');
    expect(events.length, 6);
  });

  test('a controlled local search retains group ordering and recomputes immediate submission', () {
    final events = <String>[];
    final command = ArcaneCommand.controlled(
      isOpen: true,
      searchQuery: ' write ',
      onClose: () => events.add('close'),
      groups: [
        CommandGroup(
          items: [
            CommandItem(label: 'Open', onSelect: () => events.add('open')),
            CommandItem(
              label: 'Save',
              keywords: const ['write'],
              onSelect: () => events.add('save'),
            ),
          ],
        ),
      ],
    );
    final binding = StateBinding(
      command,
      BuildContext(
        (_) => null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      ),
      (change) => change(),
    );
    addTearDown(binding.dispose);
    final region = (binding.build() as ArcaneDialog).child as CommandRegion;
    final children = (region.child as Collection).children;
    expect(children.whereType<Button>().single.label, 'Save');
    final field = children.first as TextInput;
    field.onChanged!(' Open ');
    field.onSubmitted!(' Open ');
    expect(events, ['open', 'close']);
  });

  const groups = [
    CommandGroup(
      heading: 'Files',
      items: [
        CommandItem(label: 'Open', keywords: ['load']),
        CommandItem(label: 'Save', keywords: ['write']),
      ],
    ),
    CommandGroup(
      heading: 'Edit',
      items: [CommandItem(label: 'Paste')],
    ),
  ];
  test('external groups can refresh without an explicit query', () {
    final events = <String>[];
    ArcaneCommand view(String version) => ArcaneCommand.controlled(
      isOpen: true,
      externalFilter: true,
      onSearch: events.add,
      groups: [
        CommandGroup(
          items: [
            CommandItem(label: 'Report', onSelect: () => events.add(version)),
          ],
        ),
      ],
    );
    final binding = StateBinding(
      view('old'),
      BuildContext(
        (_) => null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      ),
      (change) => change(),
    );
    addTearDown(binding.dispose);
    List<Widget> rows() =>
        (((binding.build() as ArcaneDialog).child as CommandRegion).child
                as Collection)
            .children;
    final old = rows().first as TextInput;
    old.onChanged!('today');
    expect(rows().whereType<Button>(), isEmpty);
    binding.update(view('new'));
    old.onChanged!('stale input');
    final current = rows().first as TextInput;
    expect(current.value, 'today');
    current.onSubmitted!('today');
    expect(events, ['today', 'new']);
  });

  test('grouped filtering supports keywords and caller ordering', () {
    const palette = ArcaneCommand(groups: groups);
    expect(palette.matches('LOA').single.items.single.label, 'Open');
    expect(palette.matches('sav').single.heading, 'Files');
    expect(palette.matches('missing'), isEmpty);
    expect(
      const ArcaneCommand(
        groups: groups,
        externalFilter: true,
      ).matches('missing').length,
      2,
    );
    final custom = ArcaneCommand(
      groups: groups,
      filterFn: (item, q) => item.label.endsWith(q),
    );
    expect(custom.matches('e').map((g) => g.items.single.label), [
      'Save',
      'Paste',
    ]);
  });
  test('immediate submit follows the latest local query and skips disabled results', () {
    final events = <String>[];
    ArcaneCommand palette({bool external = false}) => ArcaneCommand(
      isOpen: true,
      externalFilter: external,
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
              disabled: true,
              onSelect: () => events.add('disabled'),
            ),
            CommandItem(
              label: 'Project',
              keywords: ['details'],
              onSelect: () => events.add('project'),
            ),
          ],
        ),
      ],
    );
    final binding = StateBinding(
      palette(external: true),
      BuildContext(
        (_) => null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      ),
      (change) => change(),
    );
    addTearDown(binding.dispose);
    TextInput field() {
      final region = (binding.build() as ArcaneDialog).child as CommandRegion;
      return (region.child as Collection).children.first as TextInput;
    }

    final external = field();
    external.onChanged!('det');
    external.onSubmitted!('det');
    // Rebuilding the field alone does not supply results for the new query.
    field().onSubmitted!('det');
    expect(events, isEmpty);
    binding.update(palette());
    final old = field();
    binding.update(palette());
    final current = field();
    current.onChanged!('missing');
    current.onSubmitted!('missing');
    current.onChanged!('details');
    old.onSubmitted!('details');
    current.onSubmitted!('missing');
    expect(events, isEmpty);
    current.onSubmitted!('details');
    current.onSubmitted!('details');
    expect(events, ['project', 'close']);
  });

  test('replaced results and disabled commands cannot dispatch', () {
    final log = <String>[];
    ArcaneCommand palette(String label) => ArcaneCommand(
      isOpen: true,
      onClose: () => log.add('closed'),
      onSearch: log.add,
      groups: [
        CommandGroup(
          items: [
            CommandItem(
              label: 'Disabled',
              disabled: true,
              onSelect: () => log.add('disabled'),
            ),
            CommandItem(label: label, onSelect: () => log.add(label)),
          ],
        ),
      ],
    );
    final a = StateBinding(
      palette('old'),
      BuildContext(
        (_) => null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      ),
      (change) => change(),
    );
    addTearDown(a.dispose);
    List<Widget> results() =>
        (((a.build() as ArcaneDialog).child as CommandRegion).child
                as Collection)
            .children;
    final before = results();
    expect((before[1] as Button).enabled, isFalse);
    final old = (before[2] as Button).onPressed!;
    a.update(palette('new'));
    old();
    expect(log, isEmpty);
    (results().first as TextInput).onChanged!('ne');
    final submit = (results().first as TextInput).onSubmitted!;
    submit('ne');
    submit('ne');
    expect(log, ['ne', 'new', 'closed']);
    expect((a.build() as ArcaneDialog).isOpen, isFalse);
  });
}
