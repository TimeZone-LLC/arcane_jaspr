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
  late String component = widget.initial;
  int revision = 0;

  @override
  Widget build(BuildContext context) => Collection(
    children: [
      if (widget.viewportWidth case final width?)
        Row(
          spacing: width <= 720 ? 4.8 : 16,
          crossAxisAlignment: width <= 720
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.center,
          children: [
            Expanded(
              child: ArcaneSelect(
                label: '${examples.length} examples',
                ariaLabel: 'Component',
                fullWidth: true,
                value: component,
                options: [
                  for (final id in componentNames)
                    ArcaneSelectOption(label: id, value: id),
                ],
                onChanged: (id) => setState(() => component = id),
              ),
            ),
            AsciiButton(
              variant: ButtonVariant.secondary,
              appearance: width <= 720 ? AsciiAction.compactReset : null,
              label: 'Reset',
              onPressed: () => setState(() => revision++),
            ),
          ],
        )
      else
        _row([
          _picker(
            'Component',
            examples.keys.toList()..sort(),
            examples.keys.firstWhere((name) => examples[name] == component),
            (name) => setState(() => component = examples[name]!),
          ),
          Button.outline(
            label: 'Reset',
            onPressed: () => setState(() => revision++),
          ),
        ]),
      if (widget.viewportWidth case final width?)
        showcaseDemo(
          component,
          viewportWidth: width,
          key: Key('$component-$revision'),
        )
      else
        Container(
          key: Key('$component-$revision'),
          child: componentDemo(component),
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
  // A lit sphere and a tilted ring, sampled by the same converter as local files.
  static AsciiRaster _planet() {
    const w = 420, h = 210;
    final px = Uint8List(w * h * 4);
    for (int i = 0; i < w * h; i++) {
      final x = (i % w - w / 2) / 80, y = (i ~/ w - h / 2) / 80;
      final u = .964 * x - .266 * y, v = .266 * x + .964 * y;
      final r = math.sqrt(u * u + v * v * 15);
      final z = 1 - x * x - y * y;
      final ring = r > 1.32 && r < 2.38 && (r < 1.96 || r > 2.07);
      double light;
      if (ring && (z < 0 || v > 0)) {
        light = .62 + .23 * math.sin(32 * r) + .13 * math.sin(78 * r);
      } else if (z >= 0) {
        final diffuse = math.max(0.0, .64 * math.sqrt(z) - .54 * x - .54 * y);
        light =
            .13 +
            .85 * diffuse +
            .065 * math.sin(v * 32 + math.cos(x * 5)) +
            .04 * math.cos(v * 61);
      } else {
        continue;
      }
      final l = light.clamp(.0, 1.0);
      px[i * 4] = (248 * l).round();
      px[i * 4 + 1] = (114 + 116 * l).round();
      px[i * 4 + 2] = (255 - 178 * l).round();
      px[i * 4 + 3] = 255;
    }
    return AsciiRaster(w, h, px);
  }

  static final sample = _planet();
  String? filename;
  bool invert = false;
  bool busy = false;
  String? error;
  AsciiRaster? uploaded;
  double columns = 96;
  String shading = 'Type';
  String color = 'Palette';
  static const ramps = {
    'Type': ' .:-=+*#%@',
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
        filename = file.name;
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

  Widget _tools(List<Widget> children) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 9.63281,
    runSpacing: 9.63281,
    children: children,
  );

  @override
  Widget build(BuildContext context) {
    final picture = (uploaded ?? sample).convert(
      columns: columns.toInt(),
      invert: invert,
      ramp: ramps[shading]!,
      color: colors[color]!,
    );
    final choices = [
      ArcaneSelect.strings(
        label: 'Shading',
        options: ramps.keys.toList(),
        value: shading,
        onChanged: (value) => setState(() => shading = value),
      ),
      ArcaneSelect.strings(
        label: 'Color',
        options: colors.keys.toList(),
        value: color,
        onChanged: (value) => setState(() => color = value),
      ),
    ];
    return LayoutBuilder(
      builder: (_, bounds) {
        final compact = bounds.maxWidth <= 680;
        final action = compact ? AsciiAction.compactCopy : null;
        return Collection(
          children: [
            const Text(
              'Choose an image to turn it into text. Your file stays on this device.',
              muted: true,
              style: TextStyle(fontSize: 15.04, height: 1.55),
            ),
            _tools([
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  AsciiButton(
                    appearance: action,
                    variant: ButtonVariant.ghost,
                    label: busy ? 'Reading image…' : 'Choose image',
                    disabled: busy,
                    onPressed: chooseImage,
                  ),
                  Flexible(
                    child: Text(
                      filename ?? 'No file chosen',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14.4, height: 1.55),
                    ),
                  ),
                ],
              ),
              if (uploaded != null || error != null)
                AsciiButton(
                  appearance: action,
                  variant: ButtonVariant.ghost,
                  label: 'Restore sample',
                  disabled: busy,
                  onPressed: () => setState(() {
                    uploaded = null;
                    filename = null;
                    error = null;
                    invert = false;
                  }),
                ),
            ]),
            if (error case final message?)
              Text(
                message,
                style: TextStyle(color: Color(widget.palette.coral)),
              ),
            AsciiImage(
              picture,
              showcase: true,
              palette: widget.palette,
              label: uploaded == null
                  ? 'A ringed planet drawn in characters'
                  : 'Your image drawn in characters',
            ),
            compact
                ? Collection(children: choices)
                : Row(
                    spacing: 32,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final option in choices) Expanded(child: option),
                    ],
                  ),
            ArcaneSlider(
              label: 'Columns',
              value: columns,
              min: 24,
              max: 144,
              step: 8,
              showBounds: false,
              onChanged: (v) => setState(() => columns = v),
            ),
            _tools([
              Text('${picture.columns} × ${picture.rows}'),
              AsciiButton(
                appearance: action,
                variant: ButtonVariant.ghost,
                label: 'Invert',
                pressed: invert,
                onPressed: () => setState(() => invert = !invert),
              ),
              // Reserve the original icon gap even in fonts with a narrow ▣.
              Container(
                constraints: BoxConstraints(minWidth: compact ? 153 : 172.6),
                child: AsciiButton(
                  appearance: action,
                  variant: ButtonVariant.secondary,
                  label: '▣ Copy image',
                  semanticLabel: 'Copy image',
                  onPressed: _copy(this, 'image', () => picture.text).onPressed,
                ),
              ),
            ]),
          ],
        );
      },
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
