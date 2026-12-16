import 'package:arcane_jaspr/core/rendering/base/pagination_render_base.dart';

class AsciiPagination extends PaginationRenderBase {
  const AsciiPagination(super.props, {super.key});

  @override
  String get themePrefix => 'ascii';

  @override
  Map<String, String> buttonStyleVariant(bool isActive) =>
      const <String, String>{};
}
