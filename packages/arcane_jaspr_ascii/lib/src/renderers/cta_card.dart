import 'package:arcane_jaspr/core/rendering/base/cta_card_render_base.dart';

class AsciiCtaCard extends CtaCardRenderBase {
  const AsciiCtaCard(super.props, {super.key});

  @override
  String get cssClass => 'ascii-cta-card';
}
