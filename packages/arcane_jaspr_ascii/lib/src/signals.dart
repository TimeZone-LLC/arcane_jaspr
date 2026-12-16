import 'dart:math' as math;
import 'package:arcane_jaspr_ascii/src/art.dart';
import 'package:arcane_jaspr_ascii/src/motion.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr/dom.dart' as dom;

String asciiSparkline(List<num> values) {
  if (values.isEmpty) return '';
  final low = values.fold<num>(values.first, math.min),
      range = values.fold<num>(values.first, math.max) - low;
  return [
    for (final value in values)
      '▁▂▃▄▅▆▇█'[range == 0 ? 3 : ((value - low) / range * 7).round()],
  ].join();
}

/// Plot an interpolated series at two horizontal and four vertical samples per cell.
String asciiWaveform(List<double> values, {int columns = 30, int rows = 3}) {
  if (values.isEmpty || columns < 1 || rows < 1) return '';
  final cells = List.filled(columns * rows, 0);
  int? last;
  for (int x = 0; x < columns * 2; x++) {
    final t = x * (values.length - 1) / (columns * 2 - 1);
    final left = values[t.floor()];
    final value = left + (values[t.ceil()] - left) * (t - t.floor());
    final y = ((rows * 4 - 1) * (1 - value.clamp(0, 1))).round();
    for (int r = math.min(last ?? y, y); r <= math.max(last ?? y, y); r++) {
      cells[r ~/ 4 * columns + x ~/ 2] |= const [
        1,
        2,
        4,
        64,
        8,
        16,
        32,
        128,
      ][x % 2 * 4 + r % 4];
    }
    last = y;
  }
  return [
    for (int i = 0; i < cells.length; i += columns)
      String.fromCharCodes(cells.skip(i).take(columns).map((m) => 0x2800 + m)),
  ].join('\n');
}

class AsciiRadialMeter extends StatelessComponent {
  final double value;
  final String label;
  const AsciiRadialMeter(this.value, {required this.label, super.key});
  @override
  Component build(BuildContext context) {
    final fraction = value.clamp(0, 1);
    final pct = (fraction * 100).round();
    final rows = List.generate(7, (_) => List.filled(15, ' '));
    for (int i = 0; i < 32; i++) {
      final a = i * math.pi / 16;
      rows[3 - (3 * math.cos(a)).round()][7 + (7 * math.sin(a)).round()] =
          i < 32 * fraction ? '█' : '·';
    }
    final text = '$pct%';
    rows[3].setAll(7 - text.length ~/ 2, text.split(''));
    return dom.div(
      classes: 'ascii-radial',
      attributes: {
        'role': 'meter',
        'aria-label': label,
        'aria-valuenow': '$pct',
        'aria-valuemax': '100',
        'aria-valuemin': '0',
      },
      [AsciiArt(rows.map((r) => r.join()).join('\n'))],
    );
  }
}

/// The sampler runs only when visible and motion is enabled.
class AsciiSignal extends StatefulComponent {
  final double Function(double seconds) sample;
  final String label;
  final int columns;
  final List<double> history;
  const AsciiSignal({
    required this.label,
    required this.sample,
    this.columns = 36,
    this.history = const [],
    super.key,
  }) : assert(columns > 0);
  @override
  State<AsciiSignal> createState() => _SignalState();
}

class _SignalState extends State<AsciiSignal> {
  double _seconds = 0;
  void Function()? _stop;
  late final List<double> _samples = List.generate(component.columns, (i) {
    final index = component.history.length - component.columns + i;
    return index < 0 ? 0.0 : component.history[index].clamp(0.0, 1.0);
  });
  @override
  void initState() {
    super.initState();
    _sample();
    context.binding.addPostFrameCallback(() {
      if (!mounted) return;
      _stop = AsciiMotion.watchFrames(context, (ms) {
        if (!mounted) return;
        setState(() {
          _seconds += ms * AsciiMotion.intensity / 1000;
          _sample();
        });
      }, continuous: false);
    });
  }

  void _sample() {
    _samples.add(component.sample(_seconds).clamp(0.0, 1.0));
    if (_samples.length > component.columns) {
      _samples.removeRange(0, _samples.length - component.columns);
    }
  }

  @override
  void dispose() {
    _stop?.call();
    super.dispose();
  }

  @override
  Component build(BuildContext context) => dom.div(
    classes: 'ascii-signal-plot',
    styles: dom.Styles(raw: {'--columns': '${component.columns}'}),
    [
      dom.div([
        Component.text(component.label),
        AsciiArt(asciiWaveform(_samples, columns: component.columns, rows: 5)),
        dom.span(attributes: decorative, [
          Component.text(asciiSparkline(_samples)),
        ]),
      ]),
      AsciiRadialMeter(_samples.last, label: component.label),
    ],
  );
}
