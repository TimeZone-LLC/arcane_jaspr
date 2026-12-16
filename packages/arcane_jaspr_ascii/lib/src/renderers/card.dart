import 'package:jaspr/jaspr.dart';
import 'package:arcane_jaspr_ascii/src/art.dart';

import 'package:arcane_jaspr/core/props/card_props.dart';
import 'package:arcane_jaspr/core/rendering/base/card_render_base.dart';

class AsciiCard extends CardRenderBase {
  const AsciiCard(super.props, {super.key});

  @override
  Component get ornament => const AsciiEdges();

  @override
  String get cssClass => 'ascii-card';

  @override
  Map<String, String> baseStyles(CardProps props) => {
    'padding': ?props.padding?.padding,
    if (props.fillWidth) 'width': '100%',
    'background-color': ?props.backgroundColor,
  };

  @override
  Map<String, String> variantStyles(CardProps props) =>
      const <String, String>{};
}
