import 'package:jaspr/jaspr.dart';
import 'package:arcane_jaspr_ascii/src/art.dart';

import 'package:arcane_jaspr/core/props/button_props.dart';
import 'package:arcane_jaspr/core/rendering/base/button_render_base.dart';

class AsciiButton extends ButtonRenderBase {
  const AsciiButton(super.props, {super.key});

  @override
  Component? get ornament => switch (props.variant) {
    ButtonVariant.ghost ||
    ButtonVariant.link ||
    ButtonVariant.secondary => null,
    _ => const AsciiEdges(),
  };

  @override
  String get cssClass => 'ascii-button';

  @override
  Map<String, String> baseStyles(bool isDisabled) => const <String, String>{};

  @override
  Map<String, String> variantStyles(ButtonVariant variant) =>
      const <String, String>{};

  @override
  Map<String, String> sizeStyles(ButtonSize size) => const <String, String>{};
}
