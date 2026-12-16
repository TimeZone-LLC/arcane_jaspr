import 'package:arcane_jaspr/core/rendering/base/feature_card_render_base.dart';

class AsciiFeatureCard extends FeatureCardRenderBase {
  const AsciiFeatureCard(super.props, {super.key});

  @override
  String get cssClass => 'ascii-feature-card';
}

class AsciiIconCard extends IconCardRenderBase {
  const AsciiIconCard(super.props, {super.key});

  @override
  String get cssClass => 'ascii-icon-card';
}
