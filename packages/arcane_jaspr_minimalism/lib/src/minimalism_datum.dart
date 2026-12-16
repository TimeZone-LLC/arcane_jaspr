import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';

class MinimalismDatum extends StatelessComponent {
  final String label;
  final String? value;
  final bool animated;
  final String? classes;

  const MinimalismDatum({
    required this.label,
    this.value,
    this.animated = true,
    this.classes,
    super.key,
  });

  @override
  Component build(BuildContext context) => dom.div(
    <Component>[
      const dom.span(
        <Component>[Component.text('+')],
        classes: 'minimalism-datum-mark',
        attributes: <String, String>{'aria-hidden': 'true'},
      ),
      dom.span(<Component>[
        Component.text(label),
      ], classes: 'minimalism-datum-label'),
      const dom.span(
        <Component>[],
        classes: 'minimalism-datum-rule',
        attributes: <String, String>{'aria-hidden': 'true'},
      ),
      if (value != null)
        dom.span(<Component>[
          Component.text(value!),
        ], classes: 'minimalism-datum-value'),
      const dom.span(
        <Component>[Component.text('+')],
        classes: 'minimalism-datum-mark',
        attributes: <String, String>{'aria-hidden': 'true'},
      ),
    ],
    classes: 'minimalism-datum${classes == null ? '' : ' $classes'}',
    attributes: <String, String>{'data-animated': '$animated'},
  );
}
