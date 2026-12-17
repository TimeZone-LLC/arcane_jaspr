import 'dart:math' as math;
import 'dart:typed_data';

import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/demos.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';

Widget? themeDemo(String pageId) => switch (pageId) {
  'jaspr/ascii' => const _AsciiShowcase(),
  'jaspr/minimalism' => const _MinimalismShowcase(),
  'lexicon/features/ascii-motion' => const _LexiconMotion(),
  _ => null,
};

Widget _surface(
  BuildContext context,
  ArcaneTheme theme,
  bool dark,
  List<Widget> children,
) => ArcaneThemeProvider(
  theme: theme,
  brightness: dark ? Brightness.dark : Brightness.light,
  highContrast: ArcaneThemeProvider.of(context)?.highContrast ?? false,
  reduceMotion: context.theme.reducedMotion,
  child: Builder(
    builder: (inner) => Card(
      fillWidth: true,
      border: false,
      backgroundColor: Color(inner.theme.colors.surface),
      padding: const EdgeInsets.all(16),
      child: Collection(children: children),
    ),
  ),
);

Widget _row(List<Widget> children) => Wrap(
  spacing: 12,
  runSpacing: 10,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: children,
);

Widget _picker(
  String label,
  List<String> options,
  String value,
  ValueChanged<String> change,
) => SizedBox(
  width: 185,
  child: ArcaneSelect.strings(
    label: label,
    options: options,
    value: value,
    onChanged: change,
  ),
);

Button _copy(State owner, String name, String Function() text) =>
    Button.outline(
      label: 'Copy $name',
      onPressed: () async {
        final source = text();
        if (source.isEmpty) {
          owner.context.notify('No $name to copy yet.');
          return;
        }
        final result = await owner.context.services.call(
          Operation.copy,
          source,
        );
        if (owner.mounted) {
          owner.context.notify(
            result.ok ? 'Copied to clipboard.' : 'Clipboard unavailable.',
          );
        }
      },
    );

// Local light/dark experiments persist while interacting with the demo.
// Changing the reader appearance takes precedence without resetting the scene.
abstract class _ShowcaseState<T extends StatefulWidget> extends State<T> {
  Brightness? _readerBrightness;
  late bool dark;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = context.brightness;
    if (brightness != _readerBrightness) {
      _readerBrightness = brightness;
      dark = brightness == Brightness.dark;
    }
  }
}

class _MinimalismShowcase extends StatefulWidget {
  const _MinimalismShowcase();
  @override
  State<_MinimalismShowcase> createState() => _MinimalismState();
}

class _MinimalismState extends _ShowcaseState<_MinimalismShowcase> {
  bool motion = true;
  int replay = 0;

  @override
  Widget build(BuildContext context) {
    final animate = motion && !context.theme.reducedMotion;
    final style = originalStyles.firstWhere((s) => s.id == 'minimalism');
    return _surface(context, style.themeFor(dark), dark, [
      MinimalismDatum(
        label: 'ORBIT',
        value: dark ? 'INK' : 'PAPER',
        animated: animate,
      ),
      Center(
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 260),
          child: MinimalismOrbit(
            duration: const Duration(seconds: 36),
            animated: animate,
            children: [
              for (final mark in ['Aa', '01', '+ / :'])
                Builder(
                  builder: (inner) => Container(
                    color: Color(inner.theme.colors.surface),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(mark, weight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ),
      ),
      _row([
        Button.outline(
          label: dark ? 'Use paper' : 'Use ink',
          onPressed: () => setState(() => dark = !dark),
        ),
        Button.outline(
          label: animate ? 'Pause motion' : 'Play motion',
          disabled: context.theme.reducedMotion,
          onPressed: () => setState(() => motion = !motion),
        ),
      ]),
      MinimalismDatum(
        label: 'TEXT MOTION',
        value: '02',
        animated: animate,
        key: Key('rule-$replay'),
      ),
      MinimalismText(
        'Connection established.',
        key: Key('decode-$replay'),
        motion: animate
            ? MinimalismTextMotion.decode
            : MinimalismTextMotion.none,
      ),
      MinimalismText(
        'Waiting for the next command.',
        key: Key('type-$replay'),
        motion: animate
            ? MinimalismTextMotion.typewriter
            : MinimalismTextMotion.none,
        duration: const Duration(milliseconds: 1400),
        delay: const Duration(milliseconds: 150),
        cursor: animate,
      ),
      MinimalismReveal(
        key: Key('reveal-$replay'),
        animated: animate,
        delay: const Duration(milliseconds: 620),
        child: const Text('A measured entrance.', muted: true),
      ),
      Button(
        label: 'Replay text',
        disabled: !animate,
        onPressed: () => setState(() => replay++),
      ),
      MinimalismDatum(label: 'COMPONENTS', animated: animate),
      const _Laboratory(),
    ]);
  }
}

class _AsciiShowcase extends StatefulWidget {
  const _AsciiShowcase();
  @override
  State<_AsciiShowcase> createState() => _AsciiState();
}

class _AsciiState extends _ShowcaseState<_AsciiShowcase> {
  final scene = AsciiFieldController();
  AsciiEffect effect = AsciiEffect.ocean;
  AsciiInteraction pointer = AsciiInteraction.ripple;
  AsciiGlyphs glyphs = AsciiGlyphs.original;
  AsciiScheme scheme = AsciiScheme.deepOcean;
  bool motion = true;
  String? _readerStyle;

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

  double density = 100, speed = 100;
  String word = 'ARCANE';
  bool latency = false;

  AsciiPalette get palette => dark ? scheme.dark : scheme.light;

  Widget _choice<T extends Enum>(
    String label,
    List<T> options,
    T selected,
    ValueChanged<T> change,
  ) => _picker(
    label,
    [for (final item in options) item.name],
    selected.name,
    (name) => setState(() => change(options.byName(name))),
  );

  Widget _slider(
    String label,
    double value,
    double max,
    ValueChanged<double> change,
  ) => SizedBox(
    width: 185,
    child: ArcaneSlider(
      label: label,
      value: value,
      min: 10,
      max: max,
      step: 10,
      valueSuffix: '%',
      showBounds: false,
      onChanged: (v) => setState(() => change(v)),
    ),
  );

  String _fieldSource() =>
      '''AsciiMotionScope(
  enabled: $motion,
  child: AsciiField(
    effect: AsciiEffect.${effect.name},
    palette: AsciiPalette.${palette.name},
    glyphs: AsciiGlyphs.${glyphs.name},
    interaction: AsciiInteraction.${pointer.name},
    speed: ${speed / 100},
    density: ${density / 100},
  ),
)''';

  @override
  Widget build(BuildContext context) {
    final banner = asciiBanner(word, ink: '#@');
    final readings = latency
        ? const [41, 43, 38, 62, 49, 52, 42]
        : const [618, 825, 410, 994, 720, 830, 910];
    final style = originalStyles.firstWhere(
      (s) => s.id == 'ascii' && s.palette == scheme.name,
    );
    return _surface(context, style.themeFor(dark), dark, [
      const Text('01   The alphabet', heading: true),
      AsciiArt(banner, label: word, heading: true),
      _row([
        SizedBox(
          width: 185,
          child: TextInput(
            label: 'Letters and digits',
            value: word,
            fullWidth: true,
            onChanged: (value) => setState(() {
              final clean = value.replaceAll(RegExp('[^A-Za-z0-9 ]'), '');
              word = clean.substring(0, math.min(10, clean.length));
            }),
          ),
        ),
        _copy(this, 'art', () => banner),
      ]),
      const Text('02   Living illustrations', heading: true),
      AsciiMotionScope(
        enabled: motion,
        child: AsciiField(
          controller: scene,
          effect: effect,
          glyphs: glyphs,
          interaction: pointer,
          label: '${effect.name} character scene',
          palette: palette,
          density: density / 100,
          speed: speed / 100,
        ),
      ),
      _row([
        _choice('Scene', AsciiEffect.values, effect, (e) => effect = e),
        _picker(
          'Palette',
          [for (final item in AsciiScheme.values) item.label],
          scheme.label,
          (name) => setState(
            () =>
                scheme = AsciiScheme.values.firstWhere((s) => s.label == name),
          ),
        ),
        _choice('Characters', AsciiGlyphs.values, glyphs, (g) => glyphs = g),
        _choice(
          'Pointer',
          AsciiInteraction.values,
          pointer,
          (p) => pointer = p,
        ),
        _slider('Speed', speed, 200, (v) => speed = v),
        _slider('Density', density, 150, (v) => density = v),
      ]),
      _row([
        ArcaneToggleSwitch(
          label: 'Motion',
          value: motion && !context.theme.reducedMotion,
          disabled: context.theme.reducedMotion,
          onChanged: (v) => setState(() => motion = v),
        ),
        ArcaneToggleSwitch(
          label: 'Dark',
          value: dark,
          onChanged: (v) => setState(() => dark = v),
        ),
        _copy(this, 'frame', scene.capture),
        _copy(this, 'Dart', _fieldSource),
      ]),
      const Text('03   Image to text', heading: true),
      _ImageStudy(palette: palette),
      const Text('04   Component laboratory', heading: true),
      const _Laboratory(),
      const Text('05   Relay station', heading: true),
      _picker(
        'Sample readings',
        const ['Requests / min', 'Latency (ms)'],
        latency ? 'Latency (ms)' : 'Requests / min',
        (metric) => setState(() => latency = metric == 'Latency (ms)'),
      ),
      AsciiArt(
        asciiWaveform([
          for (final n in readings) n / (latency ? 65 : 1000),
        ], rows: 5),
      ),
      Text(readings.join('  ·  ')),
    ]);
  }
}

class _Laboratory extends StatefulWidget {
  const _Laboratory();
  @override
  State<_Laboratory> createState() => _LaboratoryState();
}

class _LaboratoryState extends State<_Laboratory> {
  static final examples = {
    for (final page in book.pages)
      if (componentCode(page.component) != null) page.title: page.component!,
  };
  String title = 'Button';
  int revision = 0;

  @override
  Widget build(BuildContext context) => Collection(
    children: [
      _row([
        _picker(
          'Component',
          examples.keys.toList()..sort(),
          title,
          (name) => setState(() => title = name),
        ),
        Button.outline(
          label: 'Reset',
          onPressed: () => setState(() => revision++),
        ),
      ]),
      Container(
        key: Key('$title-$revision'),
        child: componentDemo(examples[title]),
      ),
    ],
  );
}

class _ImageStudy extends StatefulWidget {
  final AsciiPalette palette;
  const _ImageStudy({required this.palette});
  @override
  State<_ImageStudy> createState() => _ImageStudyState();
}

class _ImageStudyState extends State<_ImageStudy> {
  // A small local RGBA landscape keeps the conversion usable offline.
  static final horizon = _landscape();
  static AsciiRaster _landscape() {
    const width = 180, height = 96;
    final pixels = Uint8List(width * height * 4);
    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final sun = (x - 116) * (x - 116) + (y - 34) * (y - 34) < 26 * 26;
        final ridge = y > 48 + 14 * math.sin(x / 33) + 6 * math.cos(x / 8);
        final shore = y > 72 + 8 * math.sin(x / 23);
        final tone = shore
            ? 16
            : ridge
            ? 80
            : sun
            ? 255
            : 110 + y;
        final i = (y * width + x) * 4;
        pixels[i] = pixels[i + 1] = pixels[i + 2] = tone;
        pixels[i + 3] = 255;
      }
    }
    return AsciiRaster(width, height, pixels);
  }

  bool invert = false;
  double columns = 40;
  String shading = 'Classic';
  static const ramps = {
    'Classic': ' .:-=+*#%@',
    'Blocks': ' ░▒▓█',
    'Dots': ' .·oO@',
  };

  @override
  Widget build(BuildContext context) {
    final picture = horizon.convert(
      columns: columns.toInt(),
      invert: invert,
      ramp: ramps[shading]!,
    );
    return Collection(
      children: [
        AsciiImage(
          picture,
          palette: widget.palette,
          label: 'Sunset behind two mountain ridges',
        ),
        _row([
          _picker(
            'Shading',
            ramps.keys.toList(),
            shading,
            (s) => setState(() => shading = s),
          ),
          SizedBox(
            width: 185,
            child: ArcaneSlider(
              label: 'Columns',
              value: columns,
              min: 20,
              max: 80,
              step: 4,
              showBounds: false,
              onChanged: (v) => setState(() => columns = v),
            ),
          ),
          ArcaneToggleSwitch(
            label: 'Invert',
            value: invert,
            onChanged: (v) => setState(() => invert = v),
          ),
          _copy(this, 'image', () => picture.text),
        ]),
      ],
    );
  }
}

// Lexicon exposes this specimen only with the Minimalism stylesheet active.
class _LexiconMotion extends StatefulWidget {
  const _LexiconMotion();
  @override
  State<_LexiconMotion> createState() => _LexiconMotionState();
}

class _LexiconMotionState extends State<_LexiconMotion> {
  bool paused = false;
  int replay = 0;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    if (originalChrome(theme).id != 'minimalism') {
      return const Text(
        'Select Minimalism in the stylesheet menu to view this example.',
      );
    }
    final moving = !paused && !theme.reducedMotion;
    return Collection(
      children: [
        Collection(
          key: Key('entrance-$replay'),
          children: [
            MinimalismDatum(
              label: 'Motion specimen',
              value: 'Minimalism',
              animated: moving,
            ),
            MinimalismReveal(
              animated: moving,
              child: const Text(
                'Space for the words.',
                style: TextStyle(
                  fontSize: 40,
                  height: 1.02,
                  letterSpacing: -2.2,
                ),
              ),
            ),
            MinimalismReveal(
              animated: moving,
              delay: const Duration(milliseconds: 100),
              child: const Text(
                'Open space, fine lines, and a quiet orbit. Labels resolve once; the page stays readable.',
                muted: true,
              ),
            ),
            MinimalismText(
              'Paper / ink / motion',
              motion: moving
                  ? MinimalismTextMotion.decode
                  : MinimalismTextMotion.none,
              duration: const Duration(milliseconds: 850),
            ),
            Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 260),
                child: MinimalismOrbit(animated: moving),
              ),
            ),
          ],
        ),
        _row([
          Button.ghost(
            label: moving ? 'Pause motion' : 'Resume motion',
            disabled: theme.reducedMotion,
            onPressed: () => setState(() => paused = !paused),
          ),
          Button.ghost(
            label: 'Replay entrance',
            disabled: !moving,
            onPressed: () => setState(() => replay++),
          ),
          Text(moving ? 'Motion enabled' : 'Motion paused'),
        ]),
        const Text(
          'Your system’s reduced-motion preference takes priority.',
          muted: true,
        ),
      ],
    );
  }
}
