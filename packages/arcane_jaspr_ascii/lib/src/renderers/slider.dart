import 'package:arcane_jaspr/core/props/slider_props.dart';
import 'package:arcane_jaspr/core/rendering/base/slider_render_base.dart';

class AsciiSlider extends SliderRenderBase {
  const AsciiSlider(super.props, {super.key});

  @override
  String get classPrefix => 'ascii-slider';

  @override
  String get labelRowMarginBottom => '0.75rem';

  @override
  String get minMaxRowMarginTop => '0.4rem';

  @override
  int get maxStepMarkers => 24;

  @override
  Map<String, String> extraRootAttrs() => <String, String>{
    'data-state': props.disabled ? 'disabled' : 'enabled',
    'data-disabled': '${props.disabled}',
    'data-variant': props.variant.name,
    'data-size': props.size.name,
  };

  @override
  Map<String, String> thumbStateAttrs() => <String, String>{
    'data-state': props.disabled ? 'disabled' : 'active',
  };

  @override
  (String, String, String) sizeMetrics(ComponentSize size) => switch (size) {
    ComponentSize.sm => ('8px', '18px', '32px'),
    ComponentSize.md => ('10px', '20px', '36px'),
    ComponentSize.lg => ('12px', '24px', '40px'),
  };

  @override
  Map<String, String> labelTextStyles() => const <String, String>{};

  @override
  Map<String, String> valueTextStyles() => const <String, String>{};

  @override
  Map<String, String> trackStyles(String trackHeight) =>
      const <String, String>{};

  @override
  Map<String, String> trackFillStyles({
    required bool isRange,
    required double percentage,
    required double loPct,
    required double hiPct,
  }) => <String, String>{
    'width': '${isRange ? hiPct - loPct : percentage}%',
    'left': '${isRange ? loPct : 0}%',
  };

  @override
  Map<String, String> stepMarkerStyles() => const <String, String>{};

  @override
  Map<String, String> thumbStyles({
    required double leftPct,
    required String thumbSize,
    required int thumbSizeNum,
  }) => <String, String>{'left': '$leftPct%'};

  @override
  Map<String, String> minMaxLabelStyles() => const <String, String>{};
}
