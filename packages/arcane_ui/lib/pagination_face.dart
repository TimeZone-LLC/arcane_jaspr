import 'package:arcane_ui/arcane_ui.dart';

/// Geometry and colors for the original numbered navigation controls.
class PaginationFace {
  final ButtonStyleId style;
  final ThemePalette palette;
  const PaginationFace(this.style, this.palette);

  static PaginationFace? resolve(ArcaneTheme theme) {
    final style = theme.controls?.buttonStyle;
    final palette = theme.colors.roles;
    return style == null || palette == null
        ? null
        : PaginationFace(style, palette);
  }

  bool get minimal => style == ButtonStyleId.minimalism;
  bool get modern => minimal || style == ButtonStyleId.shadcn;
  bool get classic => style == ButtonStyleId.win95;
  bool get ascii => style == ButtonStyleId.ascii;
  bool get neon => style == ButtonStyleId.neon;
  bool get comic => style == ButtonStyleId.neucomic;
  bool get brutal => style == ButtonStyleId.neubrutalism;
  bool get print => comic || brutal;
  bool get dark => palette.isDark;
  double get gap => classic
      ? 2
      : modern
      ? 4
      : 8;
  double get radius => style == ButtonStyleId.shadcn
      ? 8
      : comic
      ? 3
      : neon
      ? 2
      : 0;
  double get height => modern
      ? 36
      : ascii
      ? 44
      : 40;
  double get shadow => brutal ? (dark ? 2 : 3) : 0;
  int get weight => modern
      ? 500
      : classic
      ? 700
      : 600;
  double width(String label) {
    if (modern) return label == '«' || label == '»' ? 42 : 36;
    if ((brutal || neon) && (label == '←' || label == '→')) return 42;
    return 40;
  }

  ArcaneGlyph? glyph(String label) => !modern
      ? null
      : switch (label) {
          '«' => ArcaneIcon.chevronsLeft(size: IconSize.sm),
          '»' => ArcaneIcon.chevronsRight(size: IconSize.sm),
          '←' => ArcaneIcon.chevronLeft(size: IconSize.sm),
          '→' => ArcaneIcon.chevronRight(size: IconSize.sm),
          _ => null,
        };

  int ink(bool current, {bool hover = false}) {
    if (ascii && (current || hover)) return palette.secondaryForeground;
    if (print && current) return 0xff000000;
    if (modern && hover) return palette.accentForeground;
    return palette.foreground;
  }

  int fill(bool current, {bool hover = false}) {
    if (neon) {
      if (hover) return dark ? 0xff808080 : 0xffe5e5e5;
      return dark ? 0xff6b6b6b : 0xffefefef;
    }
    if (current && print) return comic ? palette.primary : palette.accent;
    if (classic || print) return palette.card;
    if (modern && hover) return palette.accent;
    if (modern && current) return palette.background;
    return 0;
  }

  double borderWidth(bool current) => brutal
      ? (current ? 3 : 2)
      : comic || modern || neon
      ? 1
      : 0;

  int edge(bool current) {
    if (comic) return dark ? 0xff111315 : 0xff171717;
    if (brutal) return dark ? 0xff080808 : 0xff000000;
    if (neon) return dark ? 0 : 0xff767676;
    return current ? palette.input : 0;
  }

  String caption(PageButton button) =>
      ascii && button.current ? '[${button.label}]' : button.label!;

  Widget get ellipsis {
    if (modern) {
      return SizedBox(
        width: 36,
        height: 36,
        child: Center(child: ArcaneIcon.ellipsis(size: IconSize.sm)),
      );
    }
    final dots = Text(
      '…',
      style: TextStyle(
        fontSize: 14,
        fontFamily: classic && !dark ? 'Pixelated MS Sans Serif' : null,
        color: Color(classic ? palette.foreground : palette.mutedForeground),
        height: comic ? 1.5 : (brutal ? 1.7 : 1.6),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      // Isolate the dots from the surrounding line height while preserving
      // their intrinsic width inside the wrapping page controls.
      child: classic ? dots : Wrap(children: [dots]),
    );
  }
}
