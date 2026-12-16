import 'package:arcane_jaspr/core/rendering/base/context_menu_render_base.dart';

class AsciiContextMenu extends ContextMenuRenderBase {
  const AsciiContextMenu(super.props, {super.key});

  @override
  String get themePrefix => 'ascii';

  @override
  String get popoverSuffix => ' ascii-popover';

  @override
  Map<String, String> get menuStyles => const <String, String>{};

  @override
  Map<String, String> get separatorStyles => const <String, String>{};

  @override
  Map<String, String> get labelStyles => const <String, String>{};

  @override
  Map<String, String> actionStyles(bool disabled) => const <String, String>{};

  @override
  Map<String, String> selectableStyles(bool disabled) =>
      const <String, String>{};

  @override
  Map<String, String> submenuTriggerStyles(bool disabled) =>
      const <String, String>{};

  @override
  Map<String, String> get submenuStyles => const <String, String>{};

  @override
  String get labelTextColor => 'var(--foreground)';

  @override
  String get indicatorColor => 'currentColor';

  @override
  String get indicatorLeft => '6px';

  @override
  String get shortcutLetterSpacing => '0';
}
