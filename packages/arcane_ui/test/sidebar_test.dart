import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('sidebar state survives parent builds and follows a changed collapse property', () {
    final changes = <bool>[];
    ArcaneSidebar sidebar(bool collapsed) => ArcaneSidebar(
      collapsed: collapsed,
      children: const [],
      onCollapseChanged: changes.add,
    );
    final context = BuildContext(
      (_) => null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    final binding = StateBinding(sidebar(false), context, (change) => change());
    addTearDown(binding.dispose);
    NavigationRegion region() => binding.build() as NavigationRegion;
    final group = (region().child as InheritedWidget).child as Collection;
    (group.children.first as NavigationAction).button.onPressed!();
    binding.update(sidebar(false));
    expect(region().width, 64);
    expect(changes, [true]);
    binding.update(sidebar(true));
    binding.update(sidebar(false));
    expect(region().width, 280);
    expect(changes, [true]);
  });
  test(
    'controlled sidebar waits for the parent and ignores obsolete requests',
    () {
      final events = <Object>[];
      ArcaneSidebar controlled(bool collapsed, {bool toggle = false}) =>
          ArcaneSidebar.controlled(
            children: const [],
            isCollapsed: collapsed,
            onToggleCollapse: toggle ? () => events.add('toggle') : null,
            onCollapseChanged: events.add,
          );
      final context = BuildContext(
        (_) => null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      );
      final binding = StateBinding(
        controlled(false, toggle: true),
        context,
        (f) => f(),
      );
      NavigationRegion region() => binding.build() as NavigationRegion;
      NavigationAction action() =>
          ((region().child as InheritedWidget).child as Collection)
                  .children
                  .first
              as NavigationAction;
      final stale = action().button.onPressed!;
      stale();
      expect(events, ['toggle']);
      expect(region().width, 280);
      binding.update(controlled(true));
      stale();
      expect(region().width, 64);
      expect(action().expanded, isFalse);
      final request = action().button.onPressed!;
      request();
      expect(region().width, 64);
      binding.update(const ArcaneSidebar.controlled(children: []));
      expect(action().button.onPressed, isNull);
      binding.update(const ArcaneSidebar(children: []));
      action().button.onPressed!();
      expect(region().width, 64);
      binding.update(controlled(false));
      expect(region().width, 280);
      final disposed = action().button.onPressed!;
      binding.dispose();
      disposed();
      expect(events, ['toggle', false]);
    },
  );
  test('sidebar links honor explicit actions, disabled state and supported locations', () {
    Uri? destination(String target) =>
        ArcaneSidebarItem(label: 'Link', href: target).destination;
    expect(destination('/inbox?unread=true'), Uri.parse('/inbox?unread=true'));
    expect(
      destination('https://example.com'),
      Uri.parse('https://example.com'),
    );
    expect(destination('custom:settings'), isNull);
    expect(destination('//other.example'), isNull);
    expect(
      const ArcaneSidebarItem(
        label: 'Link',
        href: '/inbox',
        disabled: true,
      ).destination,
      isNull,
    );
    expect(
      ArcaneSidebarItem(
        label: 'Link',
        href: '/inbox',
        onTap: () {},
      ).destination,
      isNull,
    );
  });
  test(
    'nested table of contents keeps depth, labels and fragment encoding',
    () {
      final data = <String, dynamic>{
        'id': 'start',
        'text': 'Start',
        'depth': 1,
        'children': [
          <String, dynamic>{'id': 'two words', 'text': 'Detail'},
        ],
      };
      final root = TocEntry.fromJson(data);
      final clone = TocEntry.fromJson(root.toJson());
      expect(clone.children.single.depth, 2);
      final links = ArcaneToc(entries: [clone]).links([clone], 0);
      final item = (links.last as Padding).child as ArcaneSidebarItem;
      expect(item.destination.toString(), '#two%20words');
      expect(item.label, 'Detail');
    },
  );
}
