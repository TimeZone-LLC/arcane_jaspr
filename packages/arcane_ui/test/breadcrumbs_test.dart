import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('the current page is inert and item callbacks override navigation', () {
    final events = <String>[];
    final icon = ArcaneIcon.layers();
    final items = [
      BreadcrumbItem(label: 'Home', href: '/home', icon: icon),
      const BreadcrumbItem(label: 'Folder'),
      const BreadcrumbItem(label: 'Project', href: '/project'),
    ];
    final trail = BreadcrumbTrail(
      ArcaneBreadcrumbs(
        items: items,
        showHomeIcon: true,
        onItemClick: (item, i) {
          expect(item, same(items[i]));
          events.add('$i ${item.label}');
        },
        onNavigate: (uri) => events.add('$uri'),
      ),
    );
    expect(trail.entry(0).icon, same(icon));
    expect(trail.entry(0).destination, Uri.parse('/home'));
    trail.entry(0).activate!();
    trail.entry(1).activate!();
    expect(trail.entry(2).current, isTrue);
    expect(trail.entry(2).destination, isNull);
    expect(trail.entry(2).activate, isNull);
    expect(events, ['0 Home', '1 Folder']);
  });

  test('only local destinations go to the application router', () {
    final visits = <Uri>[];
    final trail = BreadcrumbTrail(
      ArcaneBreadcrumbs(
        items: const [
          BreadcrumbItem(label: 'Home', href: '/work?team=a#open'),
          BreadcrumbItem(label: 'Guide', href: 'https://example.org'),
          BreadcrumbItem(label: 'Invalid', href: '//example.org'),
          BreadcrumbItem(label: 'Here'),
        ],
        showHomeIcon: true,
        onNavigate: visits.add,
      ),
    );
    expect(trail.entry(0).icon?.name, 'house');
    trail.entry(0).activate!();
    expect(visits.single, Uri.parse('/work?team=a#open'));
    expect(trail.entry(1).activate, isNull);
    expect(trail.entry(1).destination?.host, 'example.org');
    expect(trail.entry(2).destination, isNull);
    expect(trail.entry(2).activate, isNull);
  });
}
