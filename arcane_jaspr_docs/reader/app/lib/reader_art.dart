import 'package:arcane_ui/arcane_ui.dart';

/// Decorative editor windows. Catalogue icons without labels are hidden
/// from assistive technology and keep their size at larger text scales.
Widget readerArt(ArcaneTheme theme) {
  final p = theme.colors;
  final style = theme.surfaceStyle;
  final classic = style == SurfaceStyle.classic;
  final terminal = style == SurfaceStyle.terminal;
  final bold = style == SurfaceStyle.bold;
  final comic = bold && theme.radius > 10;
  final square = classic || terminal || (bold && !comic);
  final accent = Color(p.accent);
  final ink = Color(p.ink);
  final surface = Color(p.surface);
  final onAccent = Color(p.onAccent);
  Color mix(int color, double weight) =>
      Color(PaletteGenerator.blendColors(color, p.surface, weight));
  final stroke = switch (style) {
    SurfaceStyle.terminal || SurfaceStyle.glow => accent,
    SurfaceStyle.bold || SurfaceStyle.classic => ink,
    _ => mix(p.ink, .42),
  };
  final radius = square ? Radius.none : Radius.md;
  final line = square ? Radius.none : Radius.xs;

  Widget rect(
    double x,
    double y,
    double w,
    double h,
    Color fill, {
    Radius corners = Radius.none,
    Border? edge,
    BoxShadow? shadow,
  }) => Positioned(
    left: x,
    top: y,
    child: Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: corners,
        border: edge,
        boxShadow: shadow == null ? null : [shadow],
      ),
    ),
  );

  Widget mark(double x, double y, IconData icon, IconSize size, Color color) =>
      Positioned(
        left: x,
        top: y,
        child: Icon.catalogue(icon, size: size, tint: color),
      );

  Iterable<Widget> editor(double x, double y, {bool front = false}) sync* {
    final fill = front ? surface : mix(p.accent, .12);
    final weight = bold ? 3.0 : 1.0;
    final edge = Border.all(color: stroke, width: weight);
    final shadow = switch (style) {
      SurfaceStyle.bold => BoxShadow(color: ink, offsetX: 5, offsetY: 5),
      SurfaceStyle.glow => BoxShadow(
        color: accent.withAlpha(94),
        blurRadius: 11,
      ),
      SurfaceStyle.classic ||
      SurfaceStyle.terminal ||
      SurfaceStyle.plain => null,
      _ => BoxShadow(color: ink.withAlpha(28), offsetY: 4, blurRadius: 7),
    };
    yield rect(
      x,
      y,
      144,
      96,
      fill,
      corners: radius,
      edge: edge,
      shadow: shadow,
    );
    if (classic) {
      // Raised frame, title strip and two beveled caption buttons.
      final light = p.ink == 0xffffffff ? ink : onAccent;
      final shade = Color(p.muted);
      yield rect(x + 1, y + 1, 141, 2, light);
      yield rect(x + 1, y + 1, 2, 92, light);
      yield rect(x + 141, y + 2, 2, 93, shade);
      yield rect(x + 2, y + 93, 140, 2, shade);
      yield rect(x + 5, y + 5, 134, 17, front ? accent : shade);
      yield rect(x + 10, y + 10, 7, 7, onAccent);
      yield rect(x + 21, y + 12, 45, 3, onAccent);
      for (final dx in [111.0, 125.0]) {
        yield rect(x + dx, y + 8, 11, 11, surface, edge: edge);
        yield rect(x + dx + 1, y + 9, 8, 1, light);
      }
      yield rect(x + 114, y + 15, 5, 1, ink);
      yield rect(x + 128, y + 11, 5, 5, surface, edge: edge);
    } else if (terminal) {
      yield mark(x + 5, y + 4, ArcaneIcon.terminal, IconSize.sm, accent);
      yield rect(x + 24, y + 10, 56, 3, accent.withAlpha(145));
      yield rect(x + 84, y + 7, 6, 9, accent);
      yield rect(x, y + 22, 144, 1, accent);
    } else {
      for (var i = 0; i < 3; i++) {
        yield rect(
          x + 10 + i * 11,
          y + 8,
          7,
          7,
          bold ? accent : accent.withAlpha(235 - i * 60),
          corners: line,
          edge: bold ? Border.all(color: ink) : null,
        );
      }
      yield rect(x + 52, y + 10, 51, 3, mix(p.ink, .25), corners: line);
      yield rect(x, y + 21, 144, weight, stroke);
    }
  }

  return SizedBox(
    width: 220,
    height: 152,
    child: Stack(
      children: [
        ...editor(63, 10),
        for (var i = 0; i < 5; i++)
          rect(
            120,
            42 + i * 11,
            i.isEven ? 74 : 61,
            4,
            i.isEven ? mix(p.ink, .44) : accent,
            corners: line,
          ),
        ...editor(15, 44, front: true),
        rect(
          28,
          81,
          44,
          44,
          terminal ? surface : accent,
          corners: radius,
          edge: terminal || bold
              ? Border.all(color: stroke, width: bold ? 2 : 1)
              : null,
        ),
        mark(
          34,
          87,
          ArcaneIcon.codeXml,
          IconSize.xl,
          terminal ? accent : onAccent,
        ),
        for (final (x, y, width, color) in [
          (84.0, 82.0, 16.0, ink),
          (104.0, 82.0, 34.0, accent),
          (93.0, 92.0, 28.0, mix(p.ink, .55)),
          (125.0, 92.0, 19.0, ink),
          (93.0, 102.0, 42.0, accent),
          (93.0, 112.0, 15.0, ink),
          (112.0, 112.0, 28.0, mix(p.ink, .55)),
          (84.0, 122.0, 19.0, ink),
        ])
          rect(x, y, width, terminal ? 3 : 4, color, corners: line),
        if (terminal) rect(107, 119, 6, 9, accent),
        if (classic)
          mark(174, 110, ArcaneIcon.mousePointer2, IconSize.xl, onAccent)
        else if (terminal)
          for (var i = 0; i < 3; i++)
            rect(176 + i * 9, 120, 6, 9, accent.withAlpha(235 - i * 65))
        else ...[
          mark(
            24,
            10,
            comic ? ArcaneIcon.zap : ArcaneIcon.asterisk,
            IconSize.lg,
            stroke,
          ),
          mark(
            176,
            113,
            bold ? ArcaneIcon.star : ArcaneIcon.plus,
            IconSize.lg,
            accent,
          ),
        ],
      ],
    ),
  );
}
