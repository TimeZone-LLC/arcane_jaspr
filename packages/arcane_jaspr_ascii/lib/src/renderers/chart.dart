import 'dart:math' as math;
import 'package:arcane_jaspr_ascii/src/signals.dart';
import 'package:arcane_jaspr/core/props/chart_props.dart';
import 'package:arcane_jaspr_ascii/src/art.dart';
import 'package:arcane_jaspr_ascii/src/renderers/progress.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';

class AsciiChart extends StatelessComponent {
  final ChartProps props;
  const AsciiChart(this.props, {super.key});

  @override
  Component build(BuildContext context) {
    final points = props.points;
    // Keep zero in the plotting range, even for a single-sided series.
    final low = points.fold<num>(0, (v, p) => math.min(v, p.value));
    final high = points.fold<num>(0, (v, p) => math.max(v, p.value));
    final magnitude = math.max(-low, high);
    final values = [
      for (final p in points)
        high == low ? 0.0 : (p.value - low) / (high - low),
    ];
    return dom.div(classes: 'ascii-chart', [
      if (props.title != null) dom.strong([Component.text(props.title!)]),
      if (props.description != null)
        dom.p([Component.text(props.description!)]),
      if (points.length > 1) AsciiArt(asciiWaveform(values)),
      for (final p in points)
        dom.div(classes: 'arcane-chart-row', [
          dom.span(classes: 'arcane-chart-label', [Component.text(p.label)]),
          dom.span(
            classes: 'arcane-chart-track',
            attributes: decorative,
            styles: dom.Styles(raw: {'color': props.color}),
            [
              if (low < 0) Component.text(p.value < 0 ? '−' : ' '),
              Component.text(
                blockMeter(
                  magnitude == 0 ? 0 : p.value.abs() / magnitude,
                  cells: 12,
                ),
              ),
            ],
          ),
          dom.span(classes: 'arcane-chart-value', [
            Component.text('${p.value}'),
          ]),
        ]),
    ]);
  }
}
