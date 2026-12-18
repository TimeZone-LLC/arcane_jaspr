part of 'theme_demos.dart';

class _AsciiShowcase extends StatefulWidget {
  const _AsciiShowcase();
  @override
  State<_AsciiShowcase> createState() => _AsciiState();
}

class _AsciiState extends _ShowcaseState<_AsciiShowcase> {
  static const _artFallback = [
    'Hack',
    'SFMono-Regular',
    'Consolas',
    'monospace',
  ];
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
  final _targets = ScrollTargetController();
  AsciiScheme scheme = AsciiScheme.original;
  String? _readerStyle;
  bool motion = true, _intensityEdited = false;
  double _speed = 100, _density = 100, _intensity = 100;
  String _family = 'Blocks', _lettering = 'Arcane', _ink = 'cyan';
  String _station = 'Orion', _draft = 'Lyra';
  bool _open = false, _traffic = true;
  String? _manualFrame, _manualCode;
  static const _motionKey = 'docs.ascii.intensity';

  @override
  void initState() {
    super.initState();
    if (!context.isServer) _readIntensity();
  }

  Future<void> _readIntensity() async {
    final result = await context.services.call(Operation.read, _motionKey);
    final value = double.tryParse(result.value ?? '');
    if (mounted &&
        !_intensityEdited &&
        value != null &&
        value >= 10 &&
        value <= 100) {
      setState(() => _intensity = value);
    }
  }

  void _saveIntensity(double value) {
    _intensityEdited = true;
    setState(() => _intensity = value);
    context.services.call(Operation.write, (
      key: _motionKey,
      value: value.toString(),
    ));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final name = context.theme.name;
    if (name == _readerStyle) return;
    _readerStyle = name;
    final style = originalStyles
        .where((s) => s.id == 'ascii' && s.theme.name == name)
        .firstOrNull;
    if (style != null) scheme = AsciiScheme.values.byName(style.palette);
  }

  bool get enabled => motion && !context.theme.reducedMotion;
  AsciiPalette get palette => dark ? scheme.dark : scheme.light;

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

  String _effectLabel(String name) => switch (name) {
    'blackHole' => 'black hole',
    'dna' => 'DNA',
    'constellation' => 'star chain',
    _ => name,
  };

  void _stepScene(int delta) {
    final index = _scenes.keys.toList().indexOf(_scene);
    setState(
      () => _scene = _scenes.keys.elementAt((index + delta) % _scenes.length),
    );
  }

  Widget _instruments(List<Widget> children) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 12,
    runSpacing: 6,
    children: children,
  );

  Widget _field(AsciiEffect effect, {double height = 240, Widget? child}) =>
      AsciiMotionScope(
        enabled: enabled,
        intensity: _intensity / 100,
        child: AsciiField(
          controller: child == null ? _controller : null,
          effect: effect,
          label:
              '${_scenes[effect] ?? _effectLabel(effect.name)} character scene',
          palette: palette,
          glyphs: _glyphs,
          interaction: _brush,
          strength: _strength / 100,
          speed: _speed / 100,
          density: _density / 100,
          height: height,
          child: child,
        ),
      );

  Widget _scenePicker() => LayoutBuilder(
    builder: (_, bounds) => SizedBox(
      width: math.min(bounds.maxWidth, 340.0),
      child: Row(
        spacing: 6,
        children: [
          Button.secondary(
            label: '←',
            size: ButtonSize.icon,
            semanticLabel: 'Previous background',
            onPressed: () => _stepScene(-1),
          ),
          Expanded(
            child: ArcaneSelect(
              label: 'Background',
              fullWidth: true,
              value: _scene.name,
              options: [
                for (final (index, entry) in _scenes.entries.indexed)
                  ArcaneSelectOption(
                    label:
                        '${(index + 1).toString().padLeft(2, '0')}  ${entry.value}',
                    value: entry.key.name,
                  ),
              ],
              onChanged: (name) =>
                  setState(() => _scene = AsciiEffect.values.byName(name)),
            ),
          ),
          Button.secondary(
            label: '→',
            size: ButtonSize.icon,
            semanticLabel: 'Next background',
            onPressed: () => _stepScene(1),
          ),
        ],
      ),
    ),
  );

  Widget _hero() {
    final reduced = context.theme.reducedMotion;
    final name = scheme != AsciiScheme.original
        ? scheme.label.toUpperCase()
        : dark
        ? 'DEEP SPACE'
        : 'PORCELAIN';
    return AsciiFrame(
      style: AsciiFrameStyle.corners,
      horizontalPadding: 4.8,
      child: Collection(
        gap: 10,
        children: [
          _instruments([
            Text('✦  $name', muted: true),
            Wrap(
              children: [
                Button.ghost(
                  label: dark ? 'Light' : 'Dark',
                  onPressed: () => setState(() => dark = !dark),
                ),
                Button.ghost(
                  disabled: reduced,
                  label: reduced
                      ? 'Still'
                      : enabled
                      ? 'Pause'
                      : 'Play',
                  semanticLabel: reduced
                      ? 'Reduced motion'
                      : enabled
                      ? 'Pause motion'
                      : 'Play motion',
                  onPressed: () => setState(() => motion = !motion),
                ),
              ],
            ),
          ]),
          LayoutBuilder(
            builder: (_, bounds) => _field(
              _scene,
              height: bounds.maxWidth < 480 ? 420 : 544,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 20,
                children: [
                  SizedBox(
                    width: math.min(672, bounds.maxWidth),
                    child: AsciiHeading(
                      'ASCII',
                      palette: palette,
                      showcase: true,
                    ),
                  ),
                  const AsciiText('A universe made of characters.'),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      Button(
                        label: 'Components',
                        onPressed: () => _targets.reveal('component-lab'),
                      ),
                      const Button.secondary(
                        label: 'Source ↗',
                        href: 'https://github.com/TimeZone-LLC/arcane_jaspr/tree/master/packages/arcane_jaspr_ascii',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          _instruments([
            _scenePicker(),
            _row([
              if (enabled) Text(_sceneHint, muted: true),
              const Text('⠁⠃⠇⡇⣧⣿'),
            ]),
          ]),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Center(
    child: Container(
      constraints: const BoxConstraints(maxWidth: 960),
      padding: const EdgeInsets.only(top: 32),
      child: Collection(children: [Text.heading2(title), ...children]),
    ),
  );

  Widget _pair(Widget first, Widget second) => LayoutBuilder(
    builder: (_, bounds) => bounds.maxWidth < 560
        ? Collection(children: [first, second])
        : Row(
            spacing: 32,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              Expanded(child: second),
            ],
          ),
  );

  Widget _alphabetStudy() {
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
    final colors = {
      'cyan': palette.cyan,
      'violet': palette.violet,
      'amber': palette.amber,
      'green': palette.green,
      'coral': palette.coral,
    };
    return _section('01   The alphabet', [
      _pair(
        TextInput(
          label: 'Banner text',
          value: _lettering,
          fullWidth: true,
          placeholder: 'Up to 10 letters or digits',
          error: valid ? null : 'Use A–Z, numbers or spaces.',
          onChanged: (v) => setState(() => _lettering = v),
        ),
        ArcaneSelect.strings(
          label: 'Character family',
          value: _family,
          options: asciiFamilies.keys.toList(),
          onChanged: (v) => setState(() => _family = v),
        ),
      ),
      LayoutBuilder(
        builder: (_, bounds) => Container(
          constraints: const BoxConstraints(minHeight: 208),
          alignment: Alignment.center,
          child: banner.isEmpty
              ? const Text('Enter a word to draw a banner.')
              : Text(
                  banner,
                  whiteSpace: WhiteSpace.pre,
                  softWrap: false,
                  style: TextStyle(
                    fontFamily: 'ArcaneMono',
                    fontFamilyFallback: _artFallback,
                    fontSize: math.min(
                      27.5,
                      bounds.maxWidth * 1.56 / (text.length * 6 - 1),
                    ),
                    height: 0.95,
                    color: Color(colors[_ink]!),
                  ),
                ),
        ),
      ),
      _instruments([Text(sample), _copy(this, 'art', () => banner)]),
      _row([
        for (final color in inks.keys)
          Button.ghost(
            semanticLabel: scheme == AsciiScheme.original
                ? color
                : inks[color]!,
            pressed: _ink == color,
            child: Text(
              '${_ink == color ? '█' : '░'} ${scheme == AsciiScheme.original ? color : inks[color]}',
              style: TextStyle(color: Color(colors[color]!)),
            ),
            onPressed: () => setState(() => _ink = color),
          ),
      ]),
    ]);
  }

  Widget _effects(String label, Iterable<AsciiEffect> effects) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(label, muted: true),
      for (final effect in effects)
        Button.ghost(
          label: _effectLabel(effect.name),
          pressed: _effect == effect,
          size: ButtonSize.small,
          onPressed: () => setState(() => _effect = effect),
        ),
    ],
  );

  Widget _slider(
    String label,
    double value,
    double max,
    ValueChanged<double> change, {
    double min = 10,
    double step = 10,
  }) => ArcaneSlider(
    label: label,
    value: value,
    min: min,
    max: max,
    step: step,
    valueSuffix: '%',
    showBounds: false,
    onChanged: change,
  );

  String _fieldSource() =>
      '''import 'package:arcane_ui/arcane_ui.dart';

const field = AsciiMotionScope(
  enabled: $enabled,
  intensity: ${_intensity / 100},
  child: AsciiField(
    effect: AsciiEffect.${_effect.name},
    palette: AsciiPalette.${palette.name},
    glyphs: AsciiGlyphs.${_glyphs.name},
    interaction: AsciiInteraction.${_brush.name},
    strength: ${_strength / 100},
    speed: ${_speed / 100},
    density: ${_density / 100},
  ),
);''';

  Button _export(
    String label,
    String Function() source,
    ValueChanged<String?> fallback,
  ) => Button.outline(
    label: label,
    onPressed: () async {
      final text = source();
      if (text.isEmpty) {
        context.notify('No frame to copy yet.');
        return;
      }
      final result = await context.services.call(Operation.copy, text);
      if (!mounted) return;
      setState(() => fallback(result.ok ? null : text));
      context.notify(
        result.ok ? 'Copied to clipboard.' : 'Select and copy the text below.',
      );
    },
  );

  Widget _illustrations() {
    final patterns = AsciiEffect.values.where(
      (effect) => !_scenes.containsKey(effect),
    );
    return _section('02   Living illustrations', [
      _row([
        SizedBox(
          width: 185,
          child: ArcaneSelect(
            label: 'Scene',
            value: _effect.name,
            fullWidth: true,
            options: [
              for (final effect in [..._scenes.keys, ...patterns])
                ArcaneSelectOption(
                  value: effect.name,
                  label: _effectLabel(effect.name),
                ),
            ],
            onChanged: (name) =>
                setState(() => _effect = AsciiEffect.values.byName(name)),
          ),
        ),
        _picker(
          'Palette',
          [for (final item in AsciiScheme.values) item.label],
          scheme.label,
          (name) => setState(
            () =>
                scheme = AsciiScheme.values.firstWhere((s) => s.label == name),
          ),
        ),
        ArcaneToggleSwitch(
          label: 'Motion',
          value: enabled,
          disabled: context.theme.reducedMotion,
          onChanged: (v) => setState(() => motion = v),
        ),
      ]),
      LayoutBuilder(
        builder: (_, bounds) => bounds.maxWidth < 600
            ? const SizedBox.shrink()
            : Collection(
                gap: 4,
                children: [
                  _effects('Scenes', _scenes.keys),
                  _effects('Patterns', patterns),
                ],
              ),
      ),
      _field(_effect),
      _pair(
        _slider('Speed', _speed, 200, (v) => setState(() => _speed = v)),
        _slider('Density', _density, 150, (v) => setState(() => _density = v)),
      ),
      _pair(
        ArcaneSelect.strings(
          label: 'Characters',
          options: [for (final glyphs in AsciiGlyphs.values) glyphs.name],
          value: _glyphs.name,
          onChanged: (name) =>
              setState(() => _glyphs = AsciiGlyphs.values.byName(name)),
        ),
        ArcaneSelect.strings(
          label: 'Pointer',
          options: [for (final brush in AsciiInteraction.values) brush.name],
          value: _brush.name,
          onChanged: (name) =>
              setState(() => _brush = AsciiInteraction.values.byName(name)),
        ),
      ),
      _pair(
        _slider(
          'Interaction strength',
          _strength,
          100,
          (v) => setState(() => _strength = v),
          min: 0,
          step: 5,
        ),
        _slider('Motion intensity', _intensity, 100, _saveIntensity, step: 5),
      ),
      Text(
        enabled
            ? 'These controls also change the background above. Motion intensity is saved on this device.'
            : context.theme.reducedMotion
            ? 'Your device requests reduced motion. The illustration stays still.'
            : 'Motion is paused. You can still change the illustration.',
        muted: true,
      ),
      _row([
        _export(
          'Copy frame',
          _controller.capture,
          (text) => _manualFrame = text,
        ),
        _export('Copy Dart', _fieldSource, (text) => _manualCode = text),
        if (_scenes.containsKey(_effect))
          Button.ghost(
            label: 'Set as background',
            pressed: _scene == _effect,
            onPressed: () => setState(() => _scene = _effect),
          ),
      ]),
      for (final text in [_manualFrame, _manualCode].whereType<String>())
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Text(
            text,
            whiteSpace: WhiteSpace.pre,
            style: const TextStyle(
              fontFamily: 'ArcaneMono',
              fontFamilyFallback: _artFallback,
            ),
          ),
        ),
    ]);
  }

  double _sample(double t) => _traffic
      ? .58 + .24 * math.sin(t * 2) + .15 * math.sin(t * 6)
      : .34 + .17 * math.cos(t * 3) + .38 * math.pow(math.sin(t * 2), 12);

  Widget _relay() {
    final readings = _traffic
        ? const [618, 825, 410, 994]
        : const [41, 43, 38, 62];
    final history = List.generate(32, (i) => _sample((i - 32) * .1));
    return _section('05   Relay station', [
      const Text(
        'Sample data · Switch metrics or rename the station.',
        muted: true,
      ),
      _row([
        for (final item in ['Traffic', 'Latency'])
          Button.ghost(
            label: item,
            pressed: _traffic == (item == 'Traffic'),
            onPressed: () => setState(() => _traffic = item == 'Traffic'),
          ),
        _picker(
          'Sample readings',
          const ['Requests / min', 'Latency (ms)'],
          _traffic ? 'Requests / min' : 'Latency (ms)',
          (metric) => setState(() => _traffic = metric == 'Requests / min'),
        ),
      ]),
      _pair(
        Card(
          child: Collection(
            children: [
              Text('●  $_station online', heading: true),
              Text(_traffic ? '2,847 requests / min' : '42 ms median'),
              TextInput(
                label: 'Station name',
                value: _draft,
                fullWidth: true,
                onChanged: (v) => setState(() => _draft = v),
              ),
              Button(
                label: 'Rename',
                disabled: _draft.trim().isEmpty || _draft.trim() == _station,
                onPressed: () => setState(() => _open = true),
              ),
            ],
          ),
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
                ArcaneChartPoint(label: name, value: readings[i]),
            ],
          ),
        ),
      ),
      AsciiArt(
        asciiWaveform([
          for (final n in readings) n / (_traffic ? 1000 : 65),
        ], rows: 5),
      ),
      Text(readings.join('  ·  ')),
      AsciiFrame(
        style: AsciiFrameStyle.corners,
        child: AsciiMotionScope(
          enabled: enabled,
          intensity: _intensity / 100,
          child: AsciiSignal(
            key: ValueKey(_traffic),
            label: _traffic ? 'Traffic · live sample' : 'Latency · live sample',
            columns: 32,
            history: history,
            sample: _sample,
          ),
        ),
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
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final style = originalStyles.firstWhere(
      (s) => s.id == 'ascii' && s.palette == scheme.name,
    );
    return _surface(context, style.themeFor(dark), dark, [
      _hero(),
      _alphabetStudy(),
      _illustrations(),
      _section('03   Image to text', [_ImageStudy(palette: palette)]),
      ScrollTargets(
        controller: _targets,
        child: ScrollTarget(
          id: 'component-lab',
          child: _section('04   Component laboratory', [const _Laboratory()]),
        ),
      ),
      _relay(),
    ], fullBleed: true);
  }
}
