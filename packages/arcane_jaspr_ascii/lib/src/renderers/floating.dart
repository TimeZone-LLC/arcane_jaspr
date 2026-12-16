import 'package:arcane_jaspr/core/rendering/base/floating_render_base.dart';

class AsciiFloating extends FloatingRenderBase {
  const AsciiFloating(super.props, {super.key});

  @override
  String get containerClass => 'ascii-floating-container';

  @override
  String floatingContentClasses(bool hasRichContent) => hasRichContent
      ? 'ascii-floating-content ascii-popover'
      : 'ascii-floating-content ascii-tooltip';

  @override
  Map<String, String> floatingContentStyles({
    required String positionProp,
    required String positionValue,
    required Map<String, String> alignment,
    required bool hasRichContent,
    required double? maxWidth,
  }) => const <String, String>{};

  @override
  String get arrowClass => 'ascii-floating-arrow';

  @override
  Map<String, String> arrowStyles(Map<String, String> arrowPositionStyles) =>
      const <String, String>{};

  static int _autoCounter = 0;

  @override
  String generateAutoId() {
    _autoCounter++;
    return 'ascii-floating-$_autoCounter';
  }
}
