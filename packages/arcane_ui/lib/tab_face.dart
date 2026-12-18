import 'package:arcane_ui/arcane_ui.dart';

/// Tab strip metrics shared by the two rendering hosts.
class TabFace {
  final ButtonStyleId style;
  final ThemePalette palette;
  final String body, heading;
  const TabFace._(this.style, this.palette, this.body, this.heading);

  static TabFace? resolve(ArcaneTheme theme) {
    final id = theme.controls?.buttonStyle, p = theme.colors.roles;
    if (id == null || p == null) return null;
    return TabFace._(
      id,
      p,
      theme.font,
      theme.fonts?.headingOrSans ?? theme.font,
    );
  }

  bool get minimal => style == ButtonStyleId.minimalism;
  bool get modern => minimal || style == ButtonStyleId.shadcn;
  bool get classic => style == ButtonStyleId.win95;
  bool get ascii => style == ButtonStyleId.ascii;
  bool get neon => style == ButtonStyleId.neon;
  bool get comic => style == ButtonStyleId.neucomic;
  bool get brutal => style == ButtonStyleId.neubrutalism;
  bool get dark => palette.isDark;
  String get font => minimal
      ? 'Hack'
      : brutal
      ? heading
      : body;
  double get gap => classic
      ? 0
      : comic
      ? 6
      : 4;
  double get inset => classic
      ? 0
      : modern
      ? 3
      : 4;
  double get panelGap => modern
      ? 8
      : classic
      ? 0
      : neon
      ? 36
      : 20;
  double get frame => minimal || neon ? 1 : 0;
  double get frameRadius => modern && !minimal
      ? 10
      : neon
      ? 4
      : 0;
  int get frameFill => neon
      ? palette.secondary
      : modern && !minimal
      ? palette.muted
      : 0;
  double get fontSize => classic
      ? 16
      : comic
      ? 13
      : 14;
  double get lineHeight => classic
      ? (dark ? 21 : 18)
      : modern
      ? 20
      : comic
      ? 17.55
      : brutal
      ? 18
      : 22.4;
  int get weight => classic
      ? 400
      : modern
      ? 500
      : comic
      ? 800
      : brutal
      ? 700
      : 600;
  double get edge => modern
      ? 1
      : comic
      ? 2
      : brutal
      ? 3
      : 0;
  double get radius => minimal
      ? 0
      : modern
      ? 8
      : neon
      ? 4
      : 0;
  double horizontal(bool selected) => classic
      ? (selected ? 15.2 : 13.6)
      : modern
      ? 8
      : comic
      ? 15.2
      : 18;
  double height(bool selected) => classic
      ? lineHeight + (selected ? 13.76 : 8.96)
      : modern
      ? (minimal ? 27 : 29)
      : ascii || brutal
      ? 44
      : comic
      ? 42
      : 42.4;
  int ink(bool selected) {
    if (ascii && selected) return palette.accentForeground;
    if (neon && selected) return dark ? 0xff34d399 : 0xff065f46;
    if (modern && dark && !selected) return palette.mutedForeground;
    if (brutal && dark && !selected) return 0xffffffff;
    if ((neon || comic) && !selected) return palette.mutedForeground;
    if (minimal && selected) return palette.background;
    if (brutal && selected) return palette.primaryForeground;
    return palette.foreground;
  }

  int fill(bool selected) {
    if (classic) return palette.card;
    if (!selected) return brutal ? palette.card : 0;
    if (minimal) return palette.foreground;
    if (brutal) return palette.primary;
    if (comic) return dark ? 0xff383d44 : 0xffe5dfd2;
    if (neon) return palette.card;
    if (modern) return dark ? 0x0bffffff : palette.background;
    return 0;
  }

  double get shadowOffset => brutal && dark ? 1 : 2;
  int get shadow => comic ? (dark ? 0xff55534d : 0xffded5c3) : border(true);

  int border(bool selected) {
    if (brutal && selected && dark) return 0xff080808;
    if (comic && selected) return dark ? 0xff767b83 : 0xff171717;
    if (brutal) return palette.border;
    if (modern && selected && dark) return palette.input;
    return 0;
  }
}
