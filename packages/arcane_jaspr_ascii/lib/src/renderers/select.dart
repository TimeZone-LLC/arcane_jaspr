import 'package:arcane_jaspr/core/rendering/base/select_render_base.dart';

class AsciiSelect<T> extends SelectRenderBase<T> {
  const AsciiSelect(super.props, {super.key});

  @override
  String get classPrefix => 'ascii';

  @override
  String get surfaceIdPrefix => 'ascii-select-';

  @override
  String get requiredAsteriskColor => 'var(--foreground)';

  @override
  String get controlBorderColor => 'var(--border)';

  @override
  Map<String, String> triggerStyles(
    String height,
    String padding,
    String fontSize,
    String triggerColor,
    String borderColor,
  ) => const <String, String>{};

  @override
  Map<String, String> dropdownStyles(String maxHeight) => <String, String>{
    'max-height': maxHeight,
    'overflow-y': 'auto',
    'overscroll-behavior': 'contain',
  };

  @override
  Map<String, String> get searchWrapperStyles => const <String, String>{};

  @override
  Map<String, String> get searchInputStyles => const <String, String>{};

  @override
  Map<String, String> optionStyles(bool isSelected, bool isDisabled) =>
      const <String, String>{};

  @override
  String get anchorOffset => '0';

  @override
  String get optionsPadding => '0';

  @override
  Map<String, String> optionCheckboxStyles(bool isSelected) =>
      const <String, String>{
        'position': 'relative',
        'flex': '0 0 2ch',
        'width': '2ch',
        'height': '2ch',
      };

  @override
  String get optionCheckColor => 'var(--foreground)';

  @override
  String optionIconColor(bool isSelected) => 'var(--foreground)';
}
