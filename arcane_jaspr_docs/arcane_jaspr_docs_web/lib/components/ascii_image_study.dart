import 'dart:math' as math;
import 'dart:typed_data';

import 'package:arcane_jaspr/arcane_jaspr.dart';
import 'package:arcane_jaspr/component/input/native_select.dart';
import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart';
import 'package:arcane_neon_web/components/image_input_stub.dart'
    if (dart.library.js_interop) 'package:arcane_neon_web/components/image_input_web.dart';
import 'package:arcane_neon_web/components/interactive_demo.dart';
import 'package:jaspr/dom.dart' as dom;

// A lit sphere and a tilted ring, sampled by the same converter as local files.
AsciiRaster _planet() {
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

class AsciiImageStudy extends StatefulWidget {
  const AsciiImageStudy({super.key});
  @override
  State<AsciiImageStudy> createState() => _ImageStudyState();
}

class _ImageStudyState extends State<AsciiImageStudy> {
  static const _ramps = {
    'Type': ' .:-=+*#%@',
    'Blocks': ' ░▒▓█',
    'Dots': ' ⠁⠃⠇⡇⣧⣿',
  };
  static const _colors = {
    'Palette': AsciiImageColor.palette,
    'Source': AsciiImageColor.original,
    'One ink': AsciiImageColor.single,
  };
  static final _sample = _planet();
  AsciiRaster _raster = _sample;
  bool _invert = false, _busy = false;
  String _color = 'Palette', _ramp = 'Type';
  int _columns = 96;
  String? _error;
  late AsciiPicture _picture = _convert();

  AsciiPicture _convert() => _raster.convert(
    columns: _columns,
    color: _colors[_color]!,
    ramp: _ramps[_ramp]!,
    invert: _invert,
  );

  void _update(void Function() update) => setState(() {
    update();
    _picture = _convert();
  });

  Future<void> _read(Object event) async {
    if (_busy) return;
    final result = readLocalImage(event);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final file = await result;
      if (mounted && file != null) {
        _update(() {
          _raster = file;
          _invert = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not read this image. Try a PNG, JPEG or WebP file.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _choice(
    String label,
    String value,
    Iterable<String> items,
    void Function(String) set,
  ) => ArcaneNativeSelect(
    label: label,
    fullWidth: true,
    value: value,
    options: [
      for (final name in items) ArcaneSelectOption(value: name, label: name),
    ],
    onChanged: (v) => _update(() => set(v)),
  );

  @override
  Widget build(BuildContext context) => dom.div(classes: 'ascii-image-study', [
    dom.p(classes: 'ascii-caption', const [
      Text(
        'Choose an image to turn it into text. Your file stays in this browser.',
      ),
    ]),
    dom.div(classes: 'ascii-proof-tools', [
      dom.input(
        type: dom.InputType.file,
        disabled: _busy,
        attributes: const {'accept': 'image/*', 'aria-label': 'Choose image'},
        events: {'change': _read},
      ),
      if (!identical(_raster, _sample) || _error != null)
        Button.ghost(
          label: 'Restore sample',
          disabled: _busy,
          onPressed: () => _update(() {
            _raster = _sample;
            _error = null;
            _invert = false;
          }),
        ),
    ]),
    if (_busy)
      dom.div(
        attributes: const {'role': 'status'},
        const [Text('Reading pixels…')],
      ),
    if (_error != null)
      dom.div(
        classes: 'ascii-image-error',
        attributes: const {'role': 'alert'},
        [Text(_error!)],
      ),
    AsciiImage(
      _picture,
      label: identical(_raster, _sample)
          ? 'A ringed planet drawn in characters'
          : 'Your image drawn in characters',
    ),
    dom.div(classes: 'ascii-pair', [
      _choice('Shading', _ramp, _ramps.keys, (v) => _ramp = v),
      _choice('Color', _color, _colors.keys, (v) => _color = v),
    ]),
    ArcaneSlider(
      label: 'Columns',
      value: _columns.toDouble(),
      min: 24,
      max: 144,
      step: 8,
      onChanged: (v) => _update(() => _columns = v.round()),
    ),
    dom.div(classes: 'ascii-proof-tools', [
      Text('${_picture.columns} × ${_picture.rows}'),
      Button.ghost(
        label: 'Invert',
        attributes: {'aria-pressed': '$_invert'},
        onPressed: () => _update(() => _invert = !_invert),
      ),
      DemoCopyButton(_picture.text, label: 'Copy image'),
    ]),
  ]);
}
