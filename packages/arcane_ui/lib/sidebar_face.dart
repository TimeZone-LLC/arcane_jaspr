import 'package:arcane_ui/arcane_ui.dart';

/// The sidebar owns its header, navigation list, and footer geometry.
/// Other navigation landmarks (including a table of contents) are unaffected.
class SidebarFace {
  final ButtonStyleId style;
  final ThemePalette colors;
  const SidebarFace(this.style, this.colors);

  static SidebarFace? resolve(ArcaneTheme theme) {
    final id = theme.controls?.buttonStyle;
    final palette = theme.colors.roles;
    return id == null || palette == null ? null : SidebarFace(id, palette);
  }

  bool get dark => colors.isDark;
  bool get classic => style == ButtonStyleId.win95;
  bool get neon => style == ButtonStyleId.neon;
  bool get ascii => style == ButtonStyleId.ascii;
  bool get comic => style == ButtonStyleId.neucomic;
  bool get brutal => style == ButtonStyleId.neubrutalism;
  bool get bold => comic || brutal;
  bool get shadcn => style == ButtonStyleId.shadcn;
  bool get simple => shadcn || style == ButtonStyleId.minimalism;
  int get edge => comic
      ? (dark ? 0xff111315 : 0xff171717)
      : brutal
      ? (dark ? 0xff080808 : 0xff000000)
      : shadcn
      ? (dark ? 0xff262626 : 0xffe5e5e5)
      : colors.border;
  int get ink => shadcn ? (dark ? 0xfffafafa : 0xff0a0a0a) : colors.foreground;
  int get background => switch (style) {
    ButtonStyleId.ascii => 0,
    ButtonStyleId.minimalism => dark ? 0xff101014 : 0xfff2f1ee,
    ButtonStyleId.shadcn => dark ? 0xff171717 : 0xfffafafa,
    ButtonStyleId.neucomic when !dark => 0xfffcfbf8,
    _ => colors.card,
  };
  int get high => dark ? 0xff8e8e8e : 0xffffffff;
  int get low => dark ? 0xff1c1c1c : 0xff808080;
  double get gap => classic
      ? 1
      : neon
      ? 6
      : bold
      ? 12
      : 8;
  String get font => ascii
      ? 'ArcaneMono'
      : classic && !dark
      ? 'Pixelated MS Sans Serif'
      : 'Akzidenz-GroteskPro';

  Widget _label(Widget child, {required bool header}) {
    if (child is! Text ||
        child.style != null ||
        child.role != TextRole.inline ||
        child.size != null ||
        child.family != null ||
        child.heading ||
        child.muted ||
        child.color != null ||
        child.weight != null) {
      return child;
    }
    return Text(
      child.data,
      key: child.key,
      textAlign: child.textAlign,
      selectable: child.selectable,
      softWrap: child.softWrap,
      maxLines: child.maxLines,
      overflow: child.overflow,
      transform: child.transform,
      decoration: child.decoration,
      fontStyle: child.fontStyle,
      whiteSpace: child.whiteSpace,
      letterSpacing: child.letterSpacing,
      style: TextStyle(
        color: Color(ink),
        fontFamily: comic && header ? 'Bangers' : font,
        fontSize: !header && bold
            ? 14
            : header && comic
            ? 27.2
            : 16,
        height:
            child.lineHeight?.scale ??
            (bold ? (header ? (comic ? 1.1 : 1.4) : (comic ? 1.5 : 1.7)) : 1.6),
        fontWeight: header && brutal ? FontWeight.w800 : FontWeight.normal,
      ),
    );
  }

  Widget _header(Widget child, bool compact) {
    final label = _label(child, header: true);
    if (classic) {
      return Container(
        margin: const EdgeInsets.only(bottom: 4),
        color: Color(low),
        padding: const EdgeInsets.only(right: 1, bottom: 1),
        child: Container(
          color: Color(high),
          padding: const EdgeInsets.only(left: 1, top: 1),
          child: Container(
            color: Color(background),
            padding: const EdgeInsets.all(3),
            child: label,
          ),
        ),
      );
    }
    final pad = compact
        ? 4.0
        : neon
        ? 10.0
        : simple
        ? 8.0
        : 16.0;
    return Container(
      alignment: bold && label is Text ? Alignment.centerLeft : null,
      margin: neon ? const EdgeInsets.only(bottom: 8) : null,
      decoration: neon
          ? BoxDecoration(
              // The panel already paints the card color. Painting it again
              // under the rounded edge alters the antialiased corner pixels.
              border: Border(color: Color(edge)),
              borderRadius: Radius.sm,
            )
          : null,
      padding: comic && !compact
          ? const EdgeInsets.symmetric(vertical: 20, horizontal: 18)
          : EdgeInsets.all(pad),
      child: label,
    );
  }

  Widget panel(ArcaneSidebar sidebar, List<Widget> items, bool compact) {
    final pad = compact
        ? 2.0
        : classic
        ? 2.0
        : simple
        ? 8.0
        : 12.0;
    final body = Collection(
      gap: 0,
      children: [
        if (sidebar.header case final header?) ...[
          _header(header, compact),
          if (simple) Container(height: 1, color: Color(edge)),
        ],
        Padding(
          padding: EdgeInsets.fromLTRB(pad, bold ? 0 : pad, pad, pad),
          child: Collection(gap: gap, children: items),
        ),
        if (sidebar.footer case final footer?)
          Container(
            alignment: bold && footer is Text ? Alignment.centerLeft : null,
            padding: compact
                ? const EdgeInsets.all(4)
                : simple
                ? const EdgeInsets.all(8)
                : bold
                ? const EdgeInsets.fromLTRB(16, 12, 16, 16)
                : const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            child: _label(footer, header: false),
          ),
      ],
    );
    if (ascii) return body;
    if (bold) {
      final offset = dark ? 3.0 : 5.0;
      return Container(
        decoration: BoxDecoration(
          color: Color(background),
          border: Border(color: Color(edge), width: brutal ? 3 : 2),
          boxShadow: [
            if (brutal)
              BoxShadow(color: Color(edge), offsetX: offset, offsetY: offset),
          ],
        ),
        child: body,
      );
    }
    final right = sidebar.rightSide;
    if (classic) {
      return Container(
        color: Color(background),
        child: Stack(
          children: [
            // The inset on the panel is behind the raised header.
            for (final (i, color) in [high, low].indexed)
              Positioned(
                top: 0,
                bottom: 0,
                width: 1,
                right: right ? null : i.toDouble(),
                left: right ? i.toDouble() : null,
                child: Container(color: Color(color)),
              ),
            body,
          ],
        ),
      );
    }
    return Container(
      color: Color(edge),
      padding: EdgeInsets.only(left: right ? 1 : 0, right: right ? 0 : 1),
      child: Container(color: Color(background), child: body),
    );
  }
}

class SidebarButton extends Button {
  final SidebarFace face;
  final bool selected, last;
  SidebarButton(
    this.face,
    Button source, {
    required this.selected,
    required this.last,
  }) : super(
         variant: source.variant,
         semanticLabel: source.semanticLabel,
         label: source.label,
         icon: source.icon,
         disabled: source.disabled,
         fullWidth: face.simple || face.bold || source.label == null,
         size: source.size,
         onPressed: source.onPressed,
         onNavigate: source.onNavigate,
       );
  bool get compact => label == null;
  bool get raised => face.classic || face.neon;
  bool get tree => face.ascii && !compact;
  String get prefix => selected
      ? '└▶'
      : last
      ? '└─'
      : '├─';
  // Only these sheets enlarge navigation rows at their mobile breakpoint.
  int? get touchBreakpoint => face.ascii
      ? 720
      : raised
      ? 900
      : null;

  double heightFor(double viewportWidth) =>
      viewportWidth <= (touchBreakpoint ?? -1) ? 44 : height;

  double get height => compact
      ? 32
      : face.classic
      ? 22
      : face.neon
      ? 31
      : face.comic
      ? 44
      : face.brutal
      ? 45
      : 32;
  double get fontSize => face.classic
      ? 16.5
      : face.neon
      ? 13
      : face.brutal
      ? 15
      : 14;
  double get line => face.classic
      ? 16 / 16.5
      : face.neon
      ? 15 / 13
      : face.simple
      ? 20 / 14
      : 1.4;
  double get gap => face.ascii
      ? 6.74
      : face.bold
      ? 9.6
      : 8;
  double get pad => compact || face.ascii
      ? 0
      : face.bold
      ? 12
      : face.simple
      ? 8
      : 10;
  double get radius => face.shadcn
      ? 6
      : face.comic
      ? 1
      : face.neon
      ? 4
      : 0;
  double get border => raised || face.bold ? 2 : 0;
  String get font => raised || face.brutal ? 'Arial' : face.font;
  int get weight => face.brutal
      ? (selected ? 950 : 800)
      : face.comic
      ? (selected ? 800 : 550)
      : selected
      ? (face.ascii ? 700 : 500)
      : 400;
  int get selectedFill => switch (face.style) {
    ButtonStyleId.ascii || ButtonStyleId.neon => 0,
    ButtonStyleId.win95 => face.dark ? 0xff254f98 : 0xff000080,
    ButtonStyleId.shadcn => face.dark ? 0xff262626 : 0xfff5f5f5,
    ButtonStyleId.minimalism => face.dark ? 0xff303037 : 0xffe3e1dc,
    ButtonStyleId.neucomic => face.dark ? 0xff383d44 : 0xffe5dfd2,
    ButtonStyleId.neubrutalism => face.colors.primary,
  };
  int get fill => selected
      ? selectedFill
      : raised
      ? (face.dark ? 0xff6b6b6b : 0xffefefef)
      : 0;
  bool get mutedLabel => face.neon && !selected;
  static const labelWeight = .78;
  int get ink => selected && face.classic
      ? 0xffffffff
      : selected && face.ascii
      ? face.colors.primary
      : selected && face.brutal
      ? face.colors.primaryForeground
      : mutedLabel
      ? PaletteGenerator.blendColors(
          face.ink,
          face.colors.mutedForeground,
          labelWeight,
        )
      : face.shadcn && selected && !face.dark
      ? 0xff171717
      : face.ink;
  int get edge => selected && face.neon
      ? 0xffeeeeee
      : raised
      ? face.ink
      : !selected
      ? 0
      : face.comic && face.dark
      ? 0xff767b83
      : face.edge;
}
