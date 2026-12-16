import 'package:arcane_jaspr/core/props/progress_props.dart';
import 'package:arcane_jaspr_ascii/src/art.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';

String blockMeter(num ratio, {int cells = 16}) {
  final eighths = (ratio.clamp(0, 1) * cells * 8).round();
  final whole = eighths ~/ 8;
  final part = eighths % 8;
  return '█' * whole +
      (part == 0 ? '' : ' ▏▎▍▌▋▊▉'[part]) +
      '░' * (cells - whole - (part == 0 ? 0 : 1));
}

Map<String, String> _meter(double? value) => {
  'role': 'progressbar',
  'aria-label': 'Progress',
  'aria-valuemin': '0',
  'aria-valuemax': '100',
  if (value != null) 'aria-valuenow': '${(100 * value.clamp(0, 1)).round()}',
};

class AsciiProgress extends StatelessComponent {
  final ProgressProps props;
  const AsciiProgress(this.props, {super.key});
  @override
  Component build(BuildContext context) => dom.div(
    classes: 'ascii-progress',
    attributes: {
      ..._meter(props.indeterminate ? null : props.value),
      'data-variant': props.variant.name,
    },
    styles: dom.Styles(
      raw: {
        'color': ?props.indicatorColor,
        ...?props.decoration?.universalStyles(),
        ...?props.styles?.toMap(),
      },
    ),
    [
      dom.span(
        classes: props.indeterminate ? 'ascii-progress-stream' : 'ascii-blocks',
        attributes: decorative,
        [
          Component.text(
            props.indeterminate
                ? '[                ]'
                : '[${blockMeter(props.value)}]',
          ),
        ],
      ),
      if (props.showValue && !props.indeterminate)
        Component.text(' ${(props.value.clamp(0, 1) * 100).round()}%'),
    ],
  );
}

class AsciiCircularProgress extends StatelessComponent {
  final CircularProgressProps props;
  const AsciiCircularProgress(this.props, {super.key});
  @override
  Component build(BuildContext context) => dom.div(
    classes: 'ascii-circular-progress',
    attributes: {..._meter(props.value), 'aria-label': ?props.label},
    styles: dom.Styles(
      raw: {
        'color': ?props.fillColor,
        ...?props.decoration?.universalStyles(),
        ...?props.styles?.toMap(),
      },
    ),
    [
      dom.span(attributes: decorative, [
        Component.text('○◔◑◕●'[(props.value.clamp(0, 1) * 4).round()]),
      ]),
      if (props.showPercentage)
        Component.text(' ${(props.value.clamp(0, 1) * 100).round()}%'),
      if (props.label != null) Component.text(' ${props.label}'),
    ],
  );
}

class AsciiLoadingSpinner extends StatelessComponent {
  final LoadingSpinnerProps props;
  const AsciiLoadingSpinner(this.props, {super.key});
  @override
  Component build(BuildContext context) => dom.span(
    classes: 'ascii-loading-spinner',
    attributes: const {'role': 'status', 'aria-label': 'Loading'},
    styles: dom.Styles(
      raw: {
        'font-size': ?props.size,
        'color': ?props.color,
        ...?props.decoration?.universalStyles(),
        ...?props.styles?.toMap(),
      },
    ),
    [],
  );
}
