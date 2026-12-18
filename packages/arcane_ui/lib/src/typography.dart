import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart' show Border, EdgeInsets;
import 'package:arcane_ui_theme/arcane_ui_theme.dart';
import 'package:characters/characters.dart';
import 'package:meta/meta.dart';

enum FontSize {
  xxs(.625),
  xs(.75),
  sm(.875),
  md(.9375),
  base(1),
  lg(1.125),
  xl(1.25),
  xl2(1.5),
  xl3(2),
  xl4(2.5),
  xl5(3),
  hero(3.5),
  mega(4.5),
  inherit(1);

  final double scale;
  const FontSize(this.scale);
}

enum LineHeight {
  none(1),
  tight(1.1),
  snug(1.25),
  normal(1.5),
  relaxed(1.625),
  loose(2);

  final double scale;
  const LineHeight(this.scale);
}

enum LetterSpacing {
  tighter(-.05),
  tight(-.025),
  normal(0),
  wide(.025),
  wider(.05),
  widest(.2);

  final double em;
  const LetterSpacing(this.em);
}

enum FontWeight {
  w100,
  w200,
  w300,
  w400,
  w500,
  w600,
  w700,
  w800,
  w900;

  int get value => (index + 1) * 100;
  static const normal = w400, bold = w700;
}

enum TextAlign { left, right, center, justify, start, end }

enum TextDecoration { none, underline, overline, lineThrough }

enum TextTransform { none, uppercase, lowercase, capitalize }

enum FontFamily { sans, heading, mono, inherit }

enum FontStyle { normal, italic, oblique }

enum TextOverflow { clip, ellipsis, visible }

enum WhiteSpace { normal, nowrap, pre, preWrap, preLine, breakSpaces }

enum TextRole {
  inline,
  paragraph,
  title,
  section,
  subsection,
  minorHeading,
  code,
}

enum TextColor {
  primary,
  secondary,
  muted,
  mutedForeground,
  subtle,
  faint,
  accent,
  accentForeground,
  success,
  successForeground,
  warning,
  warningForeground,
  error,
  errorForeground,
  info,
  infoForeground,
  onPrimary,
  onSecondary,
  onBackground,
  onSurface,
  onSurfaceVariant,
  cardForeground,
  inputForeground,
  tooltipForeground,
  white,
  black,
  inherit,
  brandPrimary,
  brand,
  brandSecondary,
  star;

  int resolve(Palette p) => switch (this) {
    secondary => p.roles?.cardForeground ?? p.ink,
    muted || mutedForeground || subtle || faint || onSurfaceVariant => p.muted,
    accent || brandPrimary || brand => p.textInk(p.accent),
    brandSecondary => p.muted,
    onPrimary || accentForeground || tooltipForeground => p.onAccent,
    success => p.textInk(p.fill(ButtonVariant.success)),
    warning || star => p.textInk(p.fill(ButtonVariant.warning)),
    error => p.textInk(p.fill(ButtonVariant.destructive)),
    info => p.textInk(p.fill(ButtonVariant.info)),
    white => 0xffffffff,
    successForeground => p.foreground(ButtonVariant.success),
    warningForeground => p.foreground(ButtonVariant.warning),
    errorForeground => p.foreground(ButtonVariant.destructive),
    infoForeground => p.foreground(ButtonVariant.info),
    black => 0xff000000,
    _ => p.ink,
  };
}

@immutable
class Color {
  final int value;

  const Color(this.value);

  const Color.fromARGB(int a, int r, int g, int b)
    : value =
          (((a & 0xff) << 24) |
              ((r & 0xff) << 16) |
              ((g & 0xff) << 8) |
              ((b & 0xff) << 0)) &
          0xFFFFFFFF;

  const Color.fromRGBO(int r, int g, int b, double opacity)
    : value =
          ((((opacity * 0xff ~/ 1) & 0xff) << 24) |
              ((r & 0xff) << 16) |
              ((g & 0xff) << 8) |
              ((b & 0xff) << 0)) &
          0xFFFFFFFF;

  int get alpha => (0xff000000 & value) >> 24;
  int get red => (0x00ff0000 & value) >> 16;
  int get green => (0x0000ff00 & value) >> 8;
  int get blue => (0x000000ff & value) >> 0;

  double get opacity => alpha / 0xFF;

  Color withOpacity(double opacity) {
    assert(opacity >= 0.0 && opacity <= 1.0);
    return withAlpha((255.0 * opacity).round());
  }

  Color withAlpha(int a) {
    return Color.fromARGB(a, red, green, blue);
  }

  String get hex {
    final String r = red.toRadixString(16).padLeft(2, '0');
    final String g = green.toRadixString(16).padLeft(2, '0');
    final String b = blue.toRadixString(16).padLeft(2, '0');
    if (alpha == 255) {
      return '#$r$g$b';
    }
    final String a = alpha.toRadixString(16).padLeft(2, '0');
    return '#$r$g$b$a';
  }

  Color lighten([int amount = 10]) {
    final hsl = _toHsl();
    final lightness = (hsl[2] + amount / 100).clamp(0.0, 1.0);
    return _fromHsl(hsl[0], hsl[1], lightness);
  }

  Color darken([int amount = 10]) {
    final hsl = _toHsl();
    final lightness = (hsl[2] - amount / 100).clamp(0.0, 1.0);
    return _fromHsl(hsl[0], hsl[1], lightness);
  }

  Color spin(double degrees) {
    final hsl = _toHsl();
    final hue = (hsl[0] + degrees) % 360;
    return _fromHsl(hue < 0 ? hue + 360 : hue, hsl[1], hsl[2]);
  }

  double computeLuminance() => PaletteGenerator.relativeLuminance(value);

  List<double> _toHsl() {
    final r = red / 255;
    final g = green / 255;
    final b = blue / 255;
    final max = [r, g, b].reduce((a, b) => a > b ? a : b);
    final min = [r, g, b].reduce((a, b) => a < b ? a : b);
    final l = (max + min) / 2;

    if (max == min) {
      return [0, 0, l];
    }

    final d = max - min;
    final s = l > 0.5 ? d / (2 - max - min) : d / (max + min);

    double h;
    if (max == r) {
      h = ((g - b) / d + (g < b ? 6 : 0)) / 6;
    } else if (max == g) {
      h = ((b - r) / d + 2) / 6;
    } else {
      h = ((r - g) / d + 4) / 6;
    }

    return [h * 360, s, l];
  }

  static Color _fromHsl(double h, double s, double l) {
    if (s == 0) {
      final v = (l * 255).round();
      return Color.fromARGB(255, v, v, v);
    }

    double hue2rgb(double p, double q, double t) {
      if (t < 0) t += 1;
      if (t > 1) t -= 1;
      if (t < 1 / 6) return p + (q - p) * 6 * t;
      if (t < 1 / 2) return q;
      if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6;
      return p;
    }

    final q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    final p = 2 * l - q;
    final hNorm = h / 360;

    return Color.fromARGB(
      255,
      (hue2rgb(p, q, hNorm + 1 / 3) * 255).round(),
      (hue2rgb(p, q, hNorm) * 255).round(),
      (hue2rgb(p, q, hNorm - 1 / 3) * 255).round(),
    );
  }

  @override
  String toString() => 'Color(0x${value.toRadixString(16).padLeft(8, '0')})';

  @override
  bool operator ==(Object other) => other is Color && value == other.value;
  @override
  int get hashCode => value.hashCode;
}

@immutable
class TextStyle {
  final bool inherit;
  final Color? color;
  final Color? backgroundColor;
  final double? fontSize;
  final FontWeight? fontWeight;
  final FontStyle? fontStyle;
  final String? fontFamily;
  final List<String>? fontFamilyFallback;
  final double? letterSpacing;
  final double? wordSpacing;

  /// Use equal-width digits when available. A null value inherits the setting.
  final bool? tabularFigures;
  final double? height;
  final TextDecoration? decoration;
  final Color? decorationColor;
  final TextOverflow? overflow;

  const TextStyle({
    this.inherit = true,
    this.color,
    this.backgroundColor,
    this.fontSize,
    this.fontWeight,
    this.fontStyle,
    this.fontFamily,
    this.fontFamilyFallback,
    this.letterSpacing,
    this.wordSpacing,
    this.tabularFigures,
    this.height,
    this.decoration,
    this.decorationColor,
    this.overflow,
  });

  TextStyle copyWith({
    bool? inherit,
    Color? color,
    Color? backgroundColor,
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    String? fontFamily,
    List<String>? fontFamilyFallback,
    double? letterSpacing,
    double? wordSpacing,
    bool? tabularFigures,
    double? height,
    TextDecoration? decoration,
    Color? decorationColor,
    TextOverflow? overflow,
  }) => TextStyle(
    inherit: inherit ?? this.inherit,
    color: color ?? this.color,
    backgroundColor: backgroundColor ?? this.backgroundColor,
    fontSize: fontSize ?? this.fontSize,
    fontWeight: fontWeight ?? this.fontWeight,
    fontStyle: fontStyle ?? this.fontStyle,
    fontFamily: fontFamily ?? this.fontFamily,
    fontFamilyFallback: fontFamilyFallback ?? this.fontFamilyFallback,
    letterSpacing: letterSpacing ?? this.letterSpacing,
    wordSpacing: wordSpacing ?? this.wordSpacing,
    tabularFigures: tabularFigures ?? this.tabularFigures,
    height: height ?? this.height,
    decoration: decoration ?? this.decoration,
    decorationColor: decorationColor ?? this.decorationColor,
    overflow: overflow ?? this.overflow,
  );

  /// Applies the supplied non-null values, or replaces this style when detached.
  TextStyle merge(TextStyle? other) {
    if (other == null) return this;
    if (!other.inherit) return other;
    return copyWith(
      color: other.color,
      backgroundColor: other.backgroundColor,
      fontSize: other.fontSize,
      fontWeight: other.fontWeight,
      fontStyle: other.fontStyle,
      fontFamily: other.fontFamily,
      fontFamilyFallback: other.fontFamilyFallback,
      letterSpacing: other.letterSpacing,
      wordSpacing: other.wordSpacing,
      tabularFigures: other.tabularFigures,
      height: other.height,
      decoration: other.decoration,
      decorationColor: other.decorationColor,
      overflow: other.overflow,
    );
  }
}

class Text extends Widget {
  final String data;
  final FontSize? size;
  final FontWeight? weight;
  final TextColor? color;
  final TextAlign? textAlign;
  final LineHeight? lineHeight;
  final LetterSpacing? letterSpacing;
  final TextDecoration? decoration;
  final TextTransform? transform;
  final FontFamily? family;
  final FontStyle? fontStyle;
  final TextOverflow? overflow;
  final WhiteSpace? whiteSpace;
  final int? maxLines;
  final bool selectable, muted, heading;

  /// Hide purely decorative text such as box-drawing rules from screen readers.
  final bool excludeSemantics;
  final TextStyle? style;
  final bool? softWrap;
  final TextRole role;
  const Text(
    this.data, {
    this.size,
    this.weight,
    this.color,
    this.textAlign,
    this.lineHeight,
    this.letterSpacing,
    this.decoration,
    this.transform,
    this.family,
    this.fontStyle,
    this.overflow,
    this.whiteSpace,
    this.maxLines,
    this.selectable = true,
    this.excludeSemantics = false,
    this.style,
    this.softWrap,
    this.muted = false,
    this.heading = false,
    this.role = TextRole.inline,
    super.key,
  }) : assert(maxLines == null || maxLines > 0);
  const Text.pageTitle(
    String data, {
    TextColor? color = TextColor.primary,
    TextAlign? textAlign,
    TextStyle? style,
    bool? softWrap,
    Key? key,
  }) : this(
         data,
         color: color,
         textAlign: textAlign,
         style: style,
         softWrap: softWrap,
         key: key,
         size: FontSize.mega,
         weight: FontWeight.bold,
         lineHeight: LineHeight.tight,
         letterSpacing: LetterSpacing.tight,
         role: TextRole.title,
         heading: true,
       );
  const Text.sectionTitle(
    String data, {
    TextColor? color = TextColor.primary,
    TextAlign? textAlign,
    TextStyle? style,
    bool? softWrap,
    Key? key,
  }) : this(
         data,
         color: color,
         textAlign: textAlign,
         style: style,
         softWrap: softWrap,
         key: key,
         size: FontSize.hero,
         weight: FontWeight.bold,
         lineHeight: LineHeight.tight,
         role: TextRole.section,
         heading: true,
       );
  const Text.heading(
    String data, {
    TextColor? color = TextColor.primary,
    TextAlign? textAlign,
    TextStyle? style,
    bool? softWrap,
    Key? key,
  }) : this(
         data,
         color: color,
         textAlign: textAlign,
         style: style,
         softWrap: softWrap,
         key: key,
         size: FontSize.xl3,
         weight: FontWeight.bold,
         lineHeight: LineHeight.tight,
         role: TextRole.section,
         heading: true,
       );
  const Text.heading2(
    String data, {
    TextColor? color = TextColor.primary,
    TextAlign? textAlign,
    TextStyle? style,
    bool? softWrap,
    Key? key,
  }) : this(
         data,
         color: color,
         textAlign: textAlign,
         style: style,
         softWrap: softWrap,
         key: key,
         size: FontSize.xl2,
         weight: FontWeight.w600,
         lineHeight: LineHeight.snug,
         role: TextRole.subsection,
         heading: true,
       );
  const Text.heading3(
    String data, {
    TextColor? color = TextColor.primary,
    TextAlign? textAlign,
    TextStyle? style,
    bool? softWrap,
    Key? key,
  }) : this(
         data,
         color: color,
         textAlign: textAlign,
         style: style,
         softWrap: softWrap,
         key: key,
         size: FontSize.xl,
         weight: FontWeight.w600,
         lineHeight: LineHeight.snug,
         role: TextRole.minorHeading,
         heading: true,
       );
  const Text.subheading(
    String data, {
    TextColor? color = TextColor.secondary,
    TextAlign? textAlign,
    TextStyle? style,
    bool? softWrap,
    Key? key,
  }) : this(
         data,
         color: color,
         textAlign: textAlign,
         style: style,
         softWrap: softWrap,
         key: key,
         size: FontSize.lg,
         weight: FontWeight.w500,
         lineHeight: LineHeight.normal,
         role: TextRole.paragraph,
         heading: false,
       );
  const Text.body(
    String data, {
    TextColor? color = TextColor.muted,
    TextAlign? textAlign,
    TextStyle? style,
    bool? softWrap,
    Key? key,
  }) : this(
         data,
         color: color,
         textAlign: textAlign,
         style: style,
         softWrap: softWrap,
         key: key,
         size: FontSize.base,
         lineHeight: LineHeight.relaxed,
         role: TextRole.paragraph,
         heading: false,
       );
  const Text.bodyLarge(
    String data, {
    TextColor? color = TextColor.muted,
    TextAlign? textAlign,
    TextStyle? style,
    bool? softWrap,
    Key? key,
  }) : this(
         data,
         color: color,
         textAlign: textAlign,
         style: style,
         softWrap: softWrap,
         key: key,
         size: FontSize.lg,
         lineHeight: LineHeight.relaxed,
         role: TextRole.paragraph,
         heading: false,
       );
  const Text.bodySmall(
    String data, {
    TextColor? color = TextColor.muted,
    TextAlign? textAlign,
    TextStyle? style,
    bool? softWrap,
    Key? key,
  }) : this(
         data,
         color: color,
         textAlign: textAlign,
         style: style,
         softWrap: softWrap,
         key: key,
         size: FontSize.sm,
         lineHeight: LineHeight.normal,
         role: TextRole.paragraph,
         heading: false,
       );
  const Text.label(
    String data, {
    TextColor? color = TextColor.primary,
    TextAlign? textAlign,
    TextStyle? style,
    bool? softWrap,
    Key? key,
  }) : this(
         data,
         color: color,
         textAlign: textAlign,
         style: style,
         softWrap: softWrap,
         key: key,
         size: FontSize.sm,
         weight: FontWeight.w500,
         role: TextRole.inline,
         heading: false,
       );
  const Text.caption(
    String data, {
    TextColor? color = TextColor.subtle,
    TextAlign? textAlign,
    TextStyle? style,
    bool? softWrap,
    Key? key,
  }) : this(
         data,
         color: color,
         textAlign: textAlign,
         style: style,
         softWrap: softWrap,
         key: key,
         size: FontSize.xs,
         role: TextRole.inline,
         heading: false,
       );
  const Text.code(
    String data, {
    TextColor? color = TextColor.accent,
    TextAlign? textAlign,
    TextStyle? style,
    bool? softWrap,
    Key? key,
  }) : this(
         data,
         color: color,
         textAlign: textAlign,
         style: style,
         softWrap: softWrap,
         key: key,
         size: FontSize.sm,
         family: FontFamily.mono,
         role: TextRole.code,
         heading: false,
       );
  const Text.link(
    String data, {
    TextColor? color = TextColor.accent,
    TextAlign? textAlign,
    TextStyle? style,
    bool? softWrap,
    Key? key,
  }) : this(
         data,
         color: color,
         textAlign: textAlign,
         style: style,
         softWrap: softWrap,
         key: key,
         decoration: TextDecoration.none,
         role: TextRole.inline,
         heading: false,
       );
  const Text.truncated(
    String data, {
    FontSize? size,
    FontWeight? weight,
    TextColor? color,
    TextAlign? textAlign,
    TextStyle? style,
    bool? softWrap,
    Key? key,
  }) : this(
         data,
         size: size,
         weight: weight,
         color: color,
         textAlign: textAlign,
         style: style,
         softWrap: softWrap,
         key: key,
         overflow: TextOverflow.ellipsis,
         whiteSpace: WhiteSpace.nowrap,
         maxLines: 1,
         role: TextRole.inline,
         heading: false,
       );

  String get displayed {
    return switch (transform) {
      TextTransform.uppercase => data.toUpperCase(),
      TextTransform.lowercase => data.toLowerCase(),
      TextTransform.capitalize => data.replaceAllMapped(RegExp(r'\S+'), (
        match,
      ) {
        final letters = match[0]!.characters;
        return letters.first.toUpperCase() + letters.skip(1).toString();
      }),
      _ => data,
    };
  }

  bool get wrap =>
      whiteSpace != WhiteSpace.nowrap &&
      whiteSpace != WhiteSpace.pre &&
      softWrap != false;
  TextStyle resolve(ArcaneTheme theme) {
    // Inline labels inherit the line spacing of their component sheet.
    final sheet = theme.controls?.buttonStyle;
    final plain =
        sheet != null &&
        role == TextRole.inline &&
        !heading &&
        size == null &&
        style == null;
    // The component sheets style heading2/3 as h3/h4. The display
    // typeface belongs to page titles and article headings.
    final subsection =
        sheet != null &&
        ((role == TextRole.subsection && size == FontSize.xl2) ||
            (role == TextRole.minorHeading && size == FontSize.xl)) &&
        heading &&
        family == null;
    final tracking = !subsection
        ? null
        : switch (sheet) {
            ButtonStyleId.minimalism => -.045,
            ButtonStyleId.neubrutalism || ButtonStyleId.neucomic => -.02,
            _ => null,
          };
    final pixels =
        style?.fontSize ??
        (size == null && heading
            ? theme.headingSize
            : theme.bodySize * (size?.scale ?? 1));
    // Win95 uses window text for paragraphs, including color swatches.
    // Explicit TextStyle overrides still apply in the merge below.
    final windowText =
        sheet == ButtonStyleId.win95 &&
        role == TextRole.paragraph &&
        (color == TextColor.muted ||
            color == TextColor.onPrimary ||
            color == TextColor.infoForeground);
    final base = TextStyle(
      color: Color(
        windowText
            ? theme.colors.ink
            : color?.resolve(theme.colors) ??
                  (muted ? theme.colors.muted : theme.colors.ink),
      ),
      fontSize: pixels,
      fontWeight: weight ?? (heading ? FontWeight.bold : FontWeight.normal),
      height:
          lineHeight?.scale ??
          (plain
              ? switch (sheet) {
                  ButtonStyleId.neucomic => 1.5,
                  ButtonStyleId.neubrutalism => 1.7,
                  _ => 1.6,
                }
              : null),
      fontFamily: switch (family) {
        FontFamily.mono => theme.fonts?.mono ?? 'monospace',
        FontFamily.sans => theme.fonts?.sans ?? 'sans-serif',
        FontFamily.heading => theme.fonts?.headingOrSans ?? theme.font,
        null when subsection && sheet != ButtonStyleId.neubrutalism =>
          theme.font,
        null when heading => theme.fonts?.headingOrSans ?? theme.font,
        _ => theme.font,
      },
      letterSpacing: (letterSpacing?.em ?? tracking) == null
          ? null
          : pixels * (letterSpacing?.em ?? tracking!),
      decoration: decoration,
      fontStyle: fontStyle,
    );
    return base
        .merge(style)
        .copyWith(
          overflow:
              overflow ??
              style?.overflow ??
              (maxLines == null ? null : TextOverflow.ellipsis),
        );
  }
}

class TextSpan extends Text {
  /// Inline decoration leaves the original characters intact for selection.
  final EdgeInsets? padding;
  final Border? border;
  final double borderRadius;
  bool get decorated => padding != null || border != null || borderRadius > 0;

  const TextSpan(
    super.data, {
    super.size,
    super.weight,
    super.color,
    super.decoration,
    super.family,
    super.fontStyle,
    super.style,
    super.role,
    this.padding,
    this.border,
    this.borderRadius = 0,
    super.key,
  }) : assert(borderRadius >= 0 && borderRadius < double.infinity);
  String get text => data;
}

class RichText extends Widget {
  final List<Widget> children;
  final TextStyle? style;
  final TextRole role;
  const RichText({
    required this.children,
    this.style,
    this.role = TextRole.inline,
    super.key,
  });
}
