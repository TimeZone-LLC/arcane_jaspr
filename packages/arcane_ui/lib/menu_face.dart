import 'package:arcane_ui/arcane_ui.dart';

/// The navigation trigger and the desktop command strip have separate type
/// scales and hit areas even when both open the same menu.
class MenuFace {
  final ArcaneTheme theme;
  final bool nav;
  const MenuFace(this.theme, {this.nav = false});
  ButtonStyleId get id => theme.controls!.buttonStyle!;
  bool get classic => id == ButtonStyleId.win95;
  bool get ascii => id == ButtonStyleId.ascii;
  bool get minimal => id == ButtonStyleId.minimalism;
  bool get modern => minimal || id == ButtonStyleId.shadcn;
  bool get neon => id == ButtonStyleId.neon;
  bool get comic => id == ButtonStyleId.neucomic;
  bool get brutal => id == ButtonStyleId.neubrutalism;
  bool get bold => comic || brutal;
  String get font => nav
      ? theme.font
      : minimal
      ? 'Hack'
      : neon
      ? 'Arial'
      : brutal
      ? theme.fonts?.headingOrSans ?? theme.font
      : theme.font;
  double get size => nav
      ? 14
      : classic || ascii
      ? 16
      : neon
      ? 13.3333
      : 14;
  double get line => nav
      ? (comic
            ? 21
            : brutal
            ? 23.8
            : 22.4)
      : classic
      ? 16
      : ascii
      ? 25.6
      : comic
      ? 19.6
      : brutal
      ? 18
      : neon
      ? 15
      : 20;
  double get height => nav
      ? line + 16
      : ascii
      ? 44
      : modern
      ? 28
      : classic
      ? 22
      : neon
      ? 19
      : comic
      ? 36
      : 34;
  double get padding => nav
      ? 16
      : ascii
      ? 11.2
      : modern
      ? 8
      : classic
      ? 9
      : neon
      ? 0
      : 14;
  double get edge => !nav && (bold || neon) ? 2 : 0;
  double get radius => nav
      ? (theme.radii?.sm ?? 6)
      : id == ButtonStyleId.shadcn
      ? 6
      : comic
      ? 1
      : 0;
  double get tracking => nav
      ? 0
      : comic
      ? 0.63
      : brutal
      ? 0.84
      : 0;
  int get weight => nav || modern
      ? 500
      : comic
      ? 600
      : brutal
      ? 700
      : 400;
  String caption(String label) => !nav && bold ? label.toUpperCase() : label;
}
