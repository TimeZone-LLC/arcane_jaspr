import 'package:arcane_ui/arcane_ui.dart';

/// Logical dimensions for the original inline status labels and keycaps.
/// Custom colors and high-contrast themes keep their own palette resolution.
class LabelFace {
  final int ink, fill, border, weight, mark;
  final String font;
  final String? symbol;
  final double size,
      lineHeight,
      separatorHeight,
      x,
      y,
      stroke,
      radius,
      gap,
      diameter,
      dotStroke,
      tracking,
      shadow,
      minWidth,
      minHeight;
  final bool uppercase, bevel, bracketed;
  // Only Minimalism and Shadcn give a badge its intrinsic width even
  // when it is a direct child of a stretched column.
  final bool fitBadge;
  final ThemePalette palette;

  const LabelFace._(
    this.palette,
    this.ink,
    this.size,
    this.lineHeight, {
    this.separatorHeight = 1.6,
    this.font = 'Akzidenz-GroteskPro',
    this.fill = 0,
    this.border = 0,
    this.stroke = 0,
    this.radius = 0,
    this.x = 0,
    this.y = 0,
    this.gap = 6,
    this.weight = 400,
    this.tracking = 0,
    this.diameter = 0,
    this.dotStroke = 0,
    this.shadow = 0,
    this.uppercase = false,
    this.symbol,
    this.bevel = false,
    this.bracketed = false,
    this.minWidth = 0,
    this.fitBadge = false,
    this.minHeight = 0,
    int? mark,
  }) : mark = mark ?? ink;

  int get highlight => palette.isDark ? 0xff8e8e8e : 0xffffffff;
  int get shade => palette.isDark ? 0xff1c1c1c : 0xff808080;
  bool get monospace =>
      font == "Hack" || font == "ArcaneMono" || font == "Courier New";

  static LabelFace? badge(ArcaneTheme theme, ArcaneStatusBadge badge) {
    final p = theme.colors.roles, style = theme.controls?.buttonStyle;
    if (style == null ||
        p == null ||
        badge.size != ComponentSize.md ||
        badge.background != null ||
        badge.labelColor != null ||
        badge.borderColor != null ||
        badge.accentColor != null) {
      return null;
    }
    final status = badge.variant == BadgeVariant.status;
    final primary = badge.variant == BadgeVariant.primary;
    if (!status && !primary && badge.variant != BadgeVariant.secondary) {
      return null;
    }
    final fill = primary ? p.primary : p.secondary;
    final ink = primary ? p.primaryForeground : p.secondaryForeground;
    final tone = switch (badge.status) {
      StatusType.online || StatusType.success => p.success,
      StatusType.away || StatusType.warning => p.warning,
      StatusType.busy || StatusType.error => p.destructive,
      StatusType.offline => p.mutedForeground,
      StatusType.info => p.info,
    };
    switch (style) {
      case ButtonStyleId.ascii:
        final symbol = switch (badge.status) {
          StatusType.success => '[+]',
          StatusType.warning => '[!]',
          StatusType.error => '[×]',
          _ => '●',
        };
        return LabelFace._(
          p,
          !status
              ? (primary ? p.primary : p.foreground)
              : symbol == '●'
              ? p.foreground
              : tone,
          14,
          1.6,
          font: 'ArcaneMono',
          gap: 4.21436,
          symbol: status ? symbol : null,
          bracketed: !status,
          mark: status ? null : p.secondaryForeground,
        );
      case ButtonStyleId.minimalism:
      case ButtonStyleId.shadcn:
        return LabelFace._(
          p,
          status ? tone : ink,
          12,
          4 / 3,
          fitBadge: true,
          weight: 500,
          gap: status ? 6 : 4,
          fill: status ? Color(tone).withAlpha(26).value : fill,
          border: status ? Color(tone).withAlpha(64).value : 0,
          stroke: 1,
          radius: style == ButtonStyleId.shadcn ? 6 : 0,
          x: 8,
          y: 2,
          diameter: 6,
        );
      case ButtonStyleId.win95:
        return LabelFace._(
          p,
          p.foreground,
          16,
          1.6,
          font: p.isDark ? 'Akzidenz-GroteskPro' : 'Pixelated MS Sans Serif',
          fill: p.card,
          weight: status ? 700 : 400,
          bevel: true,
          x: 8,
          y: 1.6,
          gap: 5.6,
          diameter: 8,
        );
      case ButtonStyleId.neon:
        if (!status) return LabelFace._(p, p.foreground, 16, 1.6, gap: 0);
        return LabelFace._(
          p,
          p.isDark ? 0xff34d399 : 0xff065f46,
          12,
          1.6,
          weight: 700,
          fill: Color(p.primary).withAlpha(41).value,
          border: Color(p.primary).withAlpha(89).value,
          radius: 4,
          stroke: 1,
          x: 9.6,
          y: 3.2,
          gap: 6.4,
          diameter: 8,
          tracking: .48,
          uppercase: true,
        );
      case ButtonStyleId.neucomic:
        return LabelFace._(
          p,
          primary ? p.primaryForeground : p.foreground,
          12,
          1.4,
          weight: status ? 600 : 800,
          fill: status ? p.card : fill,
          border: p.isDark ? 0xff111315 : p.foreground,
          stroke: 2,
          radius: 1,
          x: 6,
          y: 2,
          gap: status ? 7 : 6,
          diameter: 7,
          mark: tone,
        );
      case ButtonStyleId.neubrutalism:
        return LabelFace._(
          p,
          primary ? p.primaryForeground : p.foreground,
          12,
          1.7,
          font: 'Hack',
          fill: status ? p.card : fill,
          border: p.isDark ? 0xff080808 : p.foreground,
          stroke: 2,
          x: 12,
          y: 4,
          gap: status ? 7 : 6,
          diameter: 8,
          dotStroke: 2,
          mark: tone,
          tracking: .6,
          uppercase: true,
          shadow: p.isDark ? 2 : 3,
        );
    }
  }

  static LabelFace? keycap(ArcaneTheme theme, ArcaneKbd key) {
    final p = theme.colors.roles, style = theme.controls?.buttonStyle;
    if (style == null ||
        p == null ||
        key.size != ComponentSize.md ||
        key.variant != KbdStyle.raised) {
      return null;
    }
    switch (style) {
      case ButtonStyleId.ascii:
        return LabelFace._(
          p,
          p.foreground,
          14,
          1.6,
          font: 'ArcaneMono',
          bracketed: true,
          mark: p.secondaryForeground,
        );
      case ButtonStyleId.minimalism:
      case ButtonStyleId.shadcn:
        return LabelFace._(
          p,
          p.mutedForeground,
          12,
          1,
          font: 'Hack',
          fill: p.muted,
          weight: 500,
          minWidth: 20,
          minHeight: 20,
          x: 4,
          gap: 4,
          radius: style == ButtonStyleId.shadcn ? 4 : 0,
        );
      case ButtonStyleId.win95:
        return LabelFace._(
          p,
          p.foreground,
          19.2,
          1.6,
          font: p.isDark ? 'Hack' : 'Courier New',
          fill: p.card,
          x: 6.4,
          y: 1.6,
          bevel: true,
        );
      case ButtonStyleId.neon:
        return LabelFace._(
          p,
          p.foreground,
          12.8,
          1.6,
          font: 'Hack',
          fill: p.secondary,
          border: p.border,
          stroke: 1,
          radius: 4,
          x: 6.4,
          y: 1.6,
        );
      case ButtonStyleId.neucomic:
      case ButtonStyleId.neubrutalism:
        final comic = style == ButtonStyleId.neucomic;
        return LabelFace._(
          p,
          p.foreground,
          13,
          1,
          font: 'Hack',
          weight: 600,
          fill: p.card,
          tracking: .52,
          minWidth: 26,
          separatorHeight: comic ? 1.5 : 1.7,
          border: !p.isDark
              ? p.foreground
              : comic
              ? 0xff111315
              : 0xff080808,
          radius: comic ? 3 : 0,
          stroke: comic ? 1 : 2,
          shadow: comic
              ? 0
              : p.isDark
              ? 3
              : 5,
          x: 8,
          y: 3,
        );
    }
  }
}
