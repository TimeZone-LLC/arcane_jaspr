import 'package:arcane_ui/src/runtime.dart';

enum IconSize {
  xs(12),
  sm(16),
  md(20),
  lg(24),
  xl(32),
  xl2(48);

  final double pixels;
  const IconSize(this.pixels);
}

/// A catalogue factory whose caller can select the glyph's size.
typedef IconData = ArcaneGlyph Function({IconSize size});

enum ButtonIconPosition { leading, trailing }

/// A decorative mark. Supply the action name on the containing control.
final class ArcaneGlyph extends Widget {
  final int codepoint;
  final String name;
  final IconSize size;
  const ArcaneGlyph(
    this.codepoint,
    this.name, {
    this.size = IconSize.md,
    super.key,
  });
  ArcaneGlyph sized(IconSize size) =>
      ArcaneGlyph(codepoint, name, size: size, key: key);
  String get character => String.fromCharCode(codepoint);
  String get description =>
      name.replaceAllMapped(RegExp('[A-Z]'), (m) => ' ${m[0]!.toLowerCase()}');
}
