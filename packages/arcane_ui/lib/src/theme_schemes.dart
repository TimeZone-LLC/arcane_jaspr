import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// Keep family layout and accessibility settings when applying a named
/// light/dark pair. The host remains responsible for font files and CSS.
ArcaneTheme _scheme(
  String name,
  ArcaneTheme family,
  ThemeSeed light,
  ThemeSeed dark,
) => ArcaneTheme(
  '${family.name} $name',
  columns: family.columns,
  surfaceStyle: family.surfaceStyle,
  galleryCaptionPlacement: family.galleryCaptionPlacement,
  icons: family.icons,
  inset: family.inset,
  colors: Palette.fromSeed(light),
  darkColors: Palette.fromSeed(dark),
  highContrastColors: family.highContrastColors,
  font: family.font,
  radius: family.radius,
  fonts: family.fonts,
  radii: family.radii,
  controls: family.controls,
  motion: family.motion,
  gap: family.gap,
  elevation: family.elevation,
  bodySize: family.bodySize,
  headingSize: family.headingSize,
  targetSize: family.targetSize,
  duration: family.duration,
  easing: family.easing,
  reducedMotion: family.reducedMotion,
);

enum ShadcnTheme {
  midnight(
    lightBackground: 0xFFffffff,
    lightPrimary: 0xFF09090b,
    darkBackground: 0xFF050505,
    darkPrimary: 0xFFF7F4EC,
    darkSecondary: 0xFF111111,
    darkAccent: 0xFF1A1A1A,
  ),
  charcoal(
    lightBackground: 0xFFfafafa,
    lightPrimary: 0xFF18181b,
    darkBackground: 0xFF18181B,
    darkPrimary: 0xFFF2F0EA,
    darkSecondary: 0xFF242427,
    darkAccent: 0xFF303036,
  ),
  cream(
    lightBackground: 0xFFfefdfb,
    lightPrimary: 0xFF57534e, // Warm stone primary for cohesive tinting
    darkBackground: 0xFF1D1712,
    darkPrimary: 0xFFF2E5D2,
    darkSecondary: 0xFF2A2119,
    darkAccent: 0xFF3A2B1F,
  ),
  slate(
    lightBackground: 0xFFf8fafc,
    lightPrimary: 0xFF475569, // Slate primary for cool tinting
    darkBackground: 0xFF12151C,
    darkPrimary: 0xFFE8ECF2,
    darkSecondary: 0xFF191D26,
    darkAccent: 0xFF1B222C,
  ),
  rose(
    lightBackground: 0xFFfff7fb,
    lightPrimary: 0xFFbe123c, // Vibrant rose
    lightSecondary: 0xFFfce7f3, // Rich pink surface
    lightAccent: 0xFFfbcfe8, // Deeper pink for interaction
    darkBackground: 0xFF180A10,
    darkPrimary: 0xFFFDA4AF,
    darkSecondary: 0xFF251018,
    darkAccent: 0xFF4C1023,
  ),
  lavender(
    lightBackground: 0xFFfbf8ff,
    lightPrimary: 0xFF7e22ce, // Vibrant purple
    lightSecondary: 0xFFede9fe, // Rich lavender surface
    lightAccent: 0xFFddd6fe, // Deeper lavender for interaction
    darkBackground: 0xFF120A1F,
    darkPrimary: 0xFFC4B5FD,
    darkSecondary: 0xFF201333,
    darkAccent: 0xFF3B2367,
  ),
  mint(
    lightBackground: 0xFFf6fff9,
    lightPrimary: 0xFF166534, // Vibrant green
    lightSecondary: 0xFFdcfce7, // Rich mint surface
    lightAccent: 0xFFbbf7d0, // Deeper mint for interaction
    darkBackground: 0xFF06140E,
    darkPrimary: 0xFF86EFAC,
    darkSecondary: 0xFF0B2117,
    darkAccent: 0xFF14532D,
  ),
  sky(
    lightBackground: 0xFFf5fbff,
    lightPrimary: 0xFF0369a1, // Vibrant sky blue
    lightSecondary: 0xFFe0f2fe, // Rich sky surface
    lightAccent: 0xFFbae6fd, // Deeper blue for interaction
    darkBackground: 0xFF06131D,
    darkPrimary: 0xFF7DD3FC,
    darkSecondary: 0xFF0C2232,
    darkAccent: 0xFF075985,
  ),
  peach(
    lightBackground: 0xFFfffaf5,
    lightPrimary: 0xFF9a3412, // Vibrant orange
    lightSecondary: 0xFFffedd5, // Rich peach surface
    lightAccent: 0xFFfed7aa, // Deeper orange for interaction
    darkBackground: 0xFF1B1007,
    darkPrimary: 0xFFFDBA74,
    darkSecondary: 0xFF281808,
    darkAccent: 0xFF7C2D12,
  ),
  teal(
    lightBackground: 0xFFf5fffc,
    lightPrimary: 0xFF0f766e, // Vibrant teal
    lightSecondary: 0xFFccfbf1, // Rich teal surface
    lightAccent: 0xFF99f6e4, // Deeper teal for interaction
    darkBackground: 0xFF061514,
    darkPrimary: 0xFF5EEAD4,
    darkSecondary: 0xFF0B2422,
    darkAccent: 0xFF134E4A,
  );

  final int lightBackground;
  final int lightPrimary;
  final int? lightSecondary;
  final int? lightAccent;
  final int darkBackground;
  final int darkPrimary;
  final int darkSecondary;
  final int darkAccent;
  const ShadcnTheme({
    required this.lightBackground,
    required this.lightPrimary,
    this.lightSecondary,
    this.lightAccent,
    required this.darkBackground,
    required this.darkPrimary,
    required this.darkSecondary,
    required this.darkAccent,
  });

  ThemeSeed get lightSeed => ThemeSeed(
    primary: lightPrimary,
    background: lightBackground,
    secondary: lightSecondary,
    accent: lightAccent,
    destructive: 0xFFb91c1c,
    success: 0xFF166534,
    warning: 0xFF854d0e,
    info: 0xFF1d4ed8,
  );

  ThemeSeed get darkSeed => ThemeSeed(
    primary: darkPrimary,
    background: darkBackground,
    secondary: darkSecondary,
    accent: darkAccent,
    destructive: 0xFFf87171,
    success: 0xFF4ade80,
    warning: 0xFFfbbf24,
    info: 0xFF60a5fa,
    isDark: true,
  );

  ArcaneTheme resolve() =>
      _scheme(name, ArcaneTheme.shadcn, lightSeed, darkSeed);
}

enum Win95Theme {
  standard(
    label: 'Standard',
    desktop: 0xFF008080,
    titleStart: 0xFF000080,
    titleEnd: 0xFF1084D0,
    accent: 0xFF000080,
    swatch: 0xFF008080,
  ),
  rainyDay(
    label: 'Rainy Day',
    desktop: 0xFF3A5A78,
    titleStart: 0xFF0A246A,
    titleEnd: 0xFF3A6EA5,
    accent: 0xFF0A246A,
    swatch: 0xFF3A5A78,
  ),
  eggplant(
    label: 'Eggplant',
    desktop: 0xFF524E66,
    titleStart: 0xFF3E3557,
    titleEnd: 0xFF6E5E8E,
    accent: 0xFF3E3557,
    swatch: 0xFF524E66,
  ),
  desert(
    label: 'Desert',
    desktop: 0xFF9C8A63,
    titleStart: 0xFF6E5A2E,
    titleEnd: 0xFFA98E3E,
    accent: 0xFF6E5A2E,
    swatch: 0xFF9C8A63,
  ),
  rose(
    label: 'Rose',
    desktop: 0xFF7A5A5A,
    titleStart: 0xFF6E2E3A,
    titleEnd: 0xFFA85A66,
    accent: 0xFF6E2E3A,
    swatch: 0xFF7A5A5A,
  );

  final String label;
  final int desktop;
  final int titleStart;
  final int titleEnd;
  final int accent;
  final int swatch;
  const Win95Theme({
    required this.label,
    required this.desktop,
    required this.titleStart,
    required this.titleEnd,
    required this.accent,
    required this.swatch,
  });

  ThemeSeed get lightSeed => ThemeSeed(
    primary: accent,
    background: 0xFFC0C0C0,
    secondary: 0xFFC0C0C0,
    accent: titleEnd,
    border: 0xFF808080,
    destructive: 0xFFA00000,
    success: 0xFF005800,
    warning: 0xFF644800,
    info: PaletteGenerator.darken(accent, 0.18),
  );

  ThemeSeed get darkSeed => ThemeSeed(
    primary: accent,
    background: 0xFF3A3A3A,
    secondary: 0xFF3A3A3A,
    accent: titleEnd,
    border: 0xFF8E8E8E,
    destructive: 0xFFFF8080,
    success: 0xFF80D080,
    warning: 0xFFE8CE80,
    info: PaletteGenerator.lighten(titleEnd, 0.5),
    isDark: true,
  );

  ArcaneTheme resolve() =>
      _scheme(name, ArcaneTheme.win95, lightSeed, darkSeed);
}

enum NeonTheme {
  green(color: 0xFF059669);

  final int color;
  const NeonTheme({required this.color});

  ThemeSeed get lightSeed => ThemeSeed(
    primary: color,
    background: 0xFFF7F7F6,
    secondary: 0xFFEDEDEB,
    accent: 0xFFE3E3E0,
    border: 0xFFC9C9C5,
    destructive: 0xFF525252,
    success: color,
    warning: 0xFF666666,
    info: 0xFF404040,
  );

  ThemeSeed get darkSeed => ThemeSeed(
    primary: color,
    background: 0xFF0B0B0B,
    secondary: 0xFF181818,
    accent: 0xFF222222,
    border: 0xFF303030,
    destructive: 0xFFA3A3A3,
    success: color,
    warning: 0xFF8A8A8A,
    info: 0xFFB3B3B3,
    isDark: true,
  );

  ArcaneTheme resolve() => _scheme(name, ArcaneTheme.neon, lightSeed, darkSeed);
}

enum NeubrutalismVariant { classic, neuComic }

enum NeubrutalismTheme {
  yellow(
    color: 0xFFFFD23F,
    accentHot: 0xFFFF6B6B,
    accentCool: 0xFF74B9FF,
    lightSurface: 0xFFFFFDF5,
    lightSecondary: 0xFFF5F0E8,
    lightAccent: 0xFFFFF3C4,
    lightBorder: 0xFF000000,
    lightInk: 0xFF000000,
  ),
  pink(
    color: 0xFFFF6B6B,
    accentHot: 0xFFFFD23F,
    accentCool: 0xFF88D498,
    lightSurface: 0xFFFFFDF5,
    lightSecondary: 0xFFF5F0E8,
    lightAccent: 0xFFFFE0E0,
    lightBorder: 0xFF000000,
    lightInk: 0xFF000000,
  ),
  mint(
    color: 0xFF88D498,
    accentHot: 0xFFFF6B6B,
    accentCool: 0xFF7FDBDA,
    lightSurface: 0xFFFFFDF5,
    lightSecondary: 0xFFF5F0E8,
    lightAccent: 0xFFE8F5E9,
    lightBorder: 0xFF000000,
    lightInk: 0xFF000000,
  ),
  orange(
    color: 0xFFFFA552,
    accentHot: 0xFFFFD23F,
    accentCool: 0xFF88D498,
    lightSurface: 0xFFFFFDF5,
    lightSecondary: 0xFFF5F0E8,
    lightAccent: 0xFFFFF0E0,
    lightBorder: 0xFF000000,
    lightInk: 0xFF000000,
  ),
  sky(
    color: 0xFF74B9FF,
    accentHot: 0xFFFFD23F,
    accentCool: 0xFF88D498,
    lightSurface: 0xFFFFFDF5,
    lightSecondary: 0xFFF5F0E8,
    lightAccent: 0xFFE3F2FD,
    lightBorder: 0xFF000000,
    lightInk: 0xFF000000,
  ),
  lavender(
    color: 0xFFB8A9FA,
    accentHot: 0xFFFF6B6B,
    accentCool: 0xFF74B9FF,
    lightSurface: 0xFFFFFDF5,
    lightSecondary: 0xFFF5F0E8,
    lightAccent: 0xFFF0ECFF,
    lightBorder: 0xFF000000,
    lightInk: 0xFF000000,
  ),
  lime(
    color: 0xFFC1FF72,
    accentHot: 0xFFFF6B6B,
    accentCool: 0xFF74B9FF,
    lightSurface: 0xFFF6FFE8,
    lightSecondary: 0xFFD9FFAA,
    lightAccent: 0xFFC1FF72,
    lightBorder: 0xFF000000,
    lightInk: 0xFF000000,
  ),
  red(
    color: 0xFFFF4444,
    accentHot: 0xFFFFD23F,
    accentCool: 0xFFFF8A8A,
    lightSurface: 0xFFFFFDF5,
    lightSecondary: 0xFFF5F0E8,
    lightAccent: 0xFFFFE0E0,
    lightBorder: 0xFF000000,
    lightInk: 0xFF000000,
  ),
  redBlack(
    color: 0xFFFF5A5F,
    accentHot: 0xFFFF5A5F,
    accentCool: 0xFFFF9296,
    lightSurface: 0xFFFFF7F5,
    lightSecondary: 0xFFF5E9E7,
    lightAccent: 0xFFFFD5D5,
    lightBorder: 0xFF191616,
    lightInk: 0xFF191616,
    darkBackgroundColor: 0xFF111010,
    darkSecondaryColor: 0xFF1B1919,
    darkMutedColor: 0xFF262323,
    darkCardHoverColor: 0xFF302C2C,
    darkForeground: 0xFFF5F0E8,
    darkBorder: 0xFF79766A,
  ),
  greyscale(
    darkBackgroundColor: 0xFF101010,
    darkSecondaryColor: 0xFF1A1A1A,
    darkMutedColor: 0xFF292929,
    darkCardHoverColor: 0xFF292929,
    darkForeground: 0xFFF4F4F4,
    darkBorder: 0xFF797979,
    color: 0xFF1F1F1F,
    accentHot: 0xFF000000,
    accentCool: 0xFF6E6E6E,
    lightSurface: 0xFFF5F5F5,
    lightSecondary: 0xFFE6E6E6,
    lightAccent: 0xFFCFCFCF,
    lightBorder: 0xFF000000,
    lightInk: 0xFF000000,
  );

  final int color;
  final int accentHot;
  final int accentCool;
  final int lightSurface;
  final int lightSecondary;
  final int lightAccent;
  final int lightBorder;
  final int lightInk;
  final int? _darkBackgroundColor;
  final int? _darkSecondaryColor;
  final int? _darkMutedColor;
  final int? _darkCardHoverColor;
  final int darkForeground;
  final int darkBorder;
  int get darkBackground => _darkBackgroundColor ?? 0xFF191917;
  int get darkSecondary => _darkSecondaryColor ?? 0xFF282824;
  int get darkMuted => _darkMutedColor ?? 0xFF33332D;
  int get darkCardHover => _darkCardHoverColor ?? 0xFF34342E;
  const NeubrutalismTheme({
    required this.color,
    required this.accentHot,
    required this.accentCool,
    required this.lightSurface,
    required this.lightSecondary,
    required this.lightAccent,
    required this.lightBorder,
    required this.lightInk,
    this._darkBackgroundColor,
    this._darkSecondaryColor,
    this._darkMutedColor,
    this._darkCardHoverColor,
    this.darkForeground = 0xFFF3F0E7,
    this.darkBorder = 0xFF79766A,
  });

  ThemeSeed lightSeed(NeubrutalismVariant variant) => ThemeSeed(
    primary:
        variant == NeubrutalismVariant.neuComic && this == NeubrutalismTheme.red
        ? 0xFFD42D38
        : color,
    background: variant == NeubrutalismVariant.neuComic
        ? 0xFFFAF9F6
        : lightSurface,
    secondary: variant == NeubrutalismVariant.neuComic
        ? 0xFFFFFFFF
        : lightSecondary,
    accent: lightAccent,
    border: variant == NeubrutalismVariant.neuComic ? 0xFF171717 : lightBorder,
    destructive: 0xFFFF4444,
    success: 0xFF88D498,
    warning: 0xFFFFD23F,
    info: 0xFF74B9FF,
  );

  ThemeSeed darkSeed(NeubrutalismVariant variant) => ThemeSeed(
    primary:
        variant == NeubrutalismVariant.neuComic && this == NeubrutalismTheme.red
        ? 0xFFB85C50
        : color,
    background: variant == NeubrutalismVariant.neuComic
        ? 0xFF17191C
        : darkBackground,
    secondary: variant == NeubrutalismVariant.neuComic
        ? 0xFF24272C
        : darkSecondary,
    accent: color,
    border: variant == NeubrutalismVariant.neuComic ? 0xFF767B83 : darkBorder,
    destructive: 0xFFFF4444,
    success: 0xFF88D498,
    warning: 0xFFFFD23F,
    info: 0xFF74B9FF,
    isDark: true,
  );

  ArcaneTheme resolve({
    NeubrutalismVariant variant = NeubrutalismVariant.classic,
  }) => _scheme(
    name,
    variant == NeubrutalismVariant.neuComic
        ? ArcaneTheme.neuComic
        : ArcaneTheme.neubrutalism,
    lightSeed(variant),
    darkSeed(variant),
  );
}
