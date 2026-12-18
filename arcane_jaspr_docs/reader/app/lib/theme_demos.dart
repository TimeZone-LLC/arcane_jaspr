import 'dart:math' as math;
import 'dart:typed_data';

import 'package:arcane_docs/demos.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';

part 'home_ascii.dart';
part 'home_controls.dart';
part 'home_minimalism.dart';

Widget? themeDemo(
  String pageId, {
  double? viewportWidth,
  double viewportHeight = 900,
}) => switch (pageId) {
  'jaspr/ascii' => _AsciiShowcase(viewportWidth, viewportHeight),
  'jaspr/minimalism' => _MinimalismShowcase(viewportWidth),
  'lexicon/features/ascii-motion' => const _LexiconMotion(),
  _ => null,
};

Widget _surface(
  BuildContext context,
  ArcaneTheme theme,
  bool dark,
  List<Widget> children, {
  bool fullBleed = false,
  Color? background,
}) => ArcaneThemeProvider(
  theme: theme,
  brightness: dark ? Brightness.dark : Brightness.light,
  highContrast: ArcaneThemeProvider.of(context)?.highContrast ?? false,
  reduceMotion: context.theme.reducedMotion,
  child: Builder(
    builder: (inner) => Card(
      fillWidth: true,
      border: false,
      backgroundColor: background ?? Color(inner.theme.colors.surface),
      padding: fullBleed ? EdgeInsets.zero : const EdgeInsets.all(16),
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

class _Laboratory extends StatefulWidget {
  final String initial;
  const _Laboratory({this.initial = 'button'});
  @override
  State<_Laboratory> createState() => _LaboratoryState();
}

class _LaboratoryState extends State<_Laboratory> {
  static final examples = {
    for (final id in componentNames)
      id
              .split('-')
              .map((word) => word[0].toUpperCase() + word.substring(1))
              .join(' '):
          id,
  };
  late String title = examples.keys.firstWhere(
    (key) => examples[key] == widget.initial,
  );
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
                child: Stack(
                  children: [
                    MinimalismOrbit(animated: moving),
                    Positioned.fill(
                      child: Container(
                        width: double.infinity,
                        height: double.infinity,
                        alignment: Alignment.center,
                        child: Container(
                          color: Color(theme.colors.background),
                          padding: const EdgeInsets.all(4),
                          child: const Text(
                            'Minimalism',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w400,
                              letterSpacing: -1.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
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
