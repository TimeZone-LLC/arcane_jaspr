import 'package:arcane_ui/src/colors.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// Logical spacing. Unlike a layout gap these values also suit outer padding.
enum Spacing {
  none(0),
  xs(4),
  sm(8),
  md(16),
  lg(24),
  xl(32),
  xxl(48),
  xxxl(64),
  huge(96),
  massive(120);

  final double value;
  const Spacing(this.value);
  EdgeInsets get insets => EdgeInsets.all(value);
  String get css => value == 0 ? '0' : '${value.toInt()}px';
}

enum Opacity {
  transparent(0),
  faint(.1),
  light(.25),
  half(.5),
  muted(.75),
  high(.9),
  full(1),
  disabled(.5),
  hoverOverlay(.04),
  pressOverlay(.08);

  final double value;
  const Opacity(this.value);
  Color apply(Color color) => color.withAlpha((color.alpha * value).round());
}

enum BorderWidth {
  none(0),
  hairline(1),
  thin(1),
  medium(2),
  thick(3),
  heavy(4);

  final double pixels;
  const BorderWidth(this.pixels);

  /// A zero-width border in Flutter can still draw a hairline.
  Border? resolve(
    ArcaneTheme theme, {
    BorderColor color = BorderColor.standard,
    bool dashed = false,
  }) => this == none
      ? null
      : Border.all(color: color.resolve(theme), width: pixels, dashed: dashed);
}

enum MinWidth {
  none(0),
  touchTarget(44),
  sm(100),
  md(200),
  lg(300);

  final double pixels;
  const MinWidth(this.pixels);
}

enum MaxWidth {
  none,
  card,
  form,
  text,
  narrowText,
  narrow,
  content,
  container,
  full;

  /// Use the parent width for a percentage, not the viewport width.
  double resolve(double available) => switch (this) {
    none => double.infinity,
    card => 400,
    form => 480,
    text => 680,
    narrowText => 560,
    narrow => 800,
    content => 1024,
    container => 1280,
    full => available,
  };
}

enum MaxHeight {
  none,
  sm,
  md,
  lg,
  codeBlock,
  xl,
  modal,
  screen;

  double resolve(double viewportHeight) => switch (this) {
    none => double.infinity,
    sm => 200,
    md => 300,
    lg => 400,
    codeBlock => 500,
    xl => 600,
    modal => viewportHeight * .8,
    screen => viewportHeight,
  };
}

enum Transition {
  none,
  fast,
  normal,
  slow,
  bounce,
  allFast,
  allNormal,
  allSlow,
  colors,
  transform,
  opacity,
  shadow;

  /// Returns the original duration and easing. The caller selects which
  /// property to animate and can disable nonessential motion for this theme.
  MotionTiming resolve(ArcaneTheme theme) {
    if (theme.reducedMotion || this == none) return MotionTiming.none;
    return switch (this) {
      fast || allFast => const MotionTiming(Duration(milliseconds: 150)),
      slow || allSlow => const MotionTiming(Duration(milliseconds: 300)),
      bounce => const MotionTiming(Duration(milliseconds: 300), Easing.bounce),
      _ => const MotionTiming(Duration(milliseconds: 200)),
    };
  }
}

enum Elevation {
  none,
  xs,
  sm,
  md,
  lg,
  xl;

  /// Resolve depth with the theme's shadow color and edge treatment.
  BoxShadow? resolve(ArcaneTheme theme) {
    if (this == none || theme.surfaceStyle == SurfaceStyle.plain) return null;
    final depth = switch (this) {
      none => 0.0,
      xs => 1.0,
      sm => 2.0,
      md => 3.0,
      lg => 6.0,
      xl => 12.0,
    };
    final hard =
        theme.surfaceStyle == SurfaceStyle.bold ||
        theme.surfaceStyle == SurfaceStyle.classic;
    return BoxShadow(
      color: Color(theme.shadowColor),
      offsetX: hard ? depth : 0,
      offsetY: depth,
      blurRadius: hard ? 0 : depth * 2,
    );
  }
}

/// A reusable, typed surface. Apply [wrap] inside build with the active
/// theme to include the padding and the full border on either host.
class ArcaneDecoration {
  final Color? color;
  final Radius? borderRadius;
  final Border? border;
  final EdgeInsets? padding;
  final Elevation? elevation;

  const ArcaneDecoration({
    this.color,
    this.borderRadius,
    this.border,
    this.padding,
    this.elevation,
  });

  ArcaneDecoration copyWith({
    Color? color,
    Radius? borderRadius,
    Border? border,
    EdgeInsets? padding,
    Elevation? elevation,
  }) => ArcaneDecoration(
    color: color ?? this.color,
    borderRadius: borderRadius ?? this.borderRadius,
    border: border ?? this.border,
    padding: padding ?? this.padding,
    elevation: elevation ?? this.elevation,
  );

  BoxDecoration resolve(ArcaneTheme theme) {
    final shadow = elevation?.resolve(theme);
    return BoxDecoration(
      color: color,
      borderRadius: borderRadius,
      border: border,
      boxShadow: shadow == null ? null : [shadow],
    );
  }

  Container wrap(ArcaneTheme theme, {required Widget child, Key? key}) =>
      Container(
        key: key,
        padding: padding,
        decoration: resolve(theme),
        child: child,
      );
}
