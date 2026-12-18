part of '../arcane_ui_theme.dart';

/// Opt in to a stylesheet's button rules without changing custom controls.
enum ButtonStyleId {
  ascii,
  minimalism,
  win95,
  neon,
  shadcn,
  neucomic,
  neubrutalism,
}

/// Controls in the Ascii observatory use tighter spacing than page buttons.
enum AsciiAction {
  instrument,
  compactInstrument,
  step,
  compactStep,
  compactHero,
  effect,
  compactCopy,
  compactReset,
}

/// Paint metrics in logical pixels. A renderer can expand the hit region
/// independently of the face, and grow the face if the label wraps.
class ButtonFace {
  final ButtonStyleId style;
  final ButtonVariant variant;
  final String font;
  final double height,
      paddingX,
      size,
      lineHeight,
      tracking,
      radius,
      borderWidth;
  final int weight,
      ink,
      fill,
      border,
      hoverFill,
      hoverBorder,
      hoverInk,
      heldInk;
  final int shadowColor;
  final double gapCh;
  final double shadowOffset, hoverShadowOffset;

  const ButtonFace._(
    this.style,
    this.variant, {
    required this.font,
    required this.size,
    required this.weight,
    required this.height,
    required this.paddingX,
    required this.lineHeight,
    required this.ink,
    this.gapCh = .7,
    this.fill = 0,
    this.border = 0,
    this.borderWidth = 1,
    this.tracking = 0,
    this.radius = 0,
    int? hoverFill,
    int? hoverBorder,
    int? hoverInk,
    int? heldInk,
    this.shadowColor = 0,
    this.shadowOffset = 0,
    double? hoverShadowOffset,
  }) : hoverFill = hoverFill ?? fill,
       hoverBorder = hoverBorder ?? border,
       hoverInk = hoverInk ?? ink,
       heldInk = heldInk ?? hoverInk ?? ink,
       hoverShadowOffset = hoverShadowOffset ?? shadowOffset;

  bool get ghost => variant == ButtonVariant.ghost;
  bool get terminal => style == ButtonStyleId.ascii;
  bool get classic => style == ButtonStyleId.win95;
  bool get comic => style == ButtonStyleId.neucomic;
  bool get brutal => style == ButtonStyleId.neubrutalism;
  bool get shadcn => style == ButtonStyleId.shadcn;
  bool get uppercase => comic;
}

extension StylesheetButtons on ArcaneTheme {
  ButtonFace? buttonFace(
    ButtonVariant variant,
    ButtonSize size, {
    AsciiAction? asciiAction,
    bool compactMotion = false,
    bool familyTab = false,
  }) {
    final style = controls?.buttonStyle;
    final p = colors.roles;
    final primary = variant == ButtonVariant.primary;
    final secondary = variant == ButtonVariant.secondary;
    final outline = variant == ButtonVariant.outline;
    final ghost = variant == ButtonVariant.ghost;
    final classicLink =
        style == ButtonStyleId.win95 && secondary && size == ButtonSize.lg;
    // High contrast replaces the palette and deliberately bypasses the skin.
    if (style == null ||
        p == null ||
        (size != ButtonSize.md && !classicLink) ||
        !(primary || secondary || outline || ghost)) {
      return null;
    }
    final dark = p.isDark;
    final fill = ghost
        ? 0
        : primary
        ? p.primary
        : p.secondary;
    final ink = ghost
        ? p.foreground
        : primary
        ? p.primaryForeground
        : p.secondaryForeground;
    int alpha(int color, double factor) =>
        ((color >>> 24) * factor).round() << 24 | (color & 0xffffff);
    const blend = PaletteGenerator.blendColors;
    switch (style) {
      case ButtonStyleId.ascii:
        final (fontSize, inset, gap) = switch (asciiAction) {
          AsciiAction.instrument => (14.0, 5.6, .7),
          AsciiAction.compactInstrument => (14.4, 3.2, .2),
          AsciiAction.step => (16.0, 6.4, .25),
          AsciiAction.compactStep => (14.4, 3.2, .2),
          AsciiAction.effect => (14.4, 3.9, .25),
          AsciiAction.compactCopy => (14.0, 9.1, .7),
          AsciiAction.compactReset => (14.0, 3.5, .7),
          AsciiAction.compactHero => (14.4, 10.4, .45),
          null => (16.0, secondary || ghost ? 10.4 : 23.11875, .7),
        };
        return ButtonFace._(
          style,
          variant,
          font: 'ArcaneMono',
          size: fontSize,
          weight: 600,
          height: secondary || ghost ? 44 : 52,
          lineHeight: fontSize * 1.35,
          paddingX: inset,
          gapCh: gap,
          borderWidth: 0,
          ink: secondary || ghost ? p.foreground : p.primary,
          hoverInk: p.secondaryForeground,
          heldInk: p.success,
        );
      case ButtonStyleId.win95:
        return ButtonFace._(
          style,
          variant,
          font: dark ? 'Akzidenz-GroteskPro' : 'Pixelated MS Sans Serif',
          size: classicLink ? 15.2 : 16,
          weight: classicLink ? 800 : 400,
          height: classicLink ? 44 : 30,
          lineHeight: classicLink ? 15.2 : 16,
          paddingX: classicLink
              ? 16
              : primary
              ? 13.4
              : 14.4,
          borderWidth: primary ? 1 : 0,
          border: 0xff000000,
          fill: p.card,
          ink: p.foreground,
        );
      case ButtonStyleId.minimalism:
      case ButtonStyleId.shadcn:
        final minimal = style == ButtonStyleId.minimalism;
        return ButtonFace._(
          style,
          variant,
          font: minimal ? 'Hack' : 'Akzidenz-GroteskPro',
          size: 14,
          weight: 500,
          height: minimal && familyTab ? 44 : 36,
          lineHeight: 20,
          paddingX: minimal && compactMotion ? 8 : 16,
          tracking: minimal ? -.21 : 0,
          radius: minimal ? 0 : 8,
          fill: outline ? (dark ? alpha(p.input, .3) : p.background) : fill,
          ink: outline ? p.foreground : ink,
          border: outline ? p.input : 0,
          hoverFill: ghost
              ? (dark ? alpha(p.accent, .5) : p.accent)
              : outline
              ? (dark ? alpha(p.input, .5) : p.accent)
              : alpha(fill, primary ? .9 : .8),
          hoverInk: ghost || (outline && !dark) ? p.accentForeground : null,
        );
      case ButtonStyleId.neon:
        final accentInk = dark ? 0xff34d399 : 0xff065f46;
        return ButtonFace._(
          style,
          variant,
          font: 'Akzidenz-GroteskPro',
          size: 14,
          weight: 600,
          height: 40,
          lineHeight: 17.5,
          paddingX: 12,
          radius: 4,
          fill: outline ? 0 : fill,
          ink: outline ? accentInk : ink,
          hoverInk: ghost ? accentInk : null,
          border: outline
              ? blend(p.primary, p.border, .55)
              : secondary
              ? p.border
              : 0,
          hoverBorder: ghost ? 0 : blend(p.primary, p.border, .68),
          hoverFill: outline || ghost ? alpha(p.primary, .12) : null,
        );
      case ButtonStyleId.neucomic:
        return ButtonFace._(
          style,
          variant,
          font: 'Akzidenz-GroteskPro',
          size: 13,
          weight: 800,
          height: primary ? 43.55 : 42,
          lineHeight: 17.55,
          paddingX: 17.6,
          tracking: .585,
          borderWidth: primary ? 3 : 2,
          border: ghost
              ? 0
              : dark
              ? 0xff767b83
              : 0xff171717,
          fill: ghost
              ? 0
              : primary
              ? p.primary
              : dark
              ? p.card
              : blend(p.card, 0xffd7c7a4, .92),
          ink: primary ? p.primaryForeground : p.foreground,
          hoverFill: primary ? null : p.muted,
          shadowColor: dark ? 0xff111315 : 0xff171717,
          shadowOffset: primary ? (dark ? 2 : 3) : 0,
        );
      case ButtonStyleId.neubrutalism:
        final edge = dark ? 0xff080808 : 0xff000000;
        return ButtonFace._(
          style,
          variant,
          font: 'Space Grotesk',
          size: 16,
          weight: 700,
          height: ghost ? 51.2 : 57.2,
          lineHeight: 27.2,
          paddingX: 24,
          borderWidth: ghost ? 0 : 3,
          border: primary ? edge : p.border,
          fill: outline ? p.card : fill,
          ink: outline ? p.foreground : ink,
          hoverFill: outline || ghost ? p.primary : null,
          hoverInk: outline || ghost ? p.primaryForeground : null,
          hoverBorder: outline ? edge : null,
          shadowColor: edge,
          shadowOffset: ghost
              ? 0
              : dark
              ? 3
              : 5,
          hoverShadowOffset: ghost
              ? 0
              : dark
              ? 4
              : 8,
        );
    }
  }
}
