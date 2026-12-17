import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  final context = BuildContext(
    (_) => null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );

  test('an explicit header wins over the generated bar', () {
    const header = Text('Custom');
    final frame = const Screen(
      header: header,
      title: 'Auto',
    ).build(context) as FillScreen;
    expect(frame.header, same(header));
    final auto = const Screen(
      title: 'Desk',
      subtitle: 'Tasks',
      actions: [Text('Add')],
    ).build(context) as FillScreen;
    final bar = auto.header! as Bar;
    expect(bar.titleText, 'Desk');
    expect(bar.subtitleText, 'Tasks');
    expect(bar.trailing, hasLength(1));
    expect((const Screen().build(context) as FillScreen).header, isNull);
  });

  test(
    'recovery and icon links respect callbacks, semantics and disabled states',
    () {
      final visited = <Uri>[];
      final page = ArcaneNotFoundPage(onNavigate: visited.add);
      final action = page.recovery(
        context,
        const ArcaneNotFoundAction(
          label: 'Go',
          href: '/notes',
          ariaLabel: 'My notes',
        ),
      ) as NavigationAction;
      expect(action.location, Uri.parse('/notes'));
      expect(action.button.semanticLabel, 'My notes');
      action.button.onPressed!();
      expect(visited.single, Uri.parse('/notes'));
      final icon = ArcaneIcon.plus();
      for (final button in [
        IconButton(icon: icon, disabled: true, href: '/add'),
        IconButton.primary(icon: icon, loading: true, href: '/add'),
        IconButton.outline(icon: icon, href: '//invalid.example'),
      ]) {
        expect((button.build(context) as Button).onPressed, isNull);
      }
      final link = IconButton.secondary(
        icon: icon,
        href: '/add',
        tooltip: 'Add record',
      ).build(context) as NavigationAction;
      expect(link.location, Uri.parse('/add'));
      expect(link.button.semanticLabel, 'Add record');
      expect(link.button.variant, ButtonVariant.secondary);
    },
  );
}
