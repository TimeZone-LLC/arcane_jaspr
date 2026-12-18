import 'package:arcane_ui/arcane_ui.dart';

/// An accordion shares a frame between rows. A standalone disclosure
/// instead applies its variant to the entire expandable panel.
class DisclosureFace {
  final ButtonStyleId style;
  final ThemePalette colors;
  final bool accordion;
  final DisclosureVariant variant;
  const DisclosureFace(this.style, this.colors, this.accordion, this.variant);

  static DisclosureFace? resolve(
    ArcaneTheme theme,
    bool accordion,
    DisclosureVariant variant,
  ) {
    final style = theme.controls?.buttonStyle;
    final colors = theme.colors.roles;
    if (style == null || colors == null) return null;
    return DisclosureFace(style, colors, accordion, variant);
  }

  bool get ascii => style == ButtonStyleId.ascii;
  bool get classic => style == ButtonStyleId.win95;
  bool get comic => style == ButtonStyleId.neucomic;
  bool get brutal => style == ButtonStyleId.neubrutalism;
  bool get bold => comic || brutal;
  bool get neon => style == ButtonStyleId.neon;
  bool get simple =>
      style == ButtonStyleId.shadcn || style == ButtonStyleId.minimalism;
  bool get wide => accordion && (neon || ascii);
  bool get bevel => accordion && classic;
  bool get leading => accordion ? ascii : classic;
  bool get inline => ascii && !accordion;
  bool get dark => colors.isDark;
  bool get minimal => variant == DisclosureVariant.minimal;
  bool get underline => accordion && simple;
  double get gap => classic
      ? 3
      : wide
      ? 12
      : 0;
  double get iconGap => inline
      ? 0
      : classic
      ? (accordion ? 9.6 : 6.4)
      : bold
      ? 12
      : 16;
  // Standalone glyphs take their advance and line box from the active font.
  bool get intrinsicMarker => !accordion && (ascii || neon || classic);
  double get iconLineHeight => inline ? 1.6 : 1;
  // The Neon FAQ places the 16px icon on a text baseline in a 25.6px line.
  double get iconTopInset => neon && accordion ? 2 : 0;
  double get iconWidth => bold
      ? 24
      : classic && !accordion
      ? 11.2
      : ascii
      ? 9.64
      : neon && !accordion
      ? 12
      : 16;
  double get iconHeight => comic
      ? 26
      : bold
      ? 24
      : bevel
      ? 16
      : wide
      ? 25.6
      : iconWidth;
  double get iconSize => classic ? (accordion ? 14.4 : 11.2) : 16;
  double get radius => style == ButtonStyleId.shadcn ? 8 : 0;
  bool roundTopOnly(bool expanded) =>
      expanded && !accordion && !minimal && style == ButtonStyleId.shadcn;
  double get horizontal => minimal
      ? 0
      : comic
      ? 16
      : brutal
      ? 18
      : wide
      ? 20
      : classic
      ? (accordion ? 9.6 : 1.6)
      : simple && !accordion
      ? 16
      : 0;
  double get vertical => wide
      ? 18
      : comic
      ? 16
      : brutal
      ? 14
      : classic
      ? (accordion ? 6.4 : 3.2)
      : simple
      ? (accordion ? 16 : 8)
      : 0;
  int get iconInk => simple
      ? colors.mutedForeground
      : ascii && accordion
      ? colors.primary
      : colors.foreground;
  int get high => dark ? 0xff8e8e8e : 0xffffffff;
  int get low => dark ? 0xff1c1c1c : 0xff808080;
  int get edge => comic
      ? (dark ? 0xff111315 : 0xff171717)
      : brutal
      ? (dark ? 0xff080808 : 0xff000000)
      : colors.border;
  int get fill => bevel
      ? colors.card
      : variant == DisclosureVariant.filled ||
            (!accordion && simple && !minimal)
      ? colors.muted
      : 0;
  int get hoverFill => comic
      ? (dark ? 0xff2b2a2e : 0xfffff6f6)
      : brutal
      ? (dark ? 0xff33332d : 0xfff5f0e8)
      : fill;
  int get well => dark ? 0xff242424 : 0xffffffff;

  String? mark(bool expanded) {
    if (ascii) return accordion ? (expanded ? '−' : '+') : '▼';
    if (classic) return accordion ? (expanded ? '-' : '+') : '▼';
    if (neon && !accordion) return '+';
    return null;
  }

  double turns(bool expanded) => classic && !accordion
      ? (expanded ? 0 : -.25)
      : neon
      ? (!accordion && expanded ? .125 : 0)
      : ascii || classic
      ? 0
      : expanded
      ? .5
      : 0;

  Widget frame(Widget child) {
    if (minimal ||
        !bold &&
            !(neon && accordion) &&
            variant != DisclosureVariant.bordered) {
      return child;
    }
    final shadow = dark ? 2.0 : 3.0;
    return Container(
      decoration: BoxDecoration(
        color: bold || neon ? Color(colors.card) : null,
        border: Border(
          color: Color(edge),
          width: brutal
              ? 3
              : comic
              ? 2
              : 1,
        ),
        borderRadius: neon
            ? Radius.sm
            : radius > 0
            ? Radius.md
            : null,
        boxShadow: [
          if (brutal)
            BoxShadow(color: Color(edge), offsetX: shadow, offsetY: shadow),
        ],
      ),
      child: child,
    );
  }

  Widget get divider => Container(
    height: bold ? 2 : 1,
    color: Color(comic ? (dark ? 0xff50545a : 0xffd2d2d2) : edge),
  );

  // Replace inherited defaults only. Keep user-supplied typography and
  // arbitrary summary widgets intact.
  Widget typography(Widget child, {required bool summary}) {
    if (child is! Text ||
        child.role != TextRole.inline ||
        child.heading ||
        child.muted ||
        child.style != null ||
        child.size != null ||
        child.weight != null ||
        child.family != null ||
        child.color != null ||
        child.letterSpacing != null ||
        child.lineHeight != null ||
        child.fontStyle != null ||
        child.decoration != null) {
      return child;
    }
    final size = summary
        ? (comic || wide
              ? 15.0
              : accordion && simple
              ? 14.0
              : 16.0)
        : !accordion || classic
        ? 16.0
        : bold
        ? 15.0
        : 14.0;
    final height = summary
        ? (comic
              ? 1.45
              : brutal || wide
              ? 1.5
              : !accordion
              ? 1.6
              : classic
              ? 1.3
              : 20 / 14)
        : bold
        ? 1.65
        : classic
        ? 1.5
        : !accordion
        ? 1.6
        : wide
        ? 1.75
        : 20 / 14;
    return Text(
      child.data,
      key: child.key,
      textAlign: child.textAlign,
      selectable: !summary && child.selectable,
      maxLines: child.maxLines,
      whiteSpace: child.whiteSpace,
      softWrap: child.softWrap,
      overflow: child.overflow,
      transform: child.transform,
      style: TextStyle(
        color: Color(
          !summary && wide ? colors.mutedForeground : colors.foreground,
        ),
        fontSize: size,
        height: height,
        fontWeight: !summary
            ? FontWeight.normal
            : bold || classic
            ? FontWeight.bold
            : wide
            ? FontWeight.w600
            : accordion
            ? FontWeight.w500
            : FontWeight.normal,
        fontFamily: summary && wide && neon ? 'ITCAvantGardeStd' : null,
        letterSpacing: summary && wide ? .3 : 0,
      ),
    );
  }

  Widget content(Widget child, bool tree) {
    final branch = !accordion && tree && simple;
    final pad = accordion
        ? wide
              ? const EdgeInsets.all(20)
              : classic
              ? const EdgeInsets.symmetric(horizontal: 11.2, vertical: 9.6)
              : bold
              ? const EdgeInsets.fromLTRB(18, 0, 18, 18)
              : const EdgeInsets.only(bottom: 16)
        : bold
        ? EdgeInsets.fromLTRB(tree ? 24 : 18, 0, 18, 18)
        : classic
        ? EdgeInsets.fromLTRB(tree ? 20.8 : 0, 4.8, 0, 6.4)
        : simple && !minimal
        ? const EdgeInsets.all(16)
        : EdgeInsets.only(left: tree && !branch ? 24 : 0);
    final body = Container(
      color: bevel ? Color(colors.card) : null,
      padding: pad,
      margin: bevel ? const EdgeInsets.symmetric(horizontal: 1.6) : null,
      child: DisclosureContent(
        child: typography(child, summary: false),
        showTreeLines: branch,
      ),
    );
    if (bevel) {
      return Stack(
        children: [
          body,
          Positioned(
            top: 0,
            left: 1.6,
            right: 1.6,
            height: 1,
            child: Container(color: Color(low)),
          ),
          Positioned(
            top: 0,
            left: 1.6,
            bottom: 0,
            width: 1,
            child: Container(color: Color(low)),
          ),
          Positioned(
            bottom: 0,
            left: 1.6,
            right: 1.6,
            height: 1,
            child: Container(color: Color(high)),
          ),
          Positioned(
            top: 0,
            right: 1.6,
            bottom: 0,
            width: 1,
            child: Container(color: Color(high)),
          ),
        ],
      );
    }
    if (simple && !accordion && !minimal) {
      return Collection(gap: 0, children: [divider, body]);
    }
    return body;
  }
}
