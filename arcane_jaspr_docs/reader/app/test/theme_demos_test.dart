import 'package:arcane_docs/theme_demos.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

StateBinding _mount(StatefulWidget widget) {
  final context = BuildContext(
    (type) => type == Theme
        ? const Theme(data: ArcaneTheme.minimalism, child: SizedBox())
        : null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );
  final binding = StateBinding(widget, context, (apply) => apply());
  addTearDown(binding.dispose);
  binding.state.didChangeDependencies();
  return binding;
}

Iterable<Widget> _items(Widget widget) sync* {
  yield widget;
  switch (widget) {
    case Wrap(:final children) || Collection(:final children):
      for (final child in children) {
        yield* _items(child);
      }
    case SizedBox(child: final child?):
      yield* _items(child);
    case Card(child: final child?) || Container(child: final child?):
      yield* _items(child);
    case Center(:final child):
      yield* _items(child);
  }
}

Iterable<Widget> _preview(StateBinding binding) {
  final provider = binding.build() as ArcaneThemeProvider;
  final content = provider.child as Builder;
  return _items(content.build(binding.context));
}

void main() {
  test('other pages omit the theme preview', () {
    expect(themeDemo('jaspr/docs'), isNull);
  });

  test('scene controls select a live effect and pause motion', () {
    final binding = _mount(themeDemo('jaspr/ascii') as StatefulWidget);
    final items = _preview(binding);
    final select = items.whereType<ArcaneSelect>().firstWhere(
      (w) => w.label == 'Scene',
    );
    expect(select.options.length, AsciiEffect.values.length);
    select.onChanged!('cybercity');
    items
        .whereType<ArcaneToggleSwitch>()
        .firstWhere((w) => w.label == 'Motion')
        .onChanged!(false);
    final scene = _preview(binding).whereType<AsciiMotionScope>().single;
    expect(scene.enabled, isFalse);
    expect((scene.child as AsciiField).effect, AsciiEffect.cybercity);
    final plot = items.whereType<AsciiArt>().last;
    expect(plot.text.split('\n'), everyElement(hasLength(30)));
    expect(plot.label, isNull);
    final data = items.whereType<Text>().last.data;
    items.whereType<ArcaneSelect>().last.onChanged!('Latency (ms)');
    expect(_preview(binding).whereType<Text>().last.data, isNot(data));
  });

  test('minimalism replays text, switches paper to ink and pauses orbit', () {
    final binding = _mount(themeDemo('jaspr/minimalism') as StatefulWidget);
    final items = _preview(binding);
    final first = items.whereType<MinimalismReveal>().single;
    void tap(String label) => items
        .whereType<Button>()
        .firstWhere((w) => w.label == label)
        .onPressed!();
    tap('Replay text');
    expect(
      _preview(binding).whereType<MinimalismReveal>().single.key,
      isNot(first.key),
    );
    tap('Use ink');
    expect(
      (binding.build() as ArcaneThemeProvider).brightness,
      Brightness.dark,
    );
    expect(items.whereType<MinimalismOrbit>().single.animated, isTrue);
    tap('Pause motion');
    expect(
      _preview(binding).whereType<MinimalismWidget>().every((w) => !w.animated),
      isTrue,
    );
  });
}
