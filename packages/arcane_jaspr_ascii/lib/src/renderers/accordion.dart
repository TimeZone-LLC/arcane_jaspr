import 'package:arcane_jaspr/core/rendering/base/accordion_render_base.dart';

class AsciiAccordion extends AccordionRenderBase {
  const AsciiAccordion(super.props, {super.key});

  @override
  String get classPrefix => 'ascii';

  @override
  String get accentColorFallback => 'currentColor';

  @override
  Map<String, String> detailsStyles() => const <String, String>{};

  @override
  Map<String, String> categoryBadgeStyles(String accentColor) =>
      const <String, String>{};

  @override
  Map<String, String> chevronStyles(String accentColor) =>
      const <String, String>{};

  @override
  String get contentBorderTop => 'none';
}
