import 'dart:math' as math;

/// Minimal color input for theme generation.
///
/// Only define the essential colors that can't be derived.
/// Everything else (foregrounds, containers, hovers, RGB values)
/// is computed by [PaletteGenerator].
class ThemeSeed {
  /// Primary brand color. Used for buttons, links, focus rings.
  /// Foreground is auto-calculated for WCAG contrast.
  final int primary;

  /// Background color.
  /// If null, defaults to white (light mode) or black (dark mode).
  final int? background;

  /// Secondary/muted surface color.
  /// If null, derived from background (slightly darker/lighter).
  final int? secondary;

  /// Accent color for highlights and hover states.
  /// If null, defaults to secondary.
  final int? accent;

  /// Border color.
  /// If null, derived from foreground at low opacity.
  final int? border;

  /// Focus ring color.
  /// If null, derived from [primary].
  final int? ring;

  /// Error/destructive action color.
  final int destructive;

  /// Success/positive action color.
  final int success;

  /// Warning/caution color.
  final int warning;

  /// Info/neutral action color.
  final int info;

  /// Whether this is a dark theme.
  /// Affects how derived colors are calculated.
  final bool isDark;

  const ThemeSeed({
    required this.primary,
    this.background,
    this.secondary,
    this.accent,
    this.border,
    this.ring,
    this.destructive = 0xFFef4444,
    this.success = 0xFF22c55e,
    this.warning = 0xFFf59e0b,
    this.info = 0xFF3b82f6,
    this.isDark = false,
  });

  /// Create a dark mode variant of this seed.
  ///
  /// - Inverts background to black
  /// - Adjusts semantic colors to darker variants
  /// - Preserves primary color
  ThemeSeed toDark({
    int? background,
    int? destructive,
    int? success,
    int? warning,
    int? info,
  }) {
    return ThemeSeed(
      primary: primary,
      background: background ?? 0xFF000000,
      ring: ring,
      destructive: destructive ?? 0xFF7f1d1d,
      success: success ?? 0xFF166534,
      warning: warning ?? 0xFF92400e,
      info: info ?? 0xFF1e40af,
      isDark: true,
    );
  }

  /// Create a copy with some fields replaced.
  ThemeSeed copyWith({
    int? primary,
    int? background,
    int? secondary,
    int? accent,
    int? border,
    int? ring,
    int? destructive,
    int? success,
    int? warning,
    int? info,
    bool? isDark,
  }) {
    return ThemeSeed(
      primary: primary ?? this.primary,
      background: background ?? this.background,
      secondary: secondary ?? this.secondary,
      accent: accent ?? this.accent,
      border: border ?? this.border,
      ring: ring ?? this.ring,
      destructive: destructive ?? this.destructive,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      isDark: isDark ?? this.isDark,
    );
  }
}

/// Complete color palette derived from [ThemeSeed].
///
/// All colors are stored as int (0xAARRGGBB format).
/// Hosts select roles for their controls and surfaces.
class ThemePalette {
  /// Whether this is a dark mode palette.
  final bool isDark;

  /// Main background color.
  final int background;

  /// Surface tokens can differ from muted and secondary controls in dark mode.
  final int backgroundSecondary;
  final int backgroundTertiary;

  /// Main text color.
  final int foreground;

  /// Card/surface background.
  final int card;

  /// Card text color.
  final int cardForeground;

  /// Card hover state.
  final int cardHover;

  /// Popover/dropdown background.
  final int popover;

  /// Popover text color.
  final int popoverForeground;

  /// Primary brand color.
  final int primary;

  /// Text on primary background.
  final int primaryForeground;

  /// Primary at 10% opacity for containers.
  final int primaryContainer;

  /// Secondary/muted surface color.
  final int secondary;

  /// Text on secondary background.
  final int secondaryForeground;

  /// Secondary container.
  final int secondaryContainer;

  /// Accent color for highlights.
  final int accent;

  /// Text on accent background.
  final int accentForeground;

  /// Accent hover state.
  final int accentHover;

  /// Accent container.
  final int accentContainer;

  /// Muted background.
  final int muted;

  /// Muted text (for secondary text, placeholders).
  final int mutedForeground;

  final int destructive;
  final int destructiveForeground;
  final int destructiveHover;
  final int destructiveContainer;

  final int success;
  final int successForeground;
  final int successHover;
  final int successContainer;

  final int warning;
  final int warningForeground;
  final int warningHover;
  final int warningContainer;

  final int info;
  final int infoForeground;
  final int infoHover;
  final int infoContainer;

  /// Border color.
  final int border;

  /// Input border color.
  final int input;

  /// Focus ring color.
  final int ring;

  /// Modal overlay (50% black typically).
  final int overlay;

  /// Navbar background (semi-transparent).
  final int navbar;

  /// Code block background.
  final int codeBackground;

  const ThemePalette({
    required this.isDark,
    // Core
    required this.background,
    int? backgroundSecondary,
    int? backgroundTertiary,
    required this.foreground,
    // Card
    required this.card,
    required this.cardForeground,
    required this.cardHover,
    required this.popover,
    required this.popoverForeground,
    // Primary
    required this.primary,
    required this.primaryForeground,
    required this.primaryContainer,
    // Secondary
    required this.secondary,
    required this.secondaryForeground,
    required this.secondaryContainer,
    // Accent
    required this.accent,
    required this.accentForeground,
    required this.accentHover,
    required this.accentContainer,
    // Muted
    required this.muted,
    required this.mutedForeground,
    // Destructive
    required this.destructive,
    required this.destructiveForeground,
    required this.destructiveHover,
    required this.destructiveContainer,
    // Success
    required this.success,
    required this.successForeground,
    required this.successHover,
    required this.successContainer,
    // Warning
    required this.warning,
    required this.warningForeground,
    required this.warningHover,
    required this.warningContainer,
    // Info
    required this.info,
    required this.infoForeground,
    required this.infoHover,
    required this.infoContainer,
    // Borders
    required this.border,
    required this.input,
    required this.ring,
    // Overlays
    required this.overlay,
    required this.navbar,
    required this.codeBackground,
  }) : backgroundSecondary = backgroundSecondary ?? muted,
       backgroundTertiary = backgroundTertiary ?? secondary;
}

/// Generates a complete [ThemePalette] from a [ThemeSeed].
///
/// Uses WCAG contrast algorithms for foreground colors.
abstract class PaletteGenerator {
  PaletteGenerator._();

  /// Generate a full palette from seed colors.
  static ThemePalette generate(ThemeSeed seed) {
    final bool isDark = seed.isDark;
    final int primary = seed.primary;

    // Resolve background
    final int background =
        seed.background ?? (isDark ? 0xFF000000 : 0xFFffffff);
    final int foreground = contrastingForeground(background);

    // Resolve secondary (slightly off from background)
    // Light mode: tint with primary hue for richer surfaces
    // Dark mode: just lighten for subtle elevation
    final int secondary =
        seed.secondary ??
        (isDark
            ? lighten(background, 0.06) // Dark: slightly lighter
            : _tintedSurface(
                background,
                primary,
                0.06,
                0.12,
              )); // Light: richer tinting

    // Resolve accent - more prominent tinting for light mode
    final int accent =
        seed.accent ??
        (isDark ? secondary : _tintedSurface(background, primary, 0.10, 0.18));

    // Resolve border - light mode gets visible primary tint
    final int border =
        seed.border ??
        (isDark
            ? lighten(background, 0.18)
            : _tintedSurface(background, primary, 0.18, 0.10));

    // Card is same as background or slightly elevated
    // Light mode: subtle but visible primary tint
    final int card = isDark
        ? lighten(background, 0.04)
        : _tintedSurface(background, primary, 0.02, 0.05);
    final int cardHover = isDark
        ? lighten(card, 0.04)
        : _tintedSurface(card, primary, 0.04, 0.06);

    // Muted - light mode gets visible tinting
    final int muted = isDark
        ? secondary
        : _tintedSurface(background, primary, 0.05, 0.10);
    final int mutedForeground = _foregroundBlendAtContrast(
      foreground: foreground,
      background: background,
      surfaces: <int>[background, card, muted],
      initialAmount: isDark ? 0.60 : 0.45,
    );

    // Primary foreground
    final int primaryForeground = contrastingForeground(primary);

    // Semantic colors
    final int destructive = seed.destructive;
    final int success = seed.success;
    final int warning = seed.warning;
    final int info = seed.info;

    return ThemePalette(
      isDark: isDark,

      // Core
      background: background,
      foreground: foreground,

      // Card
      card: card,
      cardForeground: foreground,
      cardHover: cardHover,
      popover: card,
      popoverForeground: foreground,

      // Primary
      primary: primary,
      primaryForeground: primaryForeground,
      primaryContainer: container(background, primary),

      // Secondary
      secondary: secondary,
      secondaryForeground: foreground,
      secondaryContainer: container(background, secondary),

      // Accent
      accent: accent,
      accentForeground: foreground,
      accentHover: isDark ? lighten(accent, 0.05) : darken(accent, 0.05),
      accentContainer: container(background, accent),

      // Muted
      muted: muted,
      mutedForeground: mutedForeground,

      // Destructive
      destructive: destructive,
      destructiveForeground: contrastingForeground(destructive),
      destructiveHover: isDark
          ? lighten(destructive, 0.10)
          : darken(destructive, 0.10),
      destructiveContainer: container(background, destructive),

      // Success
      success: success,
      successForeground: contrastingForeground(success),
      successHover: isDark ? lighten(success, 0.10) : darken(success, 0.10),
      successContainer: container(background, success),

      // Warning
      warning: warning,
      warningForeground: contrastingForeground(warning),
      warningHover: isDark ? lighten(warning, 0.10) : darken(warning, 0.10),
      warningContainer: container(background, warning),

      // Info
      info: info,
      infoForeground: contrastingForeground(info),
      infoHover: isDark ? lighten(info, 0.10) : darken(info, 0.10),
      infoContainer: container(background, info),

      // Borders
      border: border,
      input: isDark ? darken(border, 0.03) : border,
      ring: seed.ring ?? (isDark ? lighten(primary, 0.2) : primary),

      // Overlays
      overlay: 0x80000000, // 50% black
      navbar: setAlpha(background, 0.8),
      codeBackground: secondary,
    );
  }

  /// Get a contrasting foreground color (black or white) for a background.
  /// Uses WCAG relative luminance formula.
  static int contrastingForeground(int color) {
    final double luminance = relativeLuminance(color);
    // Use white text on dark backgrounds, black on light
    return luminance > 0.179 ? 0xFF000000 : 0xFFffffff;
  }

  /// Calculate relative luminance (0.0 - 1.0) per WCAG 2.1.
  static double relativeLuminance(int color) {
    final double r = _linearize((color >> 16) & 0xFF);
    final double g = _linearize((color >> 8) & 0xFF);
    final double b = _linearize(color & 0xFF);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  /// Calculate the WCAG contrast ratio between two opaque colors.
  static double contrastRatio(int color1, int color2) {
    final double luminance1 = relativeLuminance(color1);
    final double luminance2 = relativeLuminance(color2);
    final double lighter = math.max(luminance1, luminance2);
    final double darker = math.min(luminance1, luminance2);
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Preserve the intended muted tone while meeting WCAG AA on every surface
  /// where the token is used by default.
  static int _foregroundBlendAtContrast({
    required int foreground,
    required int background,
    required List<int> surfaces,
    required double initialAmount,
    double minimumRatio = 4.5,
  }) {
    int candidate = blendColors(foreground, background, initialAmount);
    if (_meetsContrast(candidate, surfaces, minimumRatio)) {
      return candidate;
    }

    double lowerAmount = initialAmount;
    double upperAmount = 1;

    // Binary-search toward the full foreground so the result changes only as
    // much as needed. The upper bound always remains a passing candidate for
    // the light/dark surface families produced by this generator.
    for (int iteration = 0; iteration < 16; iteration++) {
      final double amount = (lowerAmount + upperAmount) / 2;
      candidate = blendColors(foreground, background, amount);
      if (_meetsContrast(candidate, surfaces, minimumRatio)) {
        upperAmount = amount;
      } else {
        lowerAmount = amount;
      }
    }

    return blendColors(foreground, background, upperAmount);
  }

  static bool _meetsContrast(
    int foreground,
    List<int> backgrounds,
    double minimumRatio,
  ) {
    for (final int background in backgrounds) {
      if (contrastRatio(foreground, background) < minimumRatio) {
        return false;
      }
    }
    return true;
  }

  static double _linearize(int channel) {
    final double c = channel / 255.0;
    return c <= 0.03928
        ? c / 12.92
        : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  /// Darken a color by a percentage (0.0 - 1.0).
  static int darken(int color, double amount) {
    final int a = (color >> 24) & 0xFF;
    int r = (color >> 16) & 0xFF;
    int g = (color >> 8) & 0xFF;
    int b = color & 0xFF;

    r = (r * (1 - amount)).round().clamp(0, 255);
    g = (g * (1 - amount)).round().clamp(0, 255);
    b = (b * (1 - amount)).round().clamp(0, 255);

    return (a << 24) | (r << 16) | (g << 8) | b;
  }

  /// Lighten a color by a percentage (0.0 - 1.0).
  static int lighten(int color, double amount) {
    final int a = (color >> 24) & 0xFF;
    int r = (color >> 16) & 0xFF;
    int g = (color >> 8) & 0xFF;
    int b = color & 0xFF;

    r = (r + ((255 - r) * amount)).round().clamp(0, 255);
    g = (g + ((255 - g) * amount)).round().clamp(0, 255);
    b = (b + ((255 - b) * amount)).round().clamp(0, 255);

    return (a << 24) | (r << 16) | (g << 8) | b;
  }

  /// Create a container color (background with color overlay at opacity).
  static int container(int background, int color, {double opacity = 0.1}) {
    return blendColors(color, background, opacity);
  }

  /// Blend two colors together.
  /// [amount] is the weight of [color1] (0.0 = all color2, 1.0 = all color1).
  static int blendColors(int color1, int color2, double amount) {
    final int r1 = (color1 >> 16) & 0xFF;
    final int g1 = (color1 >> 8) & 0xFF;
    final int b1 = color1 & 0xFF;

    final int r2 = (color2 >> 16) & 0xFF;
    final int g2 = (color2 >> 8) & 0xFF;
    final int b2 = color2 & 0xFF;

    final int r = (r1 * amount + r2 * (1 - amount)).round().clamp(0, 255);
    final int g = (g1 * amount + g2 * (1 - amount)).round().clamp(0, 255);
    final int b = (b1 * amount + b2 * (1 - amount)).round().clamp(0, 255);

    return 0xFF000000 | (r << 16) | (g << 8) | b;
  }

  /// Set the alpha channel of a color (0.0 - 1.0).
  static int setAlpha(int color, double alpha) {
    final int a = (alpha * 255).round().clamp(0, 255);
    return (a << 24) | (color & 0x00FFFFFF);
  }

  /// Create a tinted surface color for light themes.
  ///
  /// Combines darkening (for depth) with hue tinting (for life).
  /// [darkenAmount] controls how much darker (0.0-1.0)
  /// [tintAmount] controls how much of the accent color bleeds in (0.0-1.0)
  ///
  /// Example: _tintedSurface(white, blue, 0.04, 0.08)
  /// Result: A slightly darker off-white with a subtle blue tint
  static int _tintedSurface(
    int background,
    int accent,
    double darkenAmount,
    double tintAmount,
  ) {
    // First darken the background for depth
    final int darkened = darken(background, darkenAmount);
    // Then blend in the accent color for hue
    return blendColors(accent, darkened, tintAmount);
  }
}
