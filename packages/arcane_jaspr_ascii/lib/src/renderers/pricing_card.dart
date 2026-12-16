import 'package:jaspr/jaspr.dart';

import 'package:arcane_jaspr/core/props/pricing_card_props.dart';
import 'package:arcane_jaspr/core/rendering/base/pricing_card_render_base.dart';

class AsciiPricingCard extends PricingCardRenderBase {
  const AsciiPricingCard(super.props, {super.key});

  @override
  String get cssClass => 'ascii-pricing-card';
}

class AsciiPricingGrid extends PricingGridRenderBase {
  const AsciiPricingGrid(super.props, {super.key});

  @override
  String get cssClass => 'ascii-pricing-grid';

  @override
  Component tierCard(PricingCardProps props) => AsciiPricingCard(props);
}
