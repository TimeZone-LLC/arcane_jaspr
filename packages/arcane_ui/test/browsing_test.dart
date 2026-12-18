import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/tab_face.dart';
import 'package:test/test.dart';

void main() {
  test('tab faces preserve selection ink, paper and dark outlines', () {
    TabFace face(ButtonStyleId style, ThemeSeed seed) => TabFace.resolve(
      ArcaneTheme(
        style.name,
        columns: ArcaneTheme.grid,
        controls: ControlConfig(buttonStyle: style),
        colors: Palette.fromSeed(seed),
      ),
    )!;
    final neon = face(ButtonStyleId.neon, NeonTheme.green.lightSeed);
    expect(neon.frameFill, neon.palette.secondary);
    expect(neon.fill(true), neon.palette.card);
    expect(neon.ink(true), 0xff065f46);
    final comic = face(
      ButtonStyleId.neucomic,
      NeubrutalismTheme.red.lightSeed(NeubrutalismVariant.neuComic),
    );
    expect(comic.fill(true), 0xffe5dfd2);
    expect(comic.border(true), 0xff171717);
    expect(comic.border(false), 0);
    final brutal = face(
      ButtonStyleId.neubrutalism,
      NeubrutalismTheme.yellow.darkSeed(NeubrutalismVariant.classic),
    );
    expect(brutal.border(true), 0xff080808);
    expect(brutal.border(false), brutal.palette.border);
    expect(brutal.shadowOffset, 1);
  });

  test(
    'virtual lists forward offsets and clamp invalid or stale positions',
    () {
      final events = <double>[];
      final context = BuildContext(
        (_) => null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      );
      final viewport = ArcaneVirtualScroll<int>(
        items: List.generate(10000, (i) => i),
        height: 100,
        itemHeight: 25,
        scrollTop: 2500.5,
        overscan: 2,
        onScroll: events.add,
        itemBuilder: (_, item, _) => Text('Record $item'),
      ).build(context) as ListView;
      expect(viewport.scrollTop, 2500.5);
      expect(viewport.visibleRange(viewport.scrollTop), (98, 107));
      expect(viewport.clampOffset(-30), 0);
      expect(viewport.clampOffset(double.nan), 0);
      expect(viewport.clampOffset(double.infinity), 249900);
      expect(viewport.clampOffset(500000), 249900);
      expect(viewport.clampOffset(25.5), 25.5);
      expect(events, isEmpty);
      viewport.onScroll!(25.5);
      expect(events, [25.5]);
    },
  );

  test('virtual windows clamp after filtering and include partial rows', () {
    ListView list(int count, int overscan) => ListView.builder(
      height: 100,
      itemCount: count,
      itemExtent: 25,
      overscan: overscan,
      itemBuilder: (_, i) => Text('$i'),
    );
    expect(list(100, 0).visibleRange(0), (0, 4));
    expect(list(100, 0).visibleRange(1), (0, 5));
    expect(list(100, 2).visibleRange(75), (1, 9));
    expect(list(100, 2).visibleRange(-40), (0, 6));
    expect(list(100, 3).visibleRange(8000), (93, 100));
    expect(list(1, 3).visibleRange(8000), (0, 1));
    expect(list(0, 0).visibleRange(8000), (0, 0));
  });
  test(
    'tab navigation wraps in reading order and skips unavailable choices',
    () {
      final log = <int>[];
      final bar = ArcaneTabBar(
        selectedIndex: 1,
        onChanged: log.add,
        tabs: const [
          ArcaneTabBarItem(label: 'A', disabled: true),
          ArcaneTabBarItem(label: 'B'),
          ArcaneTabBarItem(label: 'C'),
          ArcaneTabBarItem(label: 'D'),
        ],
      );
      expect(bar.destination(1, 'ArrowLeft'), 3);
      expect(bar.destination(1, 'ArrowRight', rtl: true), 3);
      expect(bar.destination(2, 'Home'), 1);
      expect(bar.destination(2, 'End'), 3);
      expect(bar.destination(2, 'Tab'), isNull);
      for (final i in [-1, 0, 1, 2, 4]) {
        bar.select(i);
      }
      expect(log, [2]);
      expect(ArcaneTabBar.resolveIndex([], 0), -1);
      expect(ArcaneTabBar.resolveIndex([bar.tabs.first], 0), -1);
      expect(ArcaneTabBar.resolveIndex(bar.tabs, 99), 3);
    },
  );
  test(
    'controlled tabs keep selection across changing content and ownership',
    () {
      const items = [
        ArcaneTabItem(label: 'First', content: Text('A')),
        ArcaneTabItem(label: 'Second', content: Text('B')),
      ];
      final context = BuildContext(
        (_) => null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      );
      final binding = StateBinding(
        const ArcaneTabs.controlled(tabs: items, selectedIndex: 1, panelGap: 0),
        context,
        (change) => change(),
      );
      addTearDown(binding.dispose);
      ArcaneTabBar bar() => binding.build() as ArcaneTabBar;
      expect(bar().panelGap, 0);
      bar().select(0);
      expect(bar().panel, same(items.last.content));
      binding.update(
        ArcaneTabs.controlled(tabs: [items.first], selectedIndex: 1),
      );
      expect(bar().panel, isNull);
      expect(bar().active, -1);
      expect(bar().tabStop, 0);
      binding.update(const ArcaneTabs.controlled(tabs: [], selectedIndex: 1));
      expect(bar().tabStop, -1);
      binding.update(
        const ArcaneTabs.controlled(tabs: items, selectedIndex: 1),
      );
      expect(bar().panel, same(items.last.content));
      binding.update(const ArcaneTabs(tabs: items, panelGap: 21));
      expect(bar().panelGap, 21);
      expect(bar().active, 1);
      bar().select(0);
      expect(bar().active, 0);
      binding.update(
        const ArcaneTabs.controlled(tabs: items, selectedIndex: 1),
      );
      expect(bar().active, 1);
    },
  );

  test(
    'search actions separate route callbacks from external services',
    () async {
      final log = <String>[];
      final context = BuildContext(
        (_) => null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: log.add,
      );
      void navigate(Uri route) => log.add(route.toString());
      const external = SearchResult(
        title: 'Docs',
        href: 'https://example.com/help',
      );
      expect(external.action(context, navigate), isNull);
      context.services.register(Operation.open, (uri) {
        log.add(uri.toString());
        return const Result<void>.success(null);
      });
      for (final href in [
        '//other.invalid',
        'file:///tmp',
        'https:missing-host',
        '   ',
        '',
      ]) {
        expect(
          SearchResult(
            title: 'Unsupported',
            href: href,
          ).action(context, navigate),
          isNull,
        );
      }
      const SearchResult(
        title: 'Home',
        href: '/home',
      ).action(context, navigate)!();
      external.action(context, navigate)!();
      SearchResult(
        title: 'Local',
        href: '/home',
        onTap: () => log.add('override'),
      ).action(context, navigate)!();
      expect(log, ['/home', 'https://example.com/help', 'override']);
    },
  );
}
