import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test(
    'dropdown triggers replace child activation and preserve button state',
    () {
      final events = <String>[];
      final items = [
        MenuItemAction(label: 'Review', onSelect: () => events.add('review')),
      ];
      for (final trigger in [
        DeleteIconButton(onPressed: () => events.add('delete')),
        IconButton(icon: ArcaneIcon.plus(), tooltip: 'Add', href: '/create'),
        Fab(icon: ArcaneIcon.plus(), label: 'New', href: '/new'),
        ArcaneCycleButton<int>(
          value: 0,
          options: const [CycleOption(value: 0), CycleOption(value: 1)],
          onChanged: (_) => events.add('cycle'),
        ),
        ArcaneToggleButton(value: true, onChanged: (_) => events.add('toggle')),
        NavigationAction(
          button: Button(
            label: 'Home',
            onPressed: () => events.add('navigate'),
          ),
        ),
        const Button(id: 'save', label: 'Save', type: ButtonType.submit),
      ]) {
        final menu = ArcaneDropdownMenu(trigger: trigger, items: items);
        final button = menu.triggerButton(() => events.add('open'));
        expect(button.child, isNull);
        expect(button.destination, isNull);
        expect(button.type, ButtonType.button);
        if (trigger is Button) expect(button.id, 'save');
        button.onPressed!();
      }
      expect(events, List.filled(7, 'open'));
      for (final trigger in [
        IconButton(icon: ArcaneIcon.plus(), disabled: true),
        IconButton(icon: ArcaneIcon.plus(), loading: true),
        const ArcaneCycleButton<int>(value: 0, options: []),
        const ArcaneToggleButton(value: true, disabled: true),
      ]) {
        final menu = ArcaneDropdownMenu(trigger: trigger, items: items);
        expect(menu.enabled, isFalse);
        expect(menu.triggerButton(() {}).enabled, isFalse);
      }
    },
  );

  test(
    'context triggers preserve submit and reset just like primary callbacks',
    () {
      for (final type in [ButtonType.submit, ButtonType.reset]) {
        final button = Button(label: 'Editor', type: type);
        final menu = ArcaneContextMenu(
          trigger: button,
          items: [MenuItemAction(label: 'Review', onSelect: () {})],
        );
        expect(menu.triggerButton(() {}), same(button));
      }
    },
  );

  test('only the selected menu can send a close request', () {
    final changes = <int?>[];
    final context = BuildContext(
      (_) => null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    List<ArcaneDropdownMenu> entries(int? index) {
      final bar = ArcaneMenubar(
        menus: const [
          ArcaneMenubarMenu(label: 'File', items: []),
          ArcaneMenubarMenu(label: 'Edit', items: []),
        ],
        openMenuIndex: index,
        onMenuChange: changes.add,
      );
      return (bar.build(context) as Wrap).children.cast<ArcaneDropdownMenu>();
    }

    final menus = entries(1);
    expect(menus.map((menu) => menu.isOpen), [false, true]);
    menus.first.onOpenChange!(false);
    expect(changes, isEmpty);
    menus.last.onOpenChange!(false);
    menus.first.onOpenChange!(true);
    expect(changes, [null, 0]);
    expect(entries(null).map((menu) => menu.isOpen), [false, false]);
    expect(entries(3).map((menu) => menu.isOpen), [false, false]);
  });

  test(
    'menus expose valid destinations and explicit callbacks take precedence',
    () {
      final visits = <String>[];
      void navigate(Uri uri) => visits.add(uri.toString());
      final route = MenuItemAction(
        label: 'Guide',
        href: ' /guide?topic=menu ',
        onNavigate: navigate,
      );
      expect(route.destination, Uri.parse('/guide?topic=menu'));
      route.activate();
      final callback = MenuItemAction(
        label: 'Save',
        href: '/ignored',
        onNavigate: navigate,
        onSelect: () => visits.add('saved'),
      );
      expect(callback.destination, isNull);
      callback.activate();
      for (final item in [
        MenuItemAction(
          label: 'Disabled',
          href: '/hidden',
          disabled: true,
          onNavigate: navigate,
        ),
        MenuItemAction(label: 'Blank', href: ' ', onNavigate: navigate),
        MenuItemAction(
          label: 'Unknown',
          href: '//example.org',
          onNavigate: navigate,
        ),
      ]) {
        expect(item.enabled, isFalse);
        expect(item.destination, isNull);
        item.activate();
      }
      expect(visits, ['/guide?topic=menu', 'saved']);
      final trigger = Button.link(
        label: 'Project',
        href: '/project',
        onNavigate: navigate,
      );
      final context = ArcaneContextMenu(trigger: trigger, items: [route]);
      expect(context.triggerButton(() {}), same(trigger));
    },
  );

  test('context menus keep primary callbacks and can be opened from a passive button', () {
    final events = <String>[];
    final source = Button(
      label: 'Review',
      onPressed: () => events.add('primary'),
    );
    final menu = ArcaneContextMenu(
      trigger: source,
      items: [
        MenuItemAction(label: 'Inspect', onSelect: () => events.add('inspect')),
      ],
    );
    final button = menu.triggerButton(() => events.add('open'));
    expect(button, same(source));
    button.onPressed!();
    menu.items.single.activate();
    final passive = ArcaneContextMenu(
      trigger: const Button(label: 'Options'),
      items: menu.items,
    );
    passive.triggerButton(() => events.add('open')).onPressed!();
    expect(events, ['primary', 'inspect', 'open']);
    expect(
      ArcaneContextMenu(trigger: source, items: const []).enabled,
      isFalse,
    );
  });

  test('actions dispatch once and choices return the proposed value', () {
    final log = <Object>[];
    final items = <ArcaneMenuItem>[
      MenuItemAction(label: 'Edit', onSelect: () => log.add('edit')),
      MenuItemCheckbox(label: 'Pin', checked: true, onChanged: log.add),
      for (final value in ['a', 'b', 'c'])
        MenuItemRadio(
          label: value,
          group: 'View',
          value: value,
          selected: value == 'a',
          disabled: value == 'c',
          onChanged: log.add,
        ),
      MenuItemCheckbox(
        label: 'Lock',
        checked: false,
        disabled: true,
        onChanged: log.add,
      ),
      MenuItemAction(
        label: 'Remove',
        disabled: true,
        onSelect: () => log.add('remove'),
      ),
    ];
    for (final item in items) {
      item.activate();
    }
    expect(log, ['edit', false, 'b']);
  });

  test('presentation items and empty branches cannot enable a menu', () {
    const menu = ArcaneDropdownMenu(
      trigger: Text('Actions'),
      items: [
        MenuItemLabel(label: 'Options'),
        MenuItemSeparator(),
        MenuItemSubmenu(label: 'Empty', children: []),
        MenuItemSubmenu(
          label: 'Unavailable',
          children: [
            MenuItemAction(label: 'Save'),
            MenuItemCheckbox(label: 'Pin', checked: false),
            MenuItemRadio(
              label: 'List',
              group: 'View',
              value: 'list',
              selected: true,
            ),
          ],
        ),
      ],
    );
    for (final item in menu.items) {
      expect(item.enabled, isFalse);
      item.activate();
    }
    expect(menu.triggerButton(() {}).disabled, isTrue);
  });

  test(
    'the trigger keeps its appearance and delegates selection to the menu',
    () {
      final icon = ArcaneIcon.layers();
      var opened = false;
      final menu = ArcaneDropdownMenu(
        trigger: Button.outline(
          label: 'Options',
          icon: icon,
          semanticLabel: 'Project options',
          onPressed: () => fail('unexpected trigger action'),
        ),
        items: [MenuItemAction(label: 'Go', onSelect: () {})],
        fullWidth: true,
      );
      final trigger = menu.triggerButton(() => opened = true);
      expect(trigger.icon, same(icon));
      expect(trigger.accessibleName, 'Project options');
      expect(trigger.variant, ButtonVariant.outline);
      expect(trigger.fullWidth, isTrue);
      trigger.onPressed!();
      expect(opened, isTrue);
      expect(
        ArcaneDropdownMenu(
          trigger: const Button(label: 'Locked', disabled: true),
          items: menu.items,
        ).enabled,
        isFalse,
      );
    },
  );
}
