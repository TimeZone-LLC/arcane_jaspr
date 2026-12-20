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

Iterable<Widget> _preview(
  StateBinding binding, {
  double width = 800,
  Widget? subtree,
}) {
  Iterable<Widget> items(Widget widget) sync* {
    yield widget;
    switch (widget) {
      case ResponsiveGrid(:final children) ||
          Wrap(:final children) ||
          Collection(:final children) ||
          Flex(:final children):
        for (final child in children) {
          yield* items(child);
        }
      case SizedBox(child: final child?) ||
          Card(child: final child?) ||
          Container(child: final child?) ||
          Align(:final child) ||
          Center(:final child) ||
          Flexible(:final child) ||
          AsciiFrame(:final child) ||
          AsciiMotionScope(:final child) ||
          AsciiField(child: final child?):
        yield* items(child);
      case LayoutBuilder(:final builder):
        yield* items(builder(binding.context, BoxConstraints(maxWidth: width)));
    }
  }

  if (subtree != null) return items(subtree);
  final root = binding.build();
  final provider =
      (root is AsciiMotionScope ? root.child : root) as ArcaneThemeProvider;
  final content = provider.child as Builder;
  return [
    if (root is AsciiMotionScope) root,
    ...items(content.build(binding.context)),
  ];
}

void _tap(StateBinding binding, String label) {
  final button = _preview(binding)
      .whereType<Button>()
      .singleWhere((b) => b.label == label);
  expect(button.disabled, isFalse, reason: label);
  button.onPressed!();
}

void main() {
  test('other pages omit the theme preview', () {
    expect(themeDemo('jaspr/docs'), isNull);
  });

  test('ASCII background, illustration and relay share motion settings', () {
    final binding = _mount(themeDemo('jaspr/ascii') as StatefulWidget);
    AsciiField hero() => _preview(binding).whereType<AsciiField>().first;
    ArcaneSelect select(String label) => _preview(binding, width: 320)
        .whereType<ArcaneSelect>()
        .singleWhere((w) => (w.label ?? w.ariaLabel) == label);

    expect(hero().effect, AsciiEffect.nebula);
    expect(select('Background').options, hasLength(15));
    _tap(binding, '←');
    expect(hero().effect, AsciiEffect.vortex);
    _tap(binding, '→');
    expect(hero().effect, AsciiEffect.nebula);
    expect(
      select('Illustration').options,
      hasLength(AsciiEffect.values.length),
    );
    select('Illustration').onChanged!('cybercity');
    expect(
      _preview(binding).whereType<AsciiField>().last.effect,
      AsciiEffect.cybercity,
    );
    _tap(binding, 'Set as background');
    expect(hero().effect, AsciiEffect.cybercity);
    select('Pointer').onChanged!('ripple');
    expect(
      _preview(binding).whereType<AsciiField>().map((w) => w.interaction),
      [AsciiInteraction.ripple, AsciiInteraction.ripple],
    );
    _preview(binding)
        .whereType<ArcaneSlider>()
        .singleWhere((w) => w.label == 'Motion intensity')
        .onChanged!(65);
    _preview(binding)
        .whereType<ArcaneToggleSwitch>()
        .singleWhere((w) => w.label == 'Motion')
        .onChanged!(false);
    final scopes = _preview(binding).whereType<AsciiMotionScope>();
    expect(scopes, hasLength(4));
    expect(scopes.every((s) => !s.enabled && s.intensity == .65), isTrue);
    _tap(binding, 'Play');
    expect(
      _preview(binding).whereType<AsciiMotionScope>().every((s) => s.enabled),
      isTrue,
    );
    _tap(binding, 'Pause');
    expect(
      _preview(binding).whereType<AsciiMotionScope>().every((s) => !s.enabled),
      isTrue,
    );
  });

  test(
    'relay keeps the plot and meter in sync across narrow and wide layouts',
    () {
      final binding = _mount(themeDemo('jaspr/ascii') as StatefulWidget);
      final signal = _preview(binding).whereType<AsciiSignal>().single;
      final series = SignalSeries(signal);
      for (final (width, size) in [(335.0, 16.75), (960.0, 20.48)]) {
        final frame = _preview(
          binding,
          width: width,
          subtree: series.plot(signal),
        );
        final artText = frame.whereType<Text>().where(
          (t) => t.excludeSemantics,
        );
        expect(artText.map((t) => t.data), [
          asciiWaveform(series.values, columns: 32, rows: 5),
          asciiSparkline(series.values),
        ]);
        expect(artText.map((t) => t.style?.fontSize), everyElement(size));
        final dial = frame.whereType<AsciiRadialMeter>().single;
        expect(dial.value, series.values.last);
        final art = dial.build(binding.context) as AsciiArt;
        expect(art.showcase, isTrue);
        expect(art.percent, (series.values.last * 100).round());
        series.advance(signal, .2);
      }
    },
  );

  test('relay changes metric, then confirms a station rename', () {
    final binding = _mount(themeDemo('jaspr/ascii') as StatefulWidget);
    final items = _preview(binding);
    final traffic = items.whereType<ArcaneChart>().single;
    expect(traffic.title, 'Requests / min');
    expect(traffic.points.map((p) => p.label), [
      'East',
      'West',
      'North',
      'South',
    ]);
    expect(traffic.points.map((p) => p.value), [618, 825, 410, 994]);
    expect(items.whereType<AsciiArt>(), isEmpty);
    final signal = items.whereType<AsciiSignal>().single;
    expect(signal.label, 'Traffic · live sample');
    final trafficValue = signal.sample(1);
    _tap(binding, 'Latency');
    final updated = _preview(binding);
    final sample = updated.whereType<AsciiSignal>().single;
    expect(sample.label, 'Latency · live sample');
    expect(sample.history, hasLength(32));
    expect(sample.history, isNot(signal.history));
    expect(sample.sample(1), isNot(trafficValue));
    final latency = updated.whereType<ArcaneChart>().single;
    expect(latency.title, 'Latency · ms');
    expect(latency.points.map((p) => p.value), [41, 43, 38, 62]);
    updated
        .whereType<TextInput>()
        .singleWhere((w) => w.label == 'Station name')
        .onChanged!('Vega');
    _tap(binding, 'Rename');
    final dialog = _preview(binding).whereType<ArcaneDialog>().single;
    expect((dialog.child as Text).data, 'Rename Orion to Vega?');
    dialog.actions!
        .whereType<Button>()
        .singleWhere((b) => b.label == 'Confirm')
        .onPressed!();
    expect(
      _preview(binding).whereType<Text>().map((w) => w.data),
      contains('●  Vega online'),
    );
    expect(_preview(binding).whereType<ArcaneDialog>(), isEmpty);
  });

  test('minimalism edits and replays specimens independently of its orbit', () {
    final binding = _mount(themeDemo('jaspr/minimalism') as StatefulWidget);
    final items = _preview(binding);
    final first = items.whereType<MinimalismReveal>().first;
    final orbit = items.whereType<MinimalismOrbit>().single;
    expect(orbit.animated, isTrue);
    _tap(binding, 'Replay text');
    expect(
      _preview(binding).whereType<MinimalismReveal>().first.key,
      isNot(first.key),
    );
    expect(
      _preview(binding).whereType<MinimalismOrbit>().single.key,
      orbit.key,
    );
    final specimen = _preview(binding).whereType<MinimalismReveal>().first;
    _tap(binding, 'Replay motion');
    expect(
      _preview(binding).whereType<MinimalismReveal>().first.key,
      isNot(specimen.key),
    );
    expect(
      _preview(binding).whereType<MinimalismOrbit>().single.key,
      orbit.key,
    );
    items
        .whereType<TextInput>()
        .singleWhere((w) => w.label == 'Specimen text')
        .onChanged!('Changed');
    items
        .whereType<ArcaneSelect>()
        .singleWhere((w) => w.label == 'Duration')
        .onChanged!('700');
    final samples = _preview(binding, width: 320).whereType<MinimalismText>();
    expect(samples.map((w) => w.motion), [
      MinimalismTextMotion.decode,
      MinimalismTextMotion.typewriter,
    ]);
    expect(
      samples.every(
        (w) => w.text == 'Changed' && w.duration.inMilliseconds == 700,
      ),
      isTrue,
    );
    _tap(binding, 'Use ink');
    expect(
      (binding.build() as ArcaneThemeProvider).brightness,
      Brightness.dark,
    );
    _tap(binding, 'Pause motion');
    expect(
      _preview(binding).whereType<MinimalismWidget>().every((w) => !w.animated),
      isTrue,
    );
    _tap(binding, 'Enable motion');
    expect(
      _preview(binding).whereType<MinimalismOrbit>().single.animated,
      isTrue,
    );
  });
}
