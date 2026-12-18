import 'package:arcane_ui/arcane_ui.dart';

/// Panel and text metrics for the original subtle and accent alerts.
class AlertFace {
  final ButtonStyleId style;
  final ThemePalette p;
  final ArcaneAlert alert;
  const AlertFace._(this.style, this.p, this.alert);

  static AlertFace? resolve(ArcaneTheme t, ArcaneAlert alert) {
    final style = t.controls?.buttonStyle, palette = t.colors.roles;
    if (style == null ||
        palette == null ||
        alert.variant == AlertStyle.outline ||
        alert.variant == AlertStyle.solid) {
      return null;
    }
    return AlertFace._(style, palette, alert);
  }

  bool get ascii => style == ButtonStyleId.ascii;
  bool get classic => style == ButtonStyleId.win95;
  bool get neon => style == ButtonStyleId.neon;
  bool get comic => style == ButtonStyleId.neucomic;
  bool get brutal => style == ButtonStyleId.neubrutalism;
  bool get bold => comic || brutal;
  bool get simple =>
      style == ButtonStyleId.minimalism || style == ButtonStyleId.shadcn;
  bool get accent => alert.variant == AlertStyle.accent;

  int get tone => switch (alert.color) {
    ColorVariant.info => ascii ? p.primary : p.info,
    ColorVariant.success => p.success,
    ColorVariant.warning => p.warning,
    ColorVariant.destructive => p.destructive,
    ColorVariant.primary => p.primary,
    ColorVariant.secondary => p.mutedForeground,
  };
  int get fill => simple && accent ? Color(tone).withAlpha(26).value : p.card;
  int get border => comic
      ? (p.isDark ? 0xff111315 : 0xff171717)
      : brutal
      ? (p.isDark ? 0xff080808 : 0xff000000)
      : simple && !accent
      ? p.border
      : tone;
  int get titleInk => ascii
      ? tone
      : simple
      ? p.cardForeground
      : p.foreground;
  int get bodyInk => simple || neon ? p.mutedForeground : p.foreground;
  int get markInk => comic
      ? 0xff171717
      : brutal
      ? 0xff000000
      : neon
      ? p.foreground
      : tone;
  int get high => p.isDark ? 0xff8e8e8e : 0xffffffff;
  int get low => p.isDark ? 0xff1c1c1c : 0xff808080;
  int get middle => p.isDark ? 0xff646464 : 0xffdfdfdf;
  double get shadow => brutal ? (p.isDark ? 3 : 5) : 0;
  double get radius => style == ButtonStyleId.shadcn
      ? 8
      : neon
      ? 4
      : 0;
  double get stroke => ascii || classic
      ? 0
      : brutal
      ? 4
      : simple && !accent
      ? 1
      : 2;
  double get x => ascii
      ? 25.6
      : bold
      ? 18
      : 16;
  double get y => ascii
      ? 25.6
      : classic
      ? 14.4
      : simple
      ? 12
      : 16;
  double get gap => ascii ? 16 : 12;
  double get titleGap => simple
      ? 2
      : bold
      ? 4
      : 0;
  double get titleSize => simple
      ? 14
      : comic
      ? 14.4
      : 16;
  double get bodySize => simple || bold ? 14 : 16;
  double get titleHeight => simple
      ? 20 / 14
      : comic
      ? 1.4
      : brutal
      ? 1.1
      : 1.6;
  double get bodyHeight => simple
      ? 20 / 14
      : comic
      ? 1.55
      : brutal
      ? 1.5
      : 1.6;
  double get tracking => simple
      ? -.14
      : brutal
      ? -.16
      : 0;
  int get titleWeight => simple
      ? 500
      : brutal
      ? 900
      : 700;
  String get font => ascii
      ? 'ArcaneMono'
      : classic && !p.isDark
      ? 'Pixelated MS Sans Serif'
      : 'Akzidenz-GroteskPro';
  String get titleFont => brutal ? 'Space Grotesk' : font;
  double get markSize => comic
      ? 26
      : brutal
      ? 24
      : simple
      ? 16
      : 32;
  double get markTop => simple
      ? 2
      : bold
      ? 1
      : 0;
  double get markLineHeight => switch (style) {
    ButtonStyleId.neon => 1.6,
    ButtonStyleId.neucomic => 1.5,
    ButtonStyleId.neubrutalism => 1.7,
    _ => 1,
  };
  String? get symbol => alert.icon != null || simple || classic
      ? null
      : switch (alert.color) {
          ColorVariant.success => neon ? 'ok' : '✓',
          ColorVariant.destructive => '×',
          ColorVariant.warning => '!',
          _ => bold ? 'ℹ\uFE0E' : 'i',
        };

  Widget get glyph {
    if (classic &&
        alert.icon == null &&
        (alert.color == ColorVariant.success ||
            alert.color == ColorVariant.info)) {
      return alert.color == ColorVariant.success ? _success : _info;
    }
    return alert.mark!.sized(
      simple
          ? IconSize.sm
          : bold
          ? IconSize.md
          : IconSize.xl,
    );
  }

  static final _success = _classicMark(true);
  static final _info = _classicMark(false);

  // Win95 message glyphs use a stepped 16-unit disk at double scale.
  static Widget _classicMark(bool success) {
    Widget rect(double x, double y, double width, double height, int color) =>
        Positioned(
          left: x * 2,
          top: y * 2,
          width: width * 2,
          height: height * 2,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            color: Color(color),
          ),
        );
    Iterable<Widget> disk(int color, double inset) sync* {
      final scale = (16 - inset * 2) / 16;
      // Snap each edge in the glyph's own 32px grid, before the alert is
      // placed at a fractional page offset. The source SVG uses crispEdges.
      double edge(int n) => ((n * scale + inset) * 2).round() / 2;
      for (final (x, y) in const [(0, 5), (1, 3), (2, 2), (3, 1), (5, 0)]) {
        yield rect(
          edge(x),
          edge(y),
          edge(16 - x) - edge(x),
          edge(16 - y) - edge(y),
          color,
        );
      }
    }

    const white = 0xffffffff;
    // Fill the original Win95 check path at the center of each pixel row.
    // Both edges of each stroke stay aligned at the join, even on HiDPI.
    Iterable<Widget> check() sync* {
      const points = [(2, 8), (4, 6), (7, 9), (12, 3), (14, 5), (7, 13)];
      for (var row = 6; row < 26; row++) {
        final y = (row + .5) / 2;
        final intersections = <int>[];
        for (var i = 0; i < points.length; i++) {
          final (x1, y1) = points[i];
          final (x2, y2) = points[(i + 1) % points.length];
          if ((y1 > y) == (y2 > y)) continue;
          final x = x1 + (x2 - x1) * (y - y1) / (y2 - y1);
          intersections.add((2 * x).round());
        }
        intersections.sort();
        for (var i = 0; i < intersections.length; i += 2) {
          final left = intersections[i], right = intersections[i + 1];
          yield rect(left / 2, row / 2, (right - left) / 2, .5, white);
        }
      }
    }

    return SizedBox(
      width: 32,
      height: 32,
      child: Stack(
        children: [
          ...disk(0xff101010, 0),
          ...disk(success ? 0xff008040 : 0xff1242ba, 1),
          if (success)
            ...check()
          else ...[
            rect(7, 3, 2, 2, white),
            rect(6, 6, 3, 1, white),
            rect(7, 7, 2, 5, white),
            rect(6, 12, 4, 1, white),
          ],
        ],
      ),
    );
  }
}
