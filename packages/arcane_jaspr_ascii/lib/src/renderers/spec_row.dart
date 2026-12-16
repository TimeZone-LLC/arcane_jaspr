import 'package:arcane_jaspr/core/rendering/base/spec_row_render_base.dart';

class AsciiSpecRow extends SpecRowRenderBase {
  const AsciiSpecRow(super.props, {super.key});

  @override
  String get cssPrefix => 'ascii';

  @override
  String get highlightColor => 'var(--foreground)';

  @override
  String get valueFontWeight => 'var(--font-weight-semibold)';
}
