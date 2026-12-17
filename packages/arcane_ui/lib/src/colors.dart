import 'package:arcane_ui/src/typography.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// Common color constants.
abstract class Colors {
  static const Color transparent = Color(0x00000000);
  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);

  static const Color gray50 = Color(0xFFF9FAFB);
  static const Color gray100 = Color(0xFFF3F4F6);
  static const Color gray200 = Color(0xFFE5E7EB);
  static const Color gray300 = Color(0xFFD1D5DB);
  static const Color gray400 = Color(0xFF9CA3AF);
  static const Color gray500 = Color(0xFF6B7280);
  static const Color gray600 = Color(0xFF4B5563);
  static const Color gray700 = Color(0xFF374151);
  static const Color gray800 = Color(0xFF1F2937);
  static const Color gray900 = Color(0xFF111827);
  static const Color gray950 = Color(0xFF030712);

  static const Color slate50 = Color(0xFFF8FAFC);
  static const Color slate100 = Color(0xFFF1F5F9);
  static const Color slate200 = Color(0xFFE2E8F0);
  static const Color slate300 = Color(0xFFCBD5E1);
  static const Color slate400 = Color(0xFF94A3B8);
  static const Color slate500 = Color(0xFF64748B);
  static const Color slate600 = Color(0xFF475569);
  static const Color slate700 = Color(0xFF334155);
  static const Color slate800 = Color(0xFF1E293B);
  static const Color slate900 = Color(0xFF0F172A);
  static const Color slate950 = Color(0xFF020617);

  static const Color zinc50 = Color(0xFFFAFAFA);
  static const Color zinc100 = Color(0xFFF4F4F5);
  static const Color zinc200 = Color(0xFFE4E4E7);
  static const Color zinc300 = Color(0xFFD4D4D8);
  static const Color zinc400 = Color(0xFFA1A1AA);
  static const Color zinc500 = Color(0xFF71717A);
  static const Color zinc600 = Color(0xFF52525B);
  static const Color zinc700 = Color(0xFF3F3F46);
  static const Color zinc800 = Color(0xFF27272A);
  static const Color zinc900 = Color(0xFF18181B);
  static const Color zinc950 = Color(0xFF09090B);

  static const Color red = Color(0xFFEF4444);
  static const Color orange = Color(0xFFF97316);
  static const Color amber = Color(0xFFF59E0B);
  static const Color yellow = Color(0xFFEAB308);
  static const Color lime = Color(0xFF84CC16);
  static const Color green = Color(0xFF22C55E);
  static const Color emerald = Color(0xFF10B981);
  static const Color teal = Color(0xFF14B8A6);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color sky = Color(0xFF0EA5E9);
  static const Color blue = Color(0xFF3B82F6);
  static const Color indigo = Color(0xFF6366F1);
  static const Color violet = Color(0xFF8B5CF6);
  static const Color purple = Color(0xFFA855F7);
  static const Color fuchsia = Color(0xFFD946EF);
  static const Color pink = Color(0xFFEC4899);
  static const Color rose = Color(0xFFF43F5E);

  static const Color emerald50 = Color(0xFFECFDF5);
  static const Color emerald100 = Color(0xFFD1FAE5);
  static const Color emerald200 = Color(0xFFA7F3D0);
  static const Color emerald300 = Color(0xFF6EE7B7);
  static const Color emerald400 = Color(0xFF34D399);
  static const Color emerald500 = Color(0xFF10B981);
  static const Color emerald600 = Color(0xFF059669);
  static const Color emerald700 = Color(0xFF047857);
  static const Color emerald800 = Color(0xFF065F46);
  static const Color emerald900 = Color(0xFF064E3B);
  static const Color emerald950 = Color(0xFF022C22);

  static const Color cyan50 = Color(0xFFECFEFF);
  static const Color cyan100 = Color(0xFFCFFAFE);
  static const Color cyan200 = Color(0xFFA5F3FC);
  static const Color cyan300 = Color(0xFF67E8F9);
  static const Color cyan400 = Color(0xFF22D3EE);
  static const Color cyan500 = Color(0xFF06B6D4);
  static const Color cyan600 = Color(0xFF0891B2);
  static const Color cyan700 = Color(0xFF0E7490);
  static const Color cyan800 = Color(0xFF155E75);
  static const Color cyan900 = Color(0xFF164E63);
  static const Color cyan950 = Color(0xFF083344);

  static const Color violet50 = Color(0xFFF5F3FF);
  static const Color violet100 = Color(0xFFEDE9FE);
  static const Color violet200 = Color(0xFFDDD6FE);
  static const Color violet300 = Color(0xFFC4B5FD);
  static const Color violet400 = Color(0xFFA78BFA);
  static const Color violet500 = Color(0xFF8B5CF6);
  static const Color violet600 = Color(0xFF7C3AED);
  static const Color violet700 = Color(0xFF6D28D9);
  static const Color violet800 = Color(0xFF5B21B6);
  static const Color violet900 = Color(0xFF4C1D95);
  static const Color violet950 = Color(0xFF2E1065);

  static const Color amber50 = Color(0xFFFFFBEB);
  static const Color amber100 = Color(0xFFFEF3C7);
  static const Color amber200 = Color(0xFFFDE68A);
  static const Color amber300 = Color(0xFFFCD34D);
  static const Color amber400 = Color(0xFFFBBF24);
  static const Color amber500 = Color(0xFFF59E0B);
  static const Color amber600 = Color(0xFFD97706);
  static const Color amber700 = Color(0xFFB45309);
  static const Color amber800 = Color(0xFF92400E);
  static const Color amber900 = Color(0xFF78350F);
  static const Color amber950 = Color(0xFF451A03);

  static const Color red50 = Color(0xFFFEF2F2);
  static const Color red100 = Color(0xFFFEE2E2);
  static const Color red200 = Color(0xFFFECACA);
  static const Color red300 = Color(0xFFFCA5A5);
  static const Color red400 = Color(0xFFF87171);
  static const Color red500 = Color(0xFFEF4444);
  static const Color red600 = Color(0xFFDC2626);
  static const Color red700 = Color(0xFFB91C1C);
  static const Color red800 = Color(0xFF991B1B);
  static const Color red900 = Color(0xFF7F1D1D);
  static const Color red950 = Color(0xFF450A0A);
}

/// Resolve semantic roles at build time so a change of appearance updates
/// the surface, foreground and border colors together.
enum ArcaneColor {
  // Primary colors
  primary,
  primaryForeground,
  secondary,
  secondaryForeground,
  accent,
  accentForeground,

  // Semantic colors
  success,
  successForeground,
  warning,
  warningForeground,
  error,
  errorForeground,
  info,
  infoForeground,
  destructive,
  destructiveForeground,

  // Surface colors
  background,
  foreground,
  card,
  cardForeground,
  muted,
  mutedForeground,
  border,

  // Special colors
  ring,
  input,
  popover,
  popoverForeground,

  // Neon colors
  neonPink,
  neonCyan,
  neonPurple,
  neonGreen,
  neonOrange,
  neonBlue,
  neonRed,
  neonYellow,
  neonLime,
  neonMagenta,
  neonTeal,
  neonIndigo,
  neonAmber,
  neonRose,
  neonSky,
  neonViolet,
  neonEmerald,
  neonFuchsia,
  neonCoral,
  neonMint,

  // Game brand colors
  gameMinecraft,
  gameRust,
  gameArk,
  gameValheim,
  gameCs2,
  gameTerraria,
  gameHytale,
  gamePalworld,
  gameSatisfactory,
  gameEnshrouded,

  // Platform brand colors
  brandDiscord,
  brandTwitch,
  brandYoutube,
  brandGithub,
  brandSteam,
  brandPatreon,
  brandTwitter,
  brandReddit,
  brandSpotify,
  brandSlack,

  // Utility colors
  white,
  black,
  transparent;

  Color resolve(ArcaneTheme theme) {
    final palette = theme.colors;
    final roles = palette.roles;
    return Color(switch (this) {
      primary => palette.accent,
      primaryForeground => palette.onAccent,
      secondary => palette.fill(ButtonVariant.secondary),
      secondaryForeground => palette.foreground(ButtonVariant.secondary),
      accent => roles?.accent ?? palette.accent,
      accentForeground => roles?.accentForeground ?? palette.onAccent,
      success => palette.fill(ButtonVariant.success),
      successForeground => palette.foreground(ButtonVariant.success),
      warning => palette.fill(ButtonVariant.warning),
      warningForeground => palette.foreground(ButtonVariant.warning),
      error || destructive => palette.fill(ButtonVariant.destructive),
      errorForeground ||
      destructiveForeground => palette.foreground(ButtonVariant.destructive),
      info => palette.fill(ButtonVariant.info),
      infoForeground => palette.foreground(ButtonVariant.info),
      background => palette.background,
      foreground => palette.ink,
      card => palette.surface,
      cardForeground => roles?.cardForeground ?? palette.ink,
      muted => roles?.muted ?? palette.surface,
      mutedForeground => palette.muted,
      border => theme.borderColor,
      ring => palette.focusRing,
      input => roles?.input ?? theme.borderColor,
      popover => roles?.popover ?? palette.surface,
      popoverForeground => roles?.popoverForeground ?? palette.ink,
      neonPink => 0xffec4899,
      neonCyan => 0xff06b6d4,
      neonPurple => 0xff8b5cf6,
      neonGreen => 0xff10b981,
      neonOrange => 0xfff97316,
      neonBlue => 0xff3b82f6,
      neonRed => 0xffef4444,
      neonYellow => 0xfffacc15,
      neonLime => 0xff84cc16,
      neonMagenta => 0xffd946ef,
      neonTeal => 0xff14b8a6,
      neonIndigo => 0xff6366f1,
      neonAmber => 0xfff59e0b,
      neonRose => 0xfff43f5e,
      neonSky => 0xff0ea5e9,
      neonViolet => 0xffa855f7,
      neonEmerald => 0xff34d399,
      neonFuchsia => 0xffe879f9,
      neonCoral => 0xfffb7185,
      neonMint => 0xff6ee7b7,
      gameMinecraft => 0xff62b247,
      gameRust => 0xffce422b,
      gameArk => 0xff6ec8e4,
      gameValheim => 0xffd4a843,
      gameCs2 => 0xffde9b35,
      gameTerraria => 0xff29a629,
      gameHytale => 0xff1ab4d6,
      gamePalworld => 0xff56c5d0,
      gameSatisfactory => 0xffe07c39,
      gameEnshrouded => 0xffc4a35a,
      brandDiscord => 0xff5865f2,
      brandTwitch => 0xff9146ff,
      brandYoutube => 0xffff0000,
      brandGithub => 0xff24292e,
      brandSteam => 0xff1b2838,
      brandPatreon => 0xffff424d,
      brandTwitter => 0xff1da1f2,
      brandReddit => 0xffff4500,
      brandSpotify => 0xff1db954,
      brandSlack => 0xff4a154b,
      white => 0xffffffff,
      black => 0xff000000,
      transparent => 0,
    });
  }
}

enum BorderColor {
  standard,
  subtle,
  medium,
  light,
  ring,
  accent,
  success,
  warning,
  error,
  info,
  transparent,
  outline,
  outlineVariant;

  Color resolve(ArcaneTheme theme) => switch (this) {
    standard || outline => ArcaneColor.border.resolve(theme),
    subtle || outlineVariant => ArcaneColor.input.resolve(theme),
    medium => ArcaneColor.foreground.resolve(theme).withOpacity(.1),
    light => ArcaneColor.foreground.resolve(theme).withOpacity(.15),
    ring => ArcaneColor.ring.resolve(theme),
    accent => ArcaneColor.primary.resolve(theme),
    success => ArcaneColor.success.resolve(theme),
    warning => ArcaneColor.warning.resolve(theme),
    error => ArcaneColor.error.resolve(theme),
    info => ArcaneColor.info.resolve(theme),
    transparent => Colors.transparent,
  };
}
