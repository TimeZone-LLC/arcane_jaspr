import 'dart:math' as math;
import 'package:arcane_neon_web/components/ascii_image_study.dart';
import 'package:arcane_jaspr/arcane_jaspr.dart';
import 'package:arcane_jaspr/component/input/native_select.dart';
import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart';
import 'package:arcane_neon_web/components/demo_registry.dart';
import 'package:arcane_neon_web/components/interactive_demo.dart';
import 'package:arcane_neon_web/components/interactive_demo_events_stub.dart'
    if (dart.library.js_interop) 'package:arcane_neon_web/components/interactive_demo_events_web.dart';
import 'package:arcane_neon_web/components/interactive_demo_stylesheet_stub.dart'
    if (dart.library.js_interop) 'package:arcane_neon_web/components/interactive_demo_stylesheet_web.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' show client;

@client
class AsciiShowcase extends StatefulWidget {
  const AsciiShowcase({super.key});
  @override
  State<AsciiShowcase> createState() => _ShowcaseState();
}

class _ShowcaseState extends State<AsciiShowcase> {
  late final DemoStyleListenerDisposer _disposeListener;
  late final void Function() _stopWatchingMotion;
  String _family = 'Blocks',
      _lettering = 'Arcane',
      _ink = 'cyan',
      _demo = 'button',
      _station = 'Orion',
      _draft = 'Lyra';
  static const _scenes = {
    AsciiEffect.nebula: 'Nebula',
    AsciiEffect.aurora: 'Aurora',
    AsciiEffect.tide: 'Tide',
    AsciiEffect.rain: 'Rain',
    AsciiEffect.terrain: 'Terrain',
    AsciiEffect.bloom: 'Bloom',
    AsciiEffect.meteors: 'Meteors',
    AsciiEffect.blackHole: 'Black hole',
    AsciiEffect.ocean: 'Ocean',
    AsciiEffect.cybercity: 'Cybercity',
    AsciiEffect.dna: 'DNA',
    AsciiEffect.topography: 'Topography',
    AsciiEffect.fireflies: 'Fireflies',
    AsciiEffect.constellations: 'Constellations',
    AsciiEffect.vortex: 'Vortex',
  };
  AsciiEffect _scene = AsciiEffect.nebula;
  AsciiEffect _effect = AsciiEffect.wave;

  AsciiGlyphs _glyphs = AsciiGlyphs.original;
  AsciiInteraction _brush = AsciiInteraction.scene;
  final _controller = AsciiFieldController();
  double _strength = 100;
  String? _manualCopy;
  bool _showFrame = false, _showCode = false;
  String _capture() {
    _manualCopy = _controller.capture();
    return _manualCopy!;
  }

  String get _sceneHint {
    if (_strength == 0) return 'Pointer off';
    if (_brush != AsciiInteraction.scene) {
      return switch (_brush) {
        AsciiInteraction.disperse => 'Move to scatter characters',
        AsciiInteraction.ripple => 'Move to make ripples',
        _ => 'Move to pull characters closer',
      };
    }
    return switch (_scene) {
      AsciiEffect.blackHole => 'Move the event horizon',
      AsciiEffect.ocean => 'Move to lift the waves',
      AsciiEffect.cybercity => 'Move along the skyline',
      AsciiEffect.dna => 'Move to turn the helix',
      AsciiEffect.topography => 'Move to explore the contours',
      AsciiEffect.fireflies => 'Move to guide the swarm',
      AsciiEffect.constellations => 'Move to connect the stars',
      AsciiEffect.vortex => 'Move to steer the vortex',
      AsciiEffect.aurora => 'Move to shift the curtains',
      AsciiEffect.tide => 'Move to guide the sun',
      AsciiEffect.rain => 'Move to part the columns',
      AsciiEffect.terrain => 'Move to tilt the ridges',
      AsciiEffect.bloom => 'Move to spin the petals',
      AsciiEffect.meteors => 'Move to steer the trails',
      _ => 'Move to draw the stars closer',
    };
  }

  int _pickerRevision = 0, _illustrationRevision = 0;

  void _stepScene(int delta) {
    final index = _scenes.keys.toList().indexOf(_scene);
    setState(() {
      _scene = _scenes.keys.elementAt((index + delta) % _scenes.length);
      // A native option changed by the user can ignore later selected
      // attributes. Recreate the select only when an arrow changes it.
      _pickerRevision++;
    });
  }

  Widget _scenePicker() => dom.div(classes: 'ascii-scenes', [
    Button.secondary(
      label: '←',
      attributes: const {'aria-label': 'Previous background'},
      onPressed: () => _stepScene(-1),
    ),
    ArcaneNativeSelect(
      key: ValueKey(_pickerRevision),
      label: 'Background',
      fullWidth: true,
      value: _scene.name,
      options: [
        for (final (i, scene) in _scenes.entries.indexed)
          ArcaneSelectOption(
            value: scene.key.name,
            label: '${(i + 1).toString().padLeft(2, '0')}  ${scene.value}',
          ),
      ],
      onChanged: (value) =>
          setState(() => _scene = AsciiEffect.values.byName(value)),
    ),
    Button.secondary(
      label: '→',
      attributes: const {'aria-label': 'Next background'},
      onPressed: () => _stepScene(1),
    ),
  ]);

  String _effectLabel(String name) => switch (name) {
    'blackHole' => 'black hole',
    'dna' => 'DNA',
    'constellation' => 'star chain',
    _ => name,
  };

  Widget _effects(String label, Iterable<AsciiEffect> effects) => dom.div(
    classes: 'ascii-effects',
    attributes: {'role': 'group', 'aria-label': label},
    [
      dom.span([Text(label)]),
      for (final effect in effects)
        Button.ghost(
          label: _effectLabel(effect.name),
          attributes: {'aria-pressed': '${effect == _effect}'},
          onPressed: () => setState(() {
            _effect = effect;
            _illustrationRevision++;
          }),
        ),
    ],
  );
  bool _open = false, _traffic = true;
  double _speed = 100, _density = 100;
  int _revision = 0;
  @override
  void initState() {
    super.initState();
    _stopWatchingMotion = AsciiMotion.listen(() {
      if (mounted) setState(() {});
    });
    _disposeListener = registerDemoStyleListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _stopWatchingMotion();
    _disposeListener();
    super.dispose();
  }

  Widget _alphabetStudy(AsciiScheme scheme) {
    const inks = {
      'cyan': 'Primary',
      'violet': 'Accent',
      'amber': 'Warning',
      'green': 'Success',
      'coral': 'Error',
    };
    final valid = RegExp(r'^[a-zA-Z0-9 ]{0,10}$').hasMatch(_lettering);
    final sample = asciiFamilies[_family]!;
    final text = valid ? _lettering.trim() : '';
    final banner = asciiBanner(
      text,
      ink: switch (_family) {
        'Alphanumeric' => '01',
        'Blocks' => '█▓█',
        'Density' => '#@%*',
        _ => sample,
      },
    );
    return _section('01', 'The alphabet', [
      dom.div(classes: 'ascii-pair', [
        TextInput(
          label: 'Banner text',
          value: _lettering,
          attributes: const {'maxlength': '10', 'autocomplete': 'off'},
          placeholder: 'Up to 10 letters or digits',
          error: valid ? null : 'Use A–Z, numbers or spaces.',
          onChanged: (v) => setState(() => _lettering = v),
        ),
        _select(
          'Character family',
          _family,
          asciiFamilies.keys,
          (v) => setState(() => _family = v),
        ),
      ]),
      dom.div(
        classes: 'ascii-letter-proof',
        styles: dom.Styles(
          raw: {
            '--ink': 'var(--$_ink)',
            '--advance': '${text.isEmpty ? 1 : text.length * 6 - 1}',
          },
        ),
        [
          if (banner.isNotEmpty)
            AsciiArt(banner, label: '${text.toUpperCase()} in $_family')
          else
            const Text('Enter a word to draw a banner.'),
        ],
      ),
      dom.div(classes: 'ascii-proof-tools', [
        dom.span(
          classes: 'ascii-sample',
          attributes: const {'aria-hidden': 'true'},
          [Text(sample)],
        ),
        DemoCopyButton(banner, label: 'Copy art', key: ValueKey(banner)),
      ]),
      dom.div(
        classes: 'ascii-swatches',
        attributes: const {'role': 'group', 'aria-label': 'Ink color'},
        [
          for (final color in inks.keys)
            dom.button(
              styles: dom.Styles(raw: {'color': 'var(--$color)'}),
              attributes: {
                'type': 'button',
                'aria-pressed': '${_ink == color}',
              },
              events: {'click': (_) => setState(() => _ink = color)},
              [Text(scheme == AsciiScheme.original ? color : inks[color]!)],
            ),
        ],
      ),
    ], id: 'alphabet');
  }

  double _sample(double t) => _traffic
      ? .58 + .24 * math.sin(t * 2) + .15 * math.sin(t * 6)
      : .34 + .17 * math.cos(t * 3) + .38 * math.pow(math.sin(t * 2), 12);

  Widget _row(List<Widget> children) =>
      dom.div(classes: 'ascii-actions', children);
  Widget _section(
    String index,
    String title,
    List<Widget> children, {
    String? id,
  }) => dom.section(id: id, classes: 'ascii-study', [
    dom.h2([
      dom.span([Text(index)]),
      Text(title),
    ]),
    ...children,
  ]);
  Widget _select(
    String label,
    String value,
    Iterable<String> options,
    void Function(String) onChanged, {
    Key? key,
  }) => ArcaneNativeSelect(
    key: key,
    label: label,
    fullWidth: true,
    value: value,
    options: [
      for (final name in options)
        ArcaneSelectOption(
          value: name,
          label: label == 'Illustration' ? _effectLabel(name) : name,
        ),
    ],
    onChanged: onChanged,
  );

  @override
  Widget build(BuildContext context) {
    final brightness = resolveDemoBrightness(
      ArcaneThemeProvider.of(context)?.brightness ?? Brightness.light,
    );
    final enabled = AsciiMotion.enabled;
    final scheme = currentAsciiScheme();
    final config =
        """import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart';

const stylesheet = AsciiStylesheet(scheme: AsciiScheme.${scheme.name});
const field = AsciiField(
  effect: AsciiEffect.${_effect.name},
  glyphs: AsciiGlyphs.${_glyphs.name},
  interaction: AsciiInteraction.${_brush.name},
  strength: ${_strength / 100},
  speed: ${_speed / 100},
  density: ${_density / 100},
);""";
    return ArcaneThemeProvider(
      stylesheet: AsciiStylesheet(scheme: scheme),
      brightness: brightness,
      child: dom.div(classes: 'ascii-showcase', [
        AsciiFrame(
          style: AsciiFrameStyle.corners,
          classes: 'ascii-observatory',
          child: dom.div([
            dom.div(classes: 'ascii-instruments', [
              Text(
                scheme != AsciiScheme.original
                    ? '✦  ${scheme.label.toUpperCase()}'
                    : brightness == Brightness.dark
                    ? '✦  DEEP SPACE'
                    : '✦  PORCELAIN',
              ),
              _row([
                Button.ghost(
                  label: brightness == Brightness.dark ? 'Light' : 'Dark',
                  attributes: const {'data-kb-theme-toggle': ''},
                ),
                Button.ghost(
                  disabled: AsciiMotion.reduced,
                  label: AsciiMotion.reduced
                      ? 'Still'
                      : enabled
                      ? 'Pause'
                      : 'Play',
                  attributes: {
                    'data-motion-paused': '${!enabled}',
                    'aria-label': AsciiMotion.reduced
                        ? 'Reduced motion'
                        : enabled
                        ? 'Pause motion'
                        : 'Play motion',
                  },
                  onPressed: () => AsciiMotion.enabled = !enabled,
                ),
              ]),
            ]),
            AsciiField(
              effect: _scene,
              glyphs: _glyphs,
              interaction: _brush,
              strength: _strength / 100,
              speed: _speed / 100,
              density: _density / 100,
              child: dom.div([
                const AsciiHeading('ASCII'),
                dom.p(const [AsciiText('A universe made of characters.')]),
                _row(const [
                  Button(label: 'Components', href: '#component-lab'),
                  Button.secondary(
                    label: 'Source ↗',
                    href:
                        'https://github.com/TimeZone-LLC/arcane_jaspr/tree/master/packages/arcane_jaspr_ascii',
                  ),
                ]),
              ]),
            ),
            dom.div(classes: 'ascii-instruments', [
              _scenePicker(),
              dom.span(classes: 'ascii-scene-hint', [
                if (enabled) Text(_sceneHint),
                dom.span(
                  attributes: const {'aria-hidden': 'true'},
                  const [Text('⠁⠃⠇⡇⣧⣿')],
                ),
              ]),
            ]),
          ]),
        ),
        _alphabetStudy(scheme),
        _section('02', 'Living illustrations', [
          dom.div(classes: 'ascii-mobile-effects', [
            _select(
              'Illustration',
              _effect.name,
              [
                for (final e in _scenes.keys) e.name,
                for (final e in AsciiEffect.values)
                  if (!_scenes.containsKey(e)) e.name,
              ],
              (name) =>
                  setState(() => _effect = AsciiEffect.values.byName(name)),
              key: ValueKey(_illustrationRevision),
            ),
          ]),
          _effects('Scenes', _scenes.keys),
          _effects(
            'Patterns',
            AsciiEffect.values.where((e) => !_scenes.containsKey(e)),
          ),
          AsciiField(
            controller: _controller,
            effect: _effect,
            glyphs: _glyphs,
            interaction: _brush,
            strength: _strength / 100,
            speed: _speed / 100,
            density: _density / 100,
          ),
          dom.div(classes: 'ascii-pair', [
            ArcaneSlider(
              label: 'Speed',
              value: _speed,
              min: 10,
              max: 200,
              step: 10,
              valueSuffix: '%',
              onChanged: (v) => setState(() => _speed = v),
            ),
            ArcaneSlider(
              label: 'Density',
              value: _density,
              min: 10,
              max: 150,
              step: 10,
              valueSuffix: '%',
              onChanged: (v) => setState(() => _density = v),
            ),
          ]),
          dom.div(classes: 'ascii-pair ascii-paint', [
            _select(
              'Characters',
              _glyphs.name,
              AsciiGlyphs.values.map((e) => e.name),
              (s) => setState(() => _glyphs = AsciiGlyphs.values.byName(s)),
            ),
            _select(
              'Pointer',
              _brush.name,
              AsciiInteraction.values.map((e) => e.name),
              (s) => setState(() => _brush = AsciiInteraction.values.byName(s)),
            ),
            ArcaneSlider(
              label: 'Interaction strength',
              value: _strength,
              min: 0,
              max: 100,
              step: 5,
              valueSuffix: '%',
              onChanged: (v) => setState(() => _strength = v),
            ),
            ArcaneSlider(
              label: 'Motion intensity',
              value: AsciiMotion.intensity * 100,
              min: 10,
              max: 100,
              step: 5,
              valueSuffix: '%',
              onChanged: (v) => AsciiMotion.intensity = v / 100,
            ),
          ]),
          dom.p(classes: 'ascii-caption', [
            Text(
              enabled
                  ? 'These controls also change the background above. Motion intensity is saved on this device.'
                  : AsciiMotion.reduced
                  ? 'Your device requests reduced motion. The illustration stays still.'
                  : 'Motion is paused. You can still change the illustration.',
            ),
          ]),
          _row([
            DemoCopyButton(
              '',
              capture: _capture,
              label: 'Copy frame',
              onCopyFailed: () => setState(() => _showFrame = true),
            ),
            DemoCopyButton(
              config,
              label: 'Copy Dart',
              onCopyFailed: () => setState(() => _showCode = true),
            ),
            if (_scenes.containsKey(_effect))
              Button.ghost(
                label: 'Set as background',
                onPressed: () => setState(() {
                  _scene = _effect;
                  _pickerRevision++;
                }),
                attributes: {'aria-pressed': '${_scene == _effect}'},
              ),
          ]),
          if (_showFrame)
            dom.pre(classes: 'ascii-export', [Widget.text(_manualCopy ?? '')]),
          if (_showCode)
            dom.pre(classes: 'ascii-export', [Widget.text(config)]),
        ]),
        _section('03', 'Image to text', const [
          AsciiImageStudy(),
        ], id: 'image-study'),
        _section('04', 'Component laboratory', [
          _row([
            _select(
              '${demoRegistry.length} examples',
              _demo,
              demoRegistry.keys,
              (v) => setState(() => _demo = v),
            ),
            Button.secondary(
              label: 'Reset',
              onPressed: () => setState(() => _revision++),
            ),
          ]),
          InteractiveDemo(
            componentType: _demo,
            key: ValueKey('$_demo-$_revision'),
          ),
        ], id: 'component-lab'),
        _section('05', 'Relay station', [
          dom.p(classes: 'ascii-caption', const [
            Text('Sample data · Switch metrics or rename the station.'),
          ]),
          _row([
            for (final item in ['Traffic', 'Latency'])
              Button.ghost(
                label: item,
                attributes: {
                  'aria-pressed': '${_traffic == (item == "Traffic")}',
                },
                onPressed: () => setState(() => _traffic = item == 'Traffic'),
              ),
          ]),
          dom.div(classes: 'ascii-pair', [
            Card(
              child: dom.div(classes: 'ascii-console', [
                dom.strong([Text('●  $_station online')]),
                Text(_traffic ? '2,847 requests / min' : '42 ms median'),
                TextInput(
                  label: 'Station name',
                  value: _draft,
                  onChanged: (v) => setState(() => _draft = v),
                ),
                Button(
                  label: 'Rename',
                  disabled: _draft.trim().isEmpty || _draft.trim() == _station,
                  onPressed: () => setState(() => _open = true),
                ),
              ]),
            ),
            Card(
              child: ArcaneChart(
                title: _traffic ? 'Requests / min' : 'Latency · ms',
                points: [
                  for (final (i, name) in [
                    'East',
                    'West',
                    'North',
                    'South',
                  ].indexed)
                    ArcaneChartPoint(
                      label: name,
                      value: (_traffic
                          ? [618, 825, 410, 994]
                          : [41, 43, 38, 62])[i],
                    ),
                ],
              ),
            ),
          ]),
          AsciiSignal(
            key: ValueKey(_traffic),
            label: _traffic ? 'Traffic · live sample' : 'Latency · live sample',
            columns: 32,
            history: List.generate(32, (i) => _sample((i - 32) * .1)),
            sample: _sample,
          ),
          if (_open)
            ArcaneDialog(
              isOpen: true,
              title: 'Rename station',
              onClose: () => setState(() => _open = false),
              child: Text('Rename $_station to ${_draft.trim()}?'),
              actions: [
                Button.secondary(
                  label: 'Cancel',
                  onPressed: () => setState(() => _open = false),
                ),
                Button(
                  label: 'Confirm',
                  onPressed: () => setState(() {
                    _station = _draft.trim();
                    _open = false;
                  }),
                ),
              ],
            ),
        ]),
      ]),
    );
  }
}
