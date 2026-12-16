import 'package:arcane_jaspr/core/rendering/base/menubar_render_base.dart';

class AsciiMenubar extends MenubarRenderBase {
  const AsciiMenubar(super.props, {super.key});

  @override
  String get themePrefix => 'ascii';

  @override
  String? menuAccessKey(int index) {
    final String label = props.menus[index].label;
    if (!RegExp(r'^[A-Za-z]').hasMatch(label)) return null;
    final String key = label[0].toLowerCase();
    for (int i = 0; i < index; i++) {
      if (props.menus[i].label.toLowerCase().startsWith(key)) return null;
    }
    return key;
  }

  @override
  Map<String, String> get rootStyles => const <String, String>{};

  @override
  Map<String, String> triggerStyles(bool isOpen) => const <String, String>{};

  @override
  Map<String, String> get contentStyles => const <String, String>{};

  @override
  Map<String, String> get separatorStyles => const <String, String>{};

  @override
  String get itemBorderRadius => 'var(--radius-sm)';

  @override
  String get itemTransition => 'none';

  @override
  String get indicatorColor => 'var(--foreground)';
}
