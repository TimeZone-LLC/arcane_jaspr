# arcane_ui_theme

Adaptive design tokens, color contrast checks and viewport policies for Arcane UI themes on web and Flutter.

Choose `ArcaneTheme.shadcn` or supply an `ArcaneTheme` with an explicit compact column count. Set `darkColors` to retain your palette in dark mode. `highContrastColors` takes priority when both preferences are active. Run `validateThemes([theme])` to check every preference combination, including reduced motion. Check target sizes and overflow on real hosts before distributing a theme.

## Custom themes

```dart
const seed = ThemeSeed(primary: 0xff2563eb);
final ocean = ArcaneTheme(
  'Ocean',
  columns: const Adaptive(compact: 1, medium: 2),
  colors: Palette.fromSeed(seed),
  darkColors: Palette.fromSeed(seed.toDark()),
  controls: const ControlConfig(heightMd: 52, heightLg: 60, fontSize: 16),
  motion: const MotionConfig(
    fast: MotionTiming(Duration(milliseconds: 90), Easing.easeIn),
  ),
);
```

Run `validateThemes([ocean])` and review any reported contrast, dimension or timing errors. Pass opaque ARGB colors. Supply a full `ThemePalette` through `Palette.fromThemePalette` when your application already has the generated roles.

`ControlConfig` sets minimum heights, horizontal padding, type size and label spacing. The theme's target height takes priority over smaller heights. Presets retain their existing sizing when controls are omitted. `MotionConfig` sets separate press, release, dialog and sheet timings. Use `theme.preferences(reduceMotion: true).transitions` to resolve all four to zero duration.

This preview targets Dart 3.13. Use matching preview versions across the shared app and hosts. The Windows x64 preview was cross-compiled and exercised under Wine. Native Windows and physical phone verification remain open.
