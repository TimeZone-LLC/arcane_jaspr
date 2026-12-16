import 'package:arcane_jaspr/core/props/cycle_button_props.dart';
import 'package:arcane_jaspr/core/rendering/base/cycle_button_render_base.dart';

class AsciiCycleButton<T> extends CycleButtonRenderBase<T> {
  const AsciiCycleButton(super.props);

  @override
  String get classPrefix => 'ascii';

  @override
  Map<String, String> get clipStyles => const <String, String>{};

  @override
  String get indicatorColor => 'currentColor';

  @override
  Map<String, String> variantStyles(CycleButtonVariant variant) =>
      const <String, String>{};
}

class AsciiToggleButton extends ToggleButtonRenderBase {
  const AsciiToggleButton(super.props);

  @override
  String get classPrefix => 'ascii';

  @override
  Map<String, String> toggleStyles(Map<String, String> sizeStyles) =>
      const <String, String>{};
}
