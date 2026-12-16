import 'package:arcane_jaspr/core/rendering/base/kbd_render_base.dart';

class AsciiKbd extends KbdRenderBase {
  const AsciiKbd(super.props, {super.key});

  @override
  String? get kbdClasses => 'ascii-kbd';

  @override
  String get keysWrapperGap => '6px';

  @override
  Map<String, String> get styleMap => const <String, String>{};
}
