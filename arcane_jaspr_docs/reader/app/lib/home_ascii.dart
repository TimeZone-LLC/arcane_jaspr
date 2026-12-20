part of 'theme_demos.dart';

const _studyLabel = (size: 16.0, lineHeight: 24.8, gap: 4.0);
const _alphabetLabel = (size: 16.0, lineHeight: 22.4, gap: 10.0);

// The original copy action has a separate 16px icon. Reserve its space
// even when the fallback font paints the copy glyph as a narrow cell.
Widget _asciiCopy(String label, VoidCallback? action, {bool compact = false}) {
  final cell = (compact ? 14 : 16) * .60205;
  final decoration = compact ? 68.75 : 76.27;
  return SizedBox(
    width: decoration + cell * label.length,
    child: AsciiButton(
      variant: ButtonVariant.secondary,
      appearance: compact ? AsciiAction.compactCopy : null,
      fullWidth: true,
      label: '▣ $label',
      semanticLabel: label,
      onPressed: action,
      disabled: action == null,
    ),
  );
}

class _AsciiShowcase extends StatefulWidget {
  final double? viewportWidth;
  final double viewportHeight;
  final AsciiPlayback? playback;
  const _AsciiShowcase(this.viewportWidth, this.viewportHeight, this.playback);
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

  // A user pause can be resumed from either control. An operating system
  // motion preference always takes priority over both controls.
  bool get reduced =>
      context.systemAppearance.reduceMotion ||
      (context.theme.reducedMotion && widget.playback?.paused != true);
  bool get enabled => !reduced && !(widget.playback?.paused ?? !motion);

  void toggleMotion() {
    if (reduced) return;
    final playback = widget.playback;
    if (playback != null) {
      playback.toggle();
    } else {
      setState(() => motion = !motion);
    }
  }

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
    spacing: 16,
    runSpacing: 16,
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
          fitGrid: true,
          child: child,
        ),
      );

  Widget _scenePicker(double width, bool compact, double textScale) {
    final step = compact ? AsciiAction.compactStep : AsciiAction.step;
    final label = (widget.viewportWidth ?? width) / textScale > 520;
    final gap = label ? 8.8 : 3.2;
    // The shell spans 22 monospace cells. The label gap uses 1.2 cells
    // at the instrument font size, which changes at 720px.
    final labelGap = (compact ? 11.52 : 13) * .60205 * 1.2;
    final pickerWidth = !label
        ? 306.3
        : compact
        ? 404.83
        : 421.33;
    return SizedBox(
      width: math.min(width, pickerWidth * math.max(1.0, textScale)),
      child: Row(
        children: [
          AsciiButton(
            appearance: step,
            variant: ButtonVariant.secondary,
            label: '←',
            semanticLabel: 'Previous background',
            onPressed: () => _stepScene(-1),
          ),
          SizedBox(width: gap),
          if (label) ...[
            Text(
              'Background',
              muted: true,
              style: TextStyle(
                fontSize: 13.12,
                height: 1.55,
                letterSpacing: compact ? 0 : 1.04,
              ),
            ),
            SizedBox(width: labelGap),
          ],
          Expanded(
            child: AsciiSceneSelect(
              ariaLabel: 'Background',
              compact: !label,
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
          SizedBox(width: gap),
          AsciiButton(
            appearance: step,
            variant: ButtonVariant.secondary,
            label: '→',
            semanticLabel: 'Next background',
            onPressed: () => _stepScene(1),
          ),
        ],
      ),
    );
  }

  Widget _hero() => LayoutBuilder(
    builder: (_, box) {
      final width = box.maxWidth;
      final compact = (widget.viewportWidth ?? width) <= 720;
      final instrument = compact
          ? AsciiAction.compactInstrument
          : AsciiAction.instrument;
      final padding = compact ? 8.0 : 24.0;
      final inner = width - 2 * padding;
      final fontSize = ((widget.viewportWidth ?? width) * .02).clamp(
        15.2,
        20.8,
      );
      final name = scheme != AsciiScheme.original
          ? scheme.label.toUpperCase()
          : dark
          ? 'DEEP SPACE'
          : 'PORCELAIN';
      return AsciiFrame(
        style: AsciiFrameStyle.corners,
        horizontalPadding: padding,
        verticalPadding: compact ? 8 : 9.6,
        cornerColor: Color(palette.cyan),
        child: Collection(
          gap: 0,
          children: [
            _instruments([
              Text(
                '✦  $name',
                muted: true,
                style: TextStyle(
                  fontSize: compact ? 11.52 : 13,
                  height: 1.55,
                  letterSpacing: compact ? 0 : 1.04,
                ),
              ),
              Wrap(
                spacing: compact ? 4 : 0,
                children: [
                  AsciiButton(
                    appearance: instrument,
                    variant: ButtonVariant.ghost,
                    label: dark ? 'Light' : 'Dark',
                    onPressed: () => setState(() => dark = !dark),
                  ),
                  AsciiButton(
                    appearance: instrument,
                    variant: ButtonVariant.ghost,
                    disabled: reduced,
                    motionPaused: !enabled,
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
                    onPressed: toggleMotion,
                  ),
                ],
              ),
            ]),
            LayoutBuilder(
              builder: (_, bounds) => _field(
                _scene,
                height: compact
                    ? 448
                    : (widget.viewportHeight * .72).clamp(512.0, 832.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: math.min(672, bounds.maxWidth),
                      child: AsciiHeading(
                        'ASCII',
                        palette: palette,
                        showcase: true,
                      ),
                    ),
                    const SizedBox(height: 20),
                    AsciiText(
                      'A universe made of characters.',
                      style: TextStyle(
                        fontSize: fontSize,
                        letterSpacing: -.035 * fontSize,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 22.4),
                    Wrap(
                      spacing: compact ? 4 : 16,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AsciiButton(
                          appearance: compact ? AsciiAction.compactHero : null,
                          label: 'Components',
                          onPressed: () => _targets.reveal('component-lab'),
                        ),
                        AsciiButton(
                          appearance: compact ? AsciiAction.compactHero : null,
                          variant: ButtonVariant.secondary,
                          label: 'Source ↗',
                          href: 'https://github.com/TimeZone-LLC/arcane_jaspr/tree/master/packages/arcane_jaspr_ascii',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if ((widget.viewportWidth ?? width) <= 900)
              Center(child: _scenePicker(inner, compact, box.textScale))
            else
              _instruments([
                _scenePicker(inner, compact, box.textScale),
                Wrap(
                  spacing: 2 * 13 * .60205,
                  children: [
                    if (enabled)
                      Text(
                        _sceneHint,
                        muted: true,
                        style: const TextStyle(fontSize: 13, height: 1.55),
                      ),
                    Text(
                      '⠁⠃⠇⡇⣧⣿',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.55,
                        color: Color(palette.cyan),
                      ),
                    ),
                  ],
                ),
              ]),
          ],
        ),
      );
    },
  );

  Widget _section(String title, List<Widget> children, {double gap = 16}) =>
      LayoutBuilder(
        builder: (_, bounds) {
          final viewport = widget.viewportWidth ?? bounds.maxWidth;
          final size = (viewport * .03).clamp(19.2, 32.0);
          return Center(
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxWidth: 960),
              padding: EdgeInsets.only(
                top: (viewport * .07).clamp(48.0, 96.0) - 16,
                left: viewport <= 720 ? 9.6 : 0,
                right: viewport <= 720 ? 9.6 : 0,
              ),
              child: Collection(
                gap: 0,
                children: [
                  Row(
                    spacing: (viewport * .03).clamp(20.0, 28.8) * .72246,
                    children: [
                      Text(
                        title.substring(0, 2),
                        whiteSpace: WhiteSpace.nowrap,
                        style: TextStyle(
                          color: Color(palette.coral),
                          fontSize: 15.2,
                          height: 1.35,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Flexible(
                        flex: 4,
                        child: Text(
                          title.substring(2).trimLeft().toUpperCase(),
                          heading: true,
                          role: TextRole.section,
                          style: TextStyle(
                            fontFamily: 'ArcaneCells',
                            fontSize: size,
                            height: 1.3,
                            letterSpacing: size * .02,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '┄' * 120,
                          excludeSemantics: true,
                          selectable: false,
                          whiteSpace: WhiteSpace.nowrap,
                          overflow: TextOverflow.clip,
                          style: TextStyle(
                            fontSize: 16,
                            height: 1,
                            color: Color(palette.cyan).withAlpha(145),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22.4),
                  Collection(gap: gap, children: children),
                ],
              ),
            ),
          );
        },
      );

  Widget _pair(Widget first, Widget second) => LayoutBuilder(
    builder: (_, bounds) => (widget.viewportWidth ?? bounds.maxWidth) <= 720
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
          labelMetrics: _alphabetLabel,
          value: _lettering,
          fullWidth: true,
          placeholder: (widget.viewportWidth ?? 0) < 360
              ? 'Max 10 characters'
              : 'Up to 10 letters or digits',
          error: valid ? null : 'Use A–Z, numbers or spaces.',
          onChanged: (v) => setState(() => _lettering = v),
        ),
        ArcaneSelect.strings(
          label: 'Character family',
          labelMetrics: _alphabetLabel,
          value: _family,
          options: asciiFamilies.keys.toList(),
          onChanged: (v) => setState(() => _family = v),
        ),
      ),
      const SizedBox(height: 16),
      LayoutBuilder(
        builder: (_, bounds) => Container(
          constraints: BoxConstraints(
            minHeight: (widget.viewportWidth ?? bounds.maxWidth) <= 720
                ? 144
                : 208,
          ),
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
                      27.52,
                      bounds.maxWidth * 1.61 / (text.length * 6 - 1),
                    ),
                    height: .91,
                    color: Color(colors[_ink]!),
                  ),
                ),
        ),
      ),
      LayoutBuilder(
        builder: (_, bounds) {
          final compact = (widget.viewportWidth ?? bounds.maxWidth) <= 720;
          final size = compact ? 14.0 : 16.0;
          return Collection(
            gap: 0,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 9.63281,
                runSpacing: 9.63281,
                children: [
                  Text(
                    sample,
                    muted: true,
                    style: TextStyle(
                      fontSize: compact ? 15.2 : 19.2,
                      height: 1.55,
                    ),
                  ),
                  _asciiCopy(
                    'Copy art',
                    banner.isEmpty
                        ? null
                        : _copy(this, 'art', () => banner).onPressed,
                    compact: compact,
                  ),
                ],
              ),
              Wrap(
                spacing: compact ? 12 : 18.4,
                runSpacing: compact ? 0 : 8,
                children: [
                  for (final color in inks.keys)
                    Card(
                      variant: CardVariant.ghost,
                      border: false,
                      padding: EdgeInsets.zero,
                      ariaLabel: scheme == AsciiScheme.original
                          ? color
                          : inks[color]!,
                      pressed: _ink == color,
                      onTap: () => setState(() => _ink = color),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44),
                        alignment: Alignment.center,
                        padding: EdgeInsets.symmetric(horizontal: size * .15),
                        child: Text(
                          '${_ink == color ? '█' : '░'} ${scheme == AsciiScheme.original ? color : inks[color]}',
                          style: TextStyle(
                            color: Color(colors[color]!),
                            fontSize: size,
                            height: 1.55,
                            decoration: _ink == color
                                ? TextDecoration.underline
                                : null,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    ], gap: 0);
  }

  Widget _effects(String label, Iterable<AsciiEffect> effects) => LayoutBuilder(
    builder: (_, box) {
      final stacked = (widget.viewportWidth ?? box.maxWidth) <= 900;
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 2.4,
        children: [
          Container(
            width: stacked ? box.maxWidth : 96.33,
            padding: EdgeInsets.only(top: stacked ? 10.4 : 0),
            child: Text(
              label,
              muted: true,
              style: const TextStyle(fontSize: 16, height: 1.55),
            ),
          ),
          for (final effect in effects)
            AsciiButton(
              appearance: AsciiAction.effect,
              variant: ButtonVariant.ghost,
              label: _effectLabel(effect.name),
              pressed: _effect == effect,
              onPressed: () => setState(() => _effect = effect),
            ),
        ],
      );
    },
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
    labelHeight: 1.55,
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
    fitGrid: true,
  ),
);''';

  Widget _export(
    String label,
    String Function() source,
    ValueChanged<String?> fallback,
  ) => _asciiCopy(label, () async {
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
  });

  Widget _illustrations() {
    final patterns = AsciiEffect.values.where(
      (effect) => !_scenes.containsKey(effect),
    );
    return _section('02   Living illustrations', [
      LayoutBuilder(
        builder: (_, bounds) {
          final compact = (widget.viewportWidth ?? bounds.maxWidth) <= 720;
          return Collection(
            gap: 0,
            children: [
              if (compact)
                ArcaneSelect(
                  label: 'Illustration',
                  labelMetrics: _studyLabel,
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
                )
              else ...[
                _effects('Scenes', _scenes.keys),
                _effects('Patterns', patterns),
              ],
              const SizedBox(height: 16),
              _field(_effect, height: compact ? 240 : 288),
            ],
          );
        },
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: _pair(
          _slider('Speed', _speed, 200, (v) => setState(() => _speed = v)),
          _slider(
            'Density',
            _density,
            150,
            (v) => setState(() => _density = v),
          ),
        ),
      ),
      // The paint controls use a 20px row gap in a two-column grid.
      // The single-column phone layout uses 16px between every control.
      LayoutBuilder(
        builder: (_, bounds) => Collection(
          gap: (widget.viewportWidth ?? bounds.maxWidth) <= 720 ? 16 : 20,
          children: [
            _pair(
              ArcaneSelect.strings(
                label: 'Characters',
                labelMetrics: _studyLabel,
                options: [for (final glyphs in AsciiGlyphs.values) glyphs.name],
                value: _glyphs.name,
                onChanged: (name) =>
                    setState(() => _glyphs = AsciiGlyphs.values.byName(name)),
              ),
              ArcaneSelect.strings(
                label: 'Pointer',
                labelMetrics: _studyLabel,
                options: [
                  for (final brush in AsciiInteraction.values) brush.name,
                ],
                value: _brush.name,
                onChanged: (name) => setState(
                  () => _brush = AsciiInteraction.values.byName(name),
                ),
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
              _slider(
                'Motion intensity',
                _intensity,
                100,
                _saveIntensity,
                step: 5,
              ),
            ),
          ],
        ),
      ),
      Text(
        enabled
            ? 'These controls also change the background above. Motion intensity is saved on this device.'
            : reduced
            ? 'Your device requests reduced motion. The illustration stays still.'
            : 'Motion is paused. You can still change the illustration.',
        muted: true,
        style: const TextStyle(fontSize: 15.04, height: 1.55),
      ),
      Wrap(
        spacing: (widget.viewportWidth ?? 0) <= 720 ? 12 : 16,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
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
        ],
      ),
      // Jaspr Home already provides a palette picker and motion control.
      // Embedded examples can run without the Ascii reader toolbar.
      if (widget.viewportWidth == null ||
          context.theme.controls?.buttonStyle != ButtonStyleId.ascii)
        _row([
          _picker(
            'Palette',
            [for (final item in AsciiScheme.values) item.label],
            scheme.label,
            (name) => setState(
              () => scheme = AsciiScheme.values.firstWhere(
                (s) => s.label == name,
              ),
            ),
          ),
          ArcaneToggleSwitch(
            label: 'Motion',
            value: enabled,
            disabled: reduced,
            onChanged: (_) => toggleMotion(),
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

  Widget _signalPlot(AsciiSignal signal, List<double> samples) => LayoutBuilder(
    builder: (_, bounds) {
      // One meter row is 15 monospace cells. Keep at least 19rem for
      // the waveform, moving the meter to its own line on small screens.
      const gap = 20.0;
      const meterWidth = 15 * 16 * .60205;
      final stacked = bounds.maxWidth < 304 + meterWidth + gap;
      final width = bounds.maxWidth - (stacked ? 0 : meterWidth + gap);
      final size = math.min(20.48, 1.6 * width / signal.columns);
      Widget art(String text, int ink, double height) => Text(
        text,
        whiteSpace: WhiteSpace.pre,
        overflow: TextOverflow.clip,
        selectable: false,
        excludeSemantics: true,
        style: TextStyle(
          fontFamily: 'ArcaneMono',
          fontFamilyFallback: _artFallback,
          fontSize: size,
          height: height,
          color: Color(ink),
        ),
      );
      final plot = Collection(
        gap: 10.4,
        children: [
          Text(
            signal.label,
            muted: true,
            style: const TextStyle(fontSize: 14, height: 1.55),
          ),
          art(
            asciiWaveform(samples, columns: signal.columns, rows: 5),
            palette.cyan,
            1,
          ),
          art(asciiSparkline(samples), palette.violet, 1.55),
        ],
      );
      final meter = Padding(
        padding: const EdgeInsets.symmetric(vertical: 10.4),
        child: AsciiRadialMeter(
          samples.last,
          label: signal.label,
          showcasePalette: palette,
        ),
      );
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: stacked
            ? Collection(
                gap: gap,
                children: [
                  plot,
                  Center(child: meter),
                ],
              )
            : Row(
                spacing: gap,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: plot),
                  meter,
                ],
              ),
      );
    },
  );

  Widget _relay() => LayoutBuilder(
    builder: (_, bounds) {
      final compact = (widget.viewportWidth ?? bounds.maxWidth) <= 720;
      final padding = EdgeInsets.all(compact ? 18.4 : 25.6);
      final readings = _traffic
          ? const [618, 825, 410, 994]
          : const [41, 43, 38, 62];
      final history = List.generate(32, (i) => _sample((i - 32) * .1));
      return _section('05   Relay station', [
        const Text(
          'Sample data · Switch metrics or rename the station.',
          muted: true,
          style: TextStyle(fontSize: 15.04, height: 1.55),
        ),
        Wrap(
          spacing: compact ? 12 : 16,
          runSpacing: compact ? 12 : 16,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final item in ['Traffic', 'Latency'])
              Button.ghost(
                label: item,
                pressed: _traffic == (item == 'Traffic'),
                onPressed: () => setState(() => _traffic = item == 'Traffic'),
              ),
          ],
        ),
        ResponsiveGrid(
          columns: Adaptive(compact: compact ? 1 : 2),
          spacing: compact ? 16 : 32,
          children: [
            Card(
              padding: padding,
              child: Collection(
                gap: 16,
                children: [
                  Text(
                    '●  $_station online',
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.55,
                      fontWeight: FontWeight.w700,
                      color: Color(palette.green),
                    ),
                  ),
                  Text(
                    _traffic ? '2,847 requests / min' : '42 ms median',
                    style: const TextStyle(fontSize: 16, height: 1.55),
                  ),
                  TextInput(
                    label: 'Station name',
                    value: _draft,
                    fullWidth: true,
                    onChanged: (v) => setState(() => _draft = v),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Button(
                      label: 'Rename',
                      disabled:
                          _draft.trim().isEmpty || _draft.trim() == _station,
                      onPressed: () => setState(() => _open = true),
                    ),
                  ),
                ],
              ),
            ),
            Card(
              padding: padding,
              child: ArcaneChart(
                title: _traffic ? 'Requests / min' : 'Latency · ms',
                lineHeight: 1.55,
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
          ],
        ),
        AsciiMotionScope(
          enabled: enabled,
          intensity: _intensity / 100,
          child: AsciiSignal(
            key: ValueKey(_traffic),
            label: _traffic ? 'Traffic · live sample' : 'Latency · live sample',
            columns: 32,
            history: history,
            sample: _sample,
            plotBuilder: _signalPlot,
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
    },
  );

  @override
  Widget build(BuildContext context) {
    final style = originalStyles.firstWhere(
      (s) => s.id == 'ascii' && s.palette == scheme.name,
    );
    return AsciiMotionScope(
      enabled: enabled,
      intensity: _intensity / 100,
      child: _surface(context, style.themeFor(dark), dark, [
        _hero(),
        _alphabetStudy(),
        _illustrations(),
        _section('03   Image to text', [_ImageStudy(palette: palette)]),
        ScrollTargets(
          controller: _targets,
          child: ScrollTarget(
            id: 'component-lab',
            child: _section('04   Component laboratory', [
              LayoutBuilder(
                builder: (_, bounds) => _Laboratory(
                  viewportWidth: widget.viewportWidth ?? bounds.maxWidth,
                ),
              ),
            ]),
          ),
        ),
        _relay(),
      ], fullBleed: true),
    );
  }
}
