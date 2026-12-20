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
part 'home_modern.dart';
part 'home_print.dart';
part 'home_win95.dart';

typedef AsciiPlayback = ({bool paused, VoidCallback toggle});

Widget? themeDemo(
  String pageId, {
  AsciiPlayback? asciiPlayback,
  double? viewportWidth,
  double viewportHeight = 900,
}) => switch (pageId) {
  'jaspr/ascii' => _AsciiShowcase(viewportWidth, viewportHeight, asciiPlayback),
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
  final Widget? motion;
  const _Laboratory({this.initial = 'button', this.viewportWidth, this.motion});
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
                labelMetrics: width <= 720
                    ? (size: 14.0, lineHeight: 21.7, gap: 4.0)
                    : _studyLabel,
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
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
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
            ?widget.motion,
          ],
        ),
      if (widget.viewportWidth case final width?)
        showcaseDemo(
          component,
          viewportWidth: width,
          key: Key('$component-$revision'),
        )
      else
        Container(
          key: Key('$component-$revision'),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 20),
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
        labelMetrics: _studyLabel,
        options: ramps.keys.toList(),
        value: shading,
        onChanged: (value) => setState(() => shading = value),
      ),
      ArcaneSelect.strings(
        label: 'Color',
        labelMetrics: _studyLabel,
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
              labelHeight: 1.55,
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
              _asciiCopy(
                'Copy image',
                _copy(this, 'image', () => picture.text).onPressed,
                compact: compact,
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
    final caption = TextStyle(
      fontFamily: theme.fonts?.mono,
      fontSize: 12,
      height: 1.6,
    );
    Button action(
      String label,
      VoidCallback onPressed, {
      required bool disabled,
      bool? pressed,
    }) => Button.ghost(
      label: label,
      pressed: pressed,
      disabled: disabled,
      onPressed: onPressed,
    );
    final rule = Container(
      height: 1,
      color: Color(originalChrome(theme).tokens.border),
    );
    return Collection(
      gap: 0,
      children: [
        Collection(
          key: Key('entrance-$replay'),
          gap: 0,
          children: [
            MinimalismDatum(
              label: 'Motion specimen',
              value: 'Minimalism',
              animated: moving,
            ),
            LayoutBuilder(
              builder: (_, bounds) => _composition(bounds, moving, caption),
            ),
          ],
        ),
        rule,
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              action(
                moving ? 'Pause motion' : 'Resume motion',
                () => setState(() => paused = !paused),
                disabled: theme.reducedMotion,
                pressed: !moving,
              ),
              action(
                'Replay entrance',
                () => setState(() => replay++),
                disabled: !moving,
              ),
              Text(
                moving ? 'Motion enabled' : 'Motion paused',
                muted: true,
                style: caption,
              ),
            ],
          ),
        ),
        rule,
        const SizedBox(height: 12),
        Text(
          'Your system’s reduced-motion preference takes priority.',
          muted: true,
          style: caption,
        ),
      ],
    );
  }

  Widget _composition(BoxConstraints bounds, bool moving, TextStyle caption) {
    final scale = math.max(1.0, bounds.textScale);
    final width = bounds.maxWidth / scale;
    final wide = width >= 608;
    final titleSize = (width * .07).clamp(40.0, 68.0);
    final labelSize = (width * .06).clamp(20.0, 40.0);
    // The original balances its title over two lines. A 4.5em measure
    // keeps “the words.” together on both hosts without a hard line break.
    final copy = Collection(
      gap: 20,
      children: [
        MinimalismReveal(
          animated: moving,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              constraints: BoxConstraints(maxWidth: 4.5 * titleSize * scale),
              child: Text(
                'Space for the words.',
                heading: true,
                role: TextRole.section,
                style: TextStyle(
                  fontSize: titleSize,
                  fontWeight: FontWeight.w400,
                  height: 1.02,
                  letterSpacing: -.055 * titleSize,
                ),
              ),
            ),
          ),
        ),
        MinimalismReveal(
          animated: moving,
          delay: const Duration(milliseconds: 100),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              constraints: BoxConstraints(maxWidth: 31 * .63 * 16 * scale),
              child: const Text(
                'Open space, fine lines, and a quiet orbit. Labels resolve once; the page stays readable.',
                muted: true,
                style: TextStyle(fontSize: 16, height: 1.65),
              ),
            ),
          ),
        ),
        MinimalismText(
          'Paper / ink / motion',
          style: caption,
          motion: moving
              ? MinimalismTextMotion.decode
              : MinimalismTextMotion.none,
          duration: const Duration(milliseconds: 850),
        ),
      ],
    );
    final orbit = Center(
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(maxWidth: 368 * scale),
        child: Stack(
          children: [
            MinimalismOrbit(animated: moving),
            Positioned.fill(
              child: Container(
                width: double.infinity,
                height: double.infinity,
                alignment: Alignment.center,
                child: Container(
                  color: Color(context.theme.colors.background),
                  padding: const EdgeInsets.all(4),
                  child: Text(
                    'Minimalism',
                    style: TextStyle(
                      fontSize: labelSize,
                      fontWeight: FontWeight.w400,
                      height: 1.6,
                      letterSpacing: -.06 * labelSize,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(top: wide ? 48 : 32, bottom: wide ? 32 : 16),
      child: wide
          ? Row(
              spacing: 32,
              children: [
                Expanded(child: copy),
                Expanded(child: orbit),
              ],
            )
          : Collection(gap: 24, children: [copy, orbit]),
    );
  }
}
