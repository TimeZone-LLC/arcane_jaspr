import 'dart:math' as math;
import 'dart:typed_data';

import 'package:arcane_docs/article.dart' show showcaseDemo;
import 'package:arcane_docs/demos.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:image/image.dart' as image;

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
  final double? viewportWidth;
  const _Laboratory({this.initial = 'button', this.viewportWidth});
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
      if (widget.viewportWidth case final width?)
        showcaseDemo(
          examples[title]!,
          viewportWidth: width,
          key: Key('$title-$revision'),
        )
      else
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
  bool busy = false;
  String? error;
  AsciiRaster? uploaded;
  double columns = 40;
  String shading = 'Classic';
  String color = 'Palette';
  static const ramps = {
    'Classic': ' .:-=+*#%@',
    'Blocks': ' ░▒▓█',
    'Dots': ' ⠁⠃⠇⡇⣧⣿',
  };
  static const colors = {
    'Palette': AsciiImageColor.palette,
    'Source': AsciiImageColor.original,
    'One ink': AsciiImageColor.single,
  };

  Future<void> chooseImage() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await context.services.call(Operation.pick, null);
      if (!mounted || result.status == ServiceStatus.cancelled) return;
      final file = result.value;
      if (file == null) {
        setState(() => error = 'Could not open the file picker.');
        return;
      }
      final raster = await readStudyImage(file);
      if (!mounted) return;
      setState(() {
        uploaded = raster;
        invert = false;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Choose a readable PNG, JPEG or WebP up to 16 MB and 16 megapixels.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final picture = (uploaded ?? horizon).convert(
      columns: columns.toInt(),
      invert: invert,
      ramp: ramps[shading]!,
      color: colors[color]!,
    );
    return Collection(
      children: [
        const Text(
          'Turn a local image into text. Your file stays on this device.',
        ),
        _row([
          Button.secondary(
            label: busy ? 'Reading image…' : 'Choose image',
            disabled: busy,
            onPressed: chooseImage,
          ),
          if (uploaded != null || error != null)
            Button.ghost(
              label: 'Restore sample',
              disabled: busy,
              onPressed: () => setState(() {
                uploaded = null;
                error = null;
                invert = false;
              }),
            ),
        ]),
        if (error case final message?) Text(message),
        AsciiImage(
          picture,
          palette: widget.palette,
          label: uploaded == null
              ? 'Sunset behind two mountain ridges'
              : 'Your image drawn in characters',
        ),
        _row([
          _picker(
            'Shading',
            ramps.keys.toList(),
            shading,
            (s) => setState(() => shading = s),
          ),
          _picker(
            'Color',
            colors.keys.toList(),
            color,
            (value) => setState(() => color = value),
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
          Text('${picture.columns} × ${picture.rows}'),
          _copy(this, 'image', () => picture.text),
        ]),
      ],
    );
  }
}

/// Decode only the first frame and retain a small RGBA raster for edits.
Future<AsciiRaster> readStudyImage(SharedFile file) async {
  const maxPixels = 16000000;
  final bytes = await file.bytes(limit: 16 * 1024 * 1024);
  final decoder = <image.Decoder>[
    image.PngDecoder(maxPixels: maxPixels),
    image.JpegDecoder(maxPixels: maxPixels),
    image.WebPDecoder()..maxPixels = maxPixels,
  ].where((d) => d.isValidFile(bytes)).firstOrNull;
  final decoded = decoder?.decode(bytes, frame: 0);
  if (decoded == null) throw const FormatException('Unreadable image');
  final oriented = (decoded.exif.imageIfd.orientation ?? 1) == 1
      ? decoded
      : image.bakeOrientation(decoded);
  final scale = 640 / math.max(oriented.width, oriented.height);
  final preview = scale >= 1
      ? oriented
      : image.copyResize(
          oriented,
          width: math.max(1, (oriented.width * scale).round()),
          height: math.max(1, (oriented.height * scale).round()),
          interpolation: image.Interpolation.linear,
        );
  final rgba = preview.convert(format: image.Format.uint8, numChannels: 4);
  return AsciiRaster(rgba.width, rgba.height, rgba.getBytes());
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
