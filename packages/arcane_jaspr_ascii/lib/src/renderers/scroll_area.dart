import 'package:arcane_jaspr/core/rendering/base/scroll_area_render_base.dart';

class AsciiScrollArea extends ScrollAreaRenderBase {
  const AsciiScrollArea(super.props, {super.key});

  @override
  String get cssPrefix => 'ascii';

  @override
  Map<String, String> scrollbarTrackStyles() => const <String, String>{};
}

class AsciiVirtualScroll<T> extends VirtualScrollRenderBase<T> {
  const AsciiVirtualScroll(super.props, {super.key});

  @override
  String get cssPrefix => 'ascii';

  @override
  Map<String, String> virtualScrollbarStyles() => const <String, String>{};
}
