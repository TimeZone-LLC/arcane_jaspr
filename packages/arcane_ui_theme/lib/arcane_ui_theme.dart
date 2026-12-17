import 'dart:math' as math;

import 'package:arcane_ui_theme/src/palette.dart';

export 'package:arcane_ui_theme/src/palette.dart';

part 'src/button_face.dart';
part 'src/field_face.dart';
part 'src/table_face.dart';

enum Brightness { light, dark }

enum ThemeMode {
  system,
  light,
  dark;

  Brightness resolve(Brightness systemBrightness) => switch (this) {
    system => systemBrightness,
    light => Brightness.light,
    dark => Brightness.dark,
  };
}

enum WidthClass {
  compact,
  medium,
  expanded,
  wide;

  static WidthClass at(double width) => switch (width) {
    < 600 => compact,
    < 1024 => medium,
    < 1440 => expanded,
    _ => wide,
  };
}

const viewportWidths = [320, 375, 600, 768, 1024, 1440, 1920];

class Adaptive<T> {
  final T compact;
  final T? medium, expanded, wide;
  const Adaptive({
    required this.compact,
    this.medium,
    this.expanded,
    this.wide,
  });
  T at(double width) => switch (WidthClass.at(width)) {
    WidthClass.compact => compact,
    WidthClass.medium => medium ?? compact,
    WidthClass.expanded => expanded ?? medium ?? compact,
    WidthClass.wide => wide ?? expanded ?? medium ?? compact,
  };
}

enum Easing {
  linear,
  ease,
  easeIn,
  easeOut,
  easeInOut,
  bounce;

  String get css => switch (this) {
    Easing.linear => 'linear',
    Easing.ease => 'ease',
    Easing.easeIn => 'ease-in',
    Easing.easeOut => 'ease-out',
    Easing.easeInOut => 'ease-in-out',
    Easing.bounce => 'cubic-bezier(0.68, -0.55, 0.265, 1.55)',
  };
}

class MotionTiming {
  final Duration duration;
  final Easing easing;
  const MotionTiming(this.duration, [this.easing = Easing.ease]);

  static const none = MotionTiming(Duration.zero, Easing.linear);
}

class MotionConfig {
  final MotionTiming fast, base, slow, slower;
  const MotionConfig({
    this.fast = const MotionTiming(Duration(milliseconds: 100)),
    this.base = const MotionTiming(Duration(milliseconds: 150)),
    this.slow = const MotionTiming(Duration(milliseconds: 200)),
    this.slower = const MotionTiming(Duration(milliseconds: 300)),
  });
  static const none = MotionConfig(
    fast: MotionTiming.none,
    base: MotionTiming.none,
    slow: MotionTiming.none,
    slower: MotionTiming.none,
  );
  Iterable<MotionTiming> get timings => [fast, base, slow, slower];
}

/// Logical dimensions. Hosts also honor the theme's minimum hit area and
/// reserve extra room for text scaling, wrapping and validation messages.
class ControlConfig {
  final ButtonStyleId? buttonStyle;
  final double heightSm, heightMd, heightLg, paddingX, fontSize, labelGap;
  const ControlConfig({
    this.buttonStyle,
    this.heightSm = 32,
    this.heightMd = 40,
    this.heightLg = 48,
    this.paddingX = 12,
    this.fontSize = 14,
    this.labelGap = 8,
  });
}

enum ButtonVariant {
  primary,
  secondary,
  outline,
  ghost,
  destructive,
  link,
  success,
  warning,
  info,
}

enum ButtonSize {
  sm,
  md,
  lg,
  iconSm,
  iconMd,
  iconLg;

  static const small = sm,
      medium = md,
      large = lg,
      icon = iconMd,
      iconSmall = iconSm,
      iconMedium = iconMd,
      iconLarge = iconLg;
}

class Palette {
  final int background, surface, ink, muted, accent, onAccent;
  final ThemePalette? roles;
  const Palette(
    this.background,
    this.surface,
    this.ink,
    this.muted,
    this.accent,
    this.onAccent,
  ) : roles = null;

  Palette.fromThemePalette(ThemePalette palette)
    : roles = palette,
      background = palette.background,
      surface = palette.card,
      ink = palette.foreground,
      muted = palette.mutedForeground,
      accent = palette.primary,
      onAccent = palette.primaryForeground;

  factory Palette.fromSeed(ThemeSeed seed) =>
      Palette.fromThemePalette(PaletteGenerator.generate(seed));

  int get focusRing {
    final color = roles?.ring;
    return color != null &&
            contrastRatio(color, surface) >= 3 &&
            contrastRatio(color, background) >= 3
        ? color
        : ink;
  }

  static const light = Palette(
    0xfff5f6f8,
    0xffffffff,
    0xff18181b,
    0xff52525b,
    0xff202024,
    0xffffffff,
  );
  static const dark = Palette(
    0xff101114,
    0xff1b1c21,
    0xfffafafa,
    0xffb5b7c1,
    0xfffafafa,
    0xff18181b,
  );
  static const contrast = Palette(
    0xff000000,
    0xff000000,
    0xffffffff,
    0xffffffff,
    0xffffff00,
    0xff000000,
  );

  /// A color used for a filled button may disappear as text on a card.
  int textInk(int preferred) {
    if (contrastRatio(preferred, surface) >= 4.5 &&
        contrastRatio(preferred, background) >= 4.5) {
      return preferred;
    }
    return ink;
  }

  /// Opaque so a progress bar looks the same on a card or page.
  int get progressTrack => PaletteGenerator.blendColors(muted, surface, .2);

  double _surfaceContrast(int color) =>
      math.min(contrastRatio(color, surface), contrastRatio(color, background));

  double progressContrast(int color) =>
      math.min(contrastRatio(color, progressTrack), _surfaceContrast(color));

  /// Retain the status hue when possible. Explicit widget colors bypass this.
  int progressInk(int preferred) => _indicatorInk(preferred, progressContrast);

  /// Status markers sit on a surface-colored ring or directly on the page.
  int markerInk(int preferred) => _indicatorInk(preferred, _surfaceContrast);

  int _indicatorInk(int preferred, double Function(int) contrast) {
    if (contrast(preferred) >= 3) return preferred;
    for (var step = 1; step < 10; step++) {
      final candidate = PaletteGenerator.blendColors(ink, preferred, step / 10);
      if (contrast(candidate) >= 3) return candidate;
    }
    return ink;
  }

  int fill(ButtonVariant variant) => switch (variant) {
    ButtonVariant.destructive => roles?.destructive ?? 0xffb91c1c,
    ButtonVariant.success => roles?.success ?? 0xff166534,
    ButtonVariant.warning => roles?.warning ?? 0xff92400e,
    ButtonVariant.info => roles?.info ?? 0xff1d4ed8,
    ButtonVariant.primary => accent,
    ButtonVariant.secondary => roles?.secondary ?? surface,
    _ => surface,
  };
  int foreground(ButtonVariant variant) => switch (variant) {
    ButtonVariant.primary => onAccent,
    ButtonVariant.secondary => roles?.secondaryForeground ?? ink,
    ButtonVariant.destructive => roles?.destructiveForeground ?? 0xffffffff,
    ButtonVariant.warning => roles?.warningForeground ?? 0xffffffff,
    ButtonVariant.info => roles?.infoForeground ?? 0xffffffff,
    ButtonVariant.success => roles?.successForeground ?? 0xffffffff,
    _ => ink,
  };
}

extension on int {
  int withAlpha(int alpha) => (this & 0xffffff) | (alpha << 24);
}

enum SurfaceStyle { outlined, plain, terminal, glow, bold, classic, paper }

class ThemeIcons {
  final String expand, collapse;
  final double size;
  const ThemeIcons({this.expand = '⌄', this.collapse = '⌃', this.size = 18});
}

/// Names identify families installed or bundled on each host. Keep CSS lists,
/// font URLs and native asset registration in the application hosts.
class FontConfig {
  final String sans, mono;
  final String? heading;

  const FontConfig({
    this.sans = 'Akzidenz-GroteskPro',
    this.heading = 'ITCAvantGardeStd',
    this.mono = 'Hack',
  });

  const FontConfig.system()
    : sans = 'sans-serif',
      heading = null,
      mono = 'monospace';

  String get headingOrSans => heading ?? sans;
  FontConfig copyWith({String? sans, String? heading, String? mono}) =>
      FontConfig(
        sans: sans ?? this.sans,
        heading: heading ?? this.heading,
        mono: mono ?? this.mono,
      );
}

/// Corner radii in logical pixels. A square corner always stays square.
class RadiusConfig {
  final double xs, sm, md;
  const RadiusConfig({this.xs = 4, this.sm = 6, this.md = 8});
  const RadiusConfig.uniform(double value)
    : this(xs: value, sm: value, md: value);
  const RadiusConfig.dense() : this(xs: 2, sm: 4, md: 4);
  const RadiusConfig.compact() : this(xs: 2, sm: 4, md: 6);
  const RadiusConfig.sharp() : this.uniform(0);
}

/// Position of the optional title and metadata relative to gallery media.
enum ArcaneGalleryCaptionPlacement { hidden, aboveMedia, belowMedia }

class ArcaneTheme {
  final ArcaneGalleryCaptionPlacement galleryCaptionPlacement;
  final SurfaceStyle surfaceStyle;
  final ThemeIcons icons;
  final String name, _font;
  final FontConfig? fonts;
  final RadiusConfig? radii;
  final ControlConfig? controls;
  final MotionConfig? motion;
  final double _radius;

  String get font => fonts?.sans ?? _font;
  double get radius => radii?.md ?? _radius;
  final Palette colors, darkColors, highContrastColors;
  final double gap, elevation, bodySize, headingSize, targetSize;
  final Duration duration;
  final Easing easing;
  final Adaptive<int> columns;
  final Adaptive<double> inset;
  final bool reducedMotion;
  const ArcaneTheme(
    this.name, {
    required this.columns,
    this.surfaceStyle = SurfaceStyle.outlined,
    this.galleryCaptionPlacement = ArcaneGalleryCaptionPlacement.hidden,
    this.icons = const ThemeIcons(),
    this.inset = const Adaptive(compact: 16, medium: 28, expanded: 40),
    this.colors = Palette.light,
    this.darkColors = Palette.dark,
    this.highContrastColors = Palette.contrast,
    this._font = 'sans-serif',
    this._radius = 12,
    this.fonts,
    this.radii,
    this.controls,
    this.motion,
    this.gap = 12,
    this.elevation = 0,
    this.bodySize = 16,
    this.headingSize = 28,
    this.targetSize = 44,
    this.duration = const Duration(milliseconds: 160),
    this.easing = Easing.easeOut,
    this.reducedMotion = false,
  });
  ArcaneTheme preferences({
    bool dark = false,
    bool highContrast = false,
    bool reduceMotion = false,
  }) => ArcaneTheme(
    name,
    columns: columns,
    surfaceStyle: surfaceStyle,
    galleryCaptionPlacement: galleryCaptionPlacement,
    icons: icons,
    inset: inset,
    darkColors: darkColors,
    highContrastColors: highContrastColors,
    colors: highContrast
        ? highContrastColors
        : dark
        ? darkColors
        : colors,
    font: _font,
    radius: _radius,
    fonts: fonts,
    radii: radii,
    controls: controls,
    motion: motion,
    gap: gap,
    elevation: elevation,
    bodySize: bodySize,
    headingSize: headingSize,
    targetSize: targetSize,
    duration: reduceMotion || reducedMotion ? Duration.zero : duration,
    easing: easing,
    reducedMotion: reduceMotion || reducedMotion,
  );
  MotionConfig get transitions {
    if (reducedMotion) return MotionConfig.none;
    if (motion != null) return motion!;
    final timing = MotionTiming(duration, easing);
    return MotionConfig(
      fast: timing,
      base: timing,
      slow: timing,
      slower: timing,
    );
  }

  Duration get motionDuration => transitions.base.duration;
  double controlHeight(ButtonSize size) {
    final config = controls;
    if (config == null) return targetSize + (size == ButtonSize.lg ? 8 : 0);
    final requested = switch (size) {
      ButtonSize.sm || ButtonSize.iconSm => config.heightSm,
      ButtonSize.md || ButtonSize.iconMd => config.heightMd,
      ButtonSize.lg || ButtonSize.iconLg => config.heightLg,
    };
    return math.max(targetSize, requested);
  }

  // Both hosts apply these values to the entire perimeter.
  double get borderWidth => switch (surfaceStyle) {
    SurfaceStyle.plain => 0,
    SurfaceStyle.bold => 3,
    SurfaceStyle.classic => 2,
    _ => 1,
  };
  int get borderColor =>
      colors.roles?.border ??
      switch (surfaceStyle) {
        SurfaceStyle.bold || SurfaceStyle.classic => colors.ink,
        SurfaceStyle.terminal => colors.muted,
        SurfaceStyle.glow => colors.accent,
        SurfaceStyle.paper => colors.muted.withAlpha(100),
        _ => colors.muted.withAlpha(89),
      };
  int get shadowColor => switch (surfaceStyle) {
    SurfaceStyle.glow => colors.accent.withAlpha(48),
    SurfaceStyle.classic => colors.muted,
    _ => colors.ink.withAlpha(36),
  };
  double get shadowBlur => switch (surfaceStyle) {
    SurfaceStyle.bold || SurfaceStyle.classic => 0,
    _ => elevation * 2,
  };
  double get shadowSpread => switch (surfaceStyle) {
    SurfaceStyle.bold || SurfaceStyle.classic => elevation / 2,
    _ => 0,
  };

  static const grid = Adaptive(compact: 1, medium: 2, expanded: 3, wide: 4);
  static const shadcn = ArcaneTheme('ShadCN', columns: grid);
  static const ascii = ArcaneTheme(
    'Ascii',
    galleryCaptionPlacement: ArcaneGalleryCaptionPlacement.aboveMedia,
    darkColors: Palette(
      0xff050c0c,
      0xff091817,
      0xffe1fff3,
      0xff93d7c4,
      0xff80ffd4,
      0xff071e15,
    ),
    surfaceStyle: SurfaceStyle.terminal,
    icons: ThemeIcons(expand: '[+]', collapse: '[-]', size: 16),
    columns: grid,
    font: 'monospace',
    radius: 0,
    colors: Palette(
      0xff0b1212,
      0xff112020,
      0xffd9fff0,
      0xff92cbba,
      0xff89f2c4,
      0xff071e15,
    ),
  );
  static const minimalism = ArcaneTheme(
    'Minimalism',
    darkColors: Palette(
      0xff101014,
      0xff26262b,
      0xfff5f3ec,
      0xffc0beb6,
      0xffe9e8e3,
      0xff17171b,
    ),
    surfaceStyle: SurfaceStyle.plain,

    columns: grid,
    radius: 4,
    gap: 20,
    colors: Palette(
      0xfff8f7f4,
      0xffffffff,
      0xff262622,
      0xff56564f,
      0xff305848,
      0xffffffff,
    ),
  );
  static const neon = ArcaneTheme(
    'Neon',
    darkColors: Palette(
      0xff0b0b0b,
      0xff181818,
      0xfff4eeff,
      0xffc9baff,
      0xff5ffbf1,
      0xff100f20,
    ),
    surfaceStyle: SurfaceStyle.glow,
    elevation: 8,
    columns: grid,
    radius: 18,
    colors: Palette(
      0xff0d0b1e,
      0xff1d1935,
      0xfff4eeff,
      0xffc4b5fd,
      0xff5ffbf1,
      0xff100f20,
    ),
  );
  static const neubrutalism = ArcaneTheme(
    'Neubrutalism',
    darkColors: Palette(
      0xff191917,
      0xff282824,
      0xfffff6dd,
      0xffd9d4be,
      0xffffcf39,
      0xff101010,
    ),
    surfaceStyle: SurfaceStyle.bold,

    columns: grid,
    radius: 3,
    elevation: 4,
    colors: Palette(
      0xfffff1cc,
      0xffffffff,
      0xff101010,
      0xff494949,
      0xffffcf39,
      0xff101010,
    ),
  );
  static const neuComic = ArcaneTheme(
    'NeuComic',
    galleryCaptionPlacement: ArcaneGalleryCaptionPlacement.belowMedia,
    darkColors: Palette(
      0xff17191c,
      0xff24272c,
      0xfffff4e4,
      0xffe4bbb4,
      0xffff998b,
      0xff251210,
    ),
    surfaceStyle: SurfaceStyle.bold,
    icons: ThemeIcons(expand: '＋', collapse: '−', size: 22),
    columns: grid,
    radius: 22,
    elevation: 5,
    colors: Palette(
      0xfffff4e4,
      0xfffffafa,
      0xff221a22,
      0xff60455c,
      0xff982653,
      0xffffffff,
    ),
  );
  static const win95 = ArcaneTheme(
    'Win95',
    galleryCaptionPlacement: ArcaneGalleryCaptionPlacement.aboveMedia,
    darkColors: Palette(
      0xff303030,
      0xff3a3a3a,
      0xffffffff,
      0xffd2d2d2,
      0xff9ecaff,
      0xff000044,
    ),
    surfaceStyle: SurfaceStyle.classic,
    elevation: 2,
    icons: ThemeIcons(expand: '+', collapse: '−'),
    duration: Duration.zero,
    columns: grid,
    radius: 0,
    gap: 8,
    colors: Palette(
      0xffbcbcbc,
      0xffdedede,
      0xff000000,
      0xff333333,
      0xff000080,
      0xffffffff,
    ),
  );
  static const knowledgeBase = ArcaneTheme(
    'Knowledge base',
    darkColors: Palette(
      0xff10151e,
      0xff1b2330,
      0xfff6f0e2,
      0xffb8c6d9,
      0xffb1d4ff,
      0xff102238,
    ),
    surfaceStyle: SurfaceStyle.paper,
    elevation: 2,
    columns: Adaptive(compact: 1, expanded: 2),
    font: 'serif',
    gap: 18,
    colors: Palette(
      0xfff5f4ef,
      0xffffffff,
      0xff23211c,
      0xff52514f,
      0xff163c70,
      0xffffffff,
    ),
  );
  static const presets = [
    shadcn,
    ascii,
    minimalism,
    neon,
    neubrutalism,
    neuComic,
    win95,
    knowledgeBase,
  ];
}

double contrastRatio(int a, int b) => PaletteGenerator.contrastRatio(a, b);

/// Reject duplicate selector names and validate every effective preference.
List<String> validateThemes(Iterable<ArcaneTheme> themes) {
  final names = <String>{};
  final issues = <String>[];
  for (final theme in themes) {
    if (!names.add(theme.name.trim().toLowerCase())) {
      issues.add('Duplicate theme name ${theme.name}');
    }
    for (final dark in [false, true]) {
      for (final contrast in [false, true]) {
        for (final reduced in [false, true]) {
          final effective = theme.preferences(
            dark: dark,
            highContrast: contrast,
            reduceMotion: reduced,
          );
          final mode = [
            theme.name,
            if (dark) 'dark',
            if (contrast) 'high contrast',
            if (reduced) 'reduced motion',
          ].join(' / ');
          for (final issue in validateTheme(effective).toSet()) {
            issues.add('$mode — $issue');
          }
          if (reduced &&
              effective.transitions.timings.any(
                (timing) => timing.duration != Duration.zero,
              )) {
            issues.add('$mode — expected zero duration');
          }
        }
      }
    }
  }
  if (names.isEmpty) issues.add('Provide at least one theme');
  return issues;
}

List<String> validateTheme(ArcaneTheme t) {
  final p = t.colors;
  return [
    if ([
      p.background,
      p.surface,
      p.ink,
      p.muted,
      p.accent,
      p.onAccent,
      if (p.roles case final roles?) ...[roles.ring, roles.border, roles.input],
      for (final v in ButtonVariant.values) ...[p.fill(v), p.foreground(v)],
    ].any((value) => value < 0xff000000 || value > 0xffffffff))
      'Palette colors must be opaque ARGB for contrast validation',
    if (t.name.trim().isEmpty || t.font.trim().isEmpty)
      'Provide a theme name and font',
    for (final name in [t.font, ?t.fonts?.heading, ?t.fonts?.mono])
      if (name.trim().isEmpty ||
          RegExp(r'''[,;{}"'()\\\x00-\x1f]''').hasMatch(name))
        'Use a single font family name per role',
    if (t.radii case final radii?)
      if ([radii.xs, radii.sm, radii.md].any((r) => !r.isFinite || r < 0))
        'Radii must be finite and nonnegative',
    if ([
      t.targetSize,
      t.bodySize,
      t.headingSize,
      t.gap,
      t.radius,
      t.elevation,
      t.icons.size,
    ].any((n) => !n.isFinite))
      'Non-finite theme dimension',
    if (t.controls case final controls?) ...[
      if ([
            controls.heightSm,
            controls.heightMd,
            controls.heightLg,
            controls.paddingX,
            controls.fontSize,
            controls.labelGap,
          ].any((n) => !n.isFinite) ||
          controls.heightSm <= 0 ||
          controls.heightSm > controls.heightMd ||
          controls.heightMd > controls.heightLg ||
          controls.paddingX < 0 ||
          controls.fontSize < 14 ||
          controls.labelGap < 0)
        'Check control heights, padding, type size and label gap',
      for (final w in viewportWidths)
        if (2 * controls.paddingX + t.targetSize >
            w - 2 * t.inset.at(w.toDouble()))
          'Insufficient room for control padding at $w',
    ],
    if (t.motion?.timings.any((timing) => timing.duration.isNegative) ?? false)
      'Transition durations must be nonnegative',
    if (t.duration.isNegative || t.elevation < 0)
      'Invalid motion duration or elevation',
    if (t.icons.size <= 0 ||
        t.icons.expand.trim().isEmpty ||
        t.icons.collapse.trim().isEmpty)
      'Provide legible expansion indicators',
    if (t.headingSize < t.bodySize) 'Heading size below body size',
    if (t.targetSize < 44 || t.bodySize < 14 || t.gap < 0 || t.radius < 0)
      'Check text, spacing and control size',
    for (final bg in [p.background, p.surface])
      for (final fg in [p.ink, p.muted])
        if (contrastRatio(fg, bg) < 4.5) 'Insufficient text contrast',
    if (p.progressContrast(p.progressInk(p.accent)) < 3)
      'Insufficient progress contrast',
    for (final v in ButtonVariant.values)
      if (contrastRatio(p.fill(v), p.foreground(v)) < 4.5) 'Low contrast on $v',
    for (final w in viewportWidths)
      if (!t.inset.at(w.toDouble()).isFinite ||
          t.inset.at(w.toDouble()) < 0 ||
          t.columns.at(w.toDouble()) < 1 ||
          w - 2 * t.inset.at(w.toDouble()) <
              t.columns.at(w.toDouble()) * t.targetSize +
                  (t.columns.at(w.toDouble()) - 1) * t.gap)
        'Invalid layout at $w',
  ];
}
