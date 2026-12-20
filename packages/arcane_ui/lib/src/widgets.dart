import 'dart:typed_data';

import 'package:arcane_ui/src/art.dart';

import 'package:arcane_ui/src/grid.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/navigation.dart';
import 'package:arcane_ui/src/typography.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

export 'package:arcane_ui/src/typography.dart';

part 'flex_style.dart';

enum Axis { horizontal, vertical }

enum MainAxisAlignment {
  start,
  end,
  center,
  spaceBetween,
  spaceAround,
  spaceEvenly;

  String get css => switch (this) {
    start => 'flex-start',
    end => 'flex-end',
    center => 'center',
    spaceBetween => 'space-between',
    spaceAround => 'space-around',
    spaceEvenly => 'space-evenly',
  };
}

enum CrossAxisAlignment {
  start,
  end,
  center,
  stretch,
  baseline;

  String get css => switch (this) {
    start => 'flex-start',
    end => 'flex-end',
    _ => name,
  };

  // Horizontal writing has no shared text baseline across a vertical stack.
  CrossAxisAlignment forAxis(Axis axis) =>
      axis == Axis.vertical && this == baseline ? start : this;
}

enum MainAxisSize {
  min,
  max;

  String get css => this == max ? '1' : '0';
}

enum FlexFit { tight, loose }

enum WrapAlignment {
  start,
  end,
  center,
  spaceBetween,
  spaceAround,
  spaceEvenly,
}

enum WrapCrossAlignment { start, end, center }

enum Gap {
  none(0),
  xs(4),
  sm(8),
  md(16),
  lg(24),
  xl(32),
  xxl(48),
  xxxl(64);

  final double value;
  const Gap(this.value);
  String get css => value == 0 ? '0' : '${value.toInt()}px';
}

enum Alignment {
  topLeft,
  topCenter,
  topRight,
  centerLeft,
  center,
  centerRight,
  bottomLeft,
  bottomCenter,
  bottomRight,
}

class EdgeInsets {
  final double left, top, right, bottom;
  const EdgeInsets.fromLTRB(this.left, this.top, this.right, this.bottom);
  const EdgeInsets.all(double value)
    : this.fromLTRB(value, value, value, value);
  const EdgeInsets.symmetric({double horizontal = 0, double vertical = 0})
    : this.fromLTRB(horizontal, vertical, horizontal, vertical);
  const EdgeInsets.only({
    double left = 0,
    double top = 0,
    double right = 0,
    double bottom = 0,
  }) : this.fromLTRB(left, top, right, bottom);
  static const zero = EdgeInsets.all(0);
}

class BoxConstraints {
  /// Browser layout viewport in CSS pixels, including any scrollbar gutter.
  /// Use [maxWidth] for the space available to this widget.
  final double? viewportWidth;
  final double minWidth,
      minHeight,
      maxWidth,
      maxHeight,
      keyboardInset,
      textScale;
  const BoxConstraints({
    this.viewportWidth,
    this.minWidth = 0,
    this.minHeight = 0,
    this.maxWidth = double.infinity,
    this.maxHeight = double.infinity,
    this.keyboardInset = 0,
    this.textScale = 1,
  }) : assert(maxWidth >= minWidth && maxHeight >= minHeight);
  const BoxConstraints.tight(double width, double height)
    : this(
        minWidth: width,
        maxWidth: width,
        minHeight: height,
        maxHeight: height,
      );
  const BoxConstraints.expand({double? width, double? height})
    : this.tight(width ?? double.infinity, height ?? double.infinity);
  WidthClass get category => WidthClass.at(maxWidth);
  bool get landscape => maxWidth > maxHeight;
}

class LayoutBuilder extends Widget {
  final Widget Function(BuildContext, BoxConstraints) builder;
  const LayoutBuilder({required this.builder, super.key});
}

class ResponsiveBuilder extends StatelessWidget {
  final Widget Function(BuildContext, WidthClass) builder;
  const ResponsiveBuilder({required this.builder, super.key});
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (c, b) => builder(c, b.category));
}

class Flex extends Widget {
  final Axis direction;
  final List<Widget> children;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;
  final double spacing;
  final Gap? gapSize;
  final ArcaneStyleData? style;

  FlexDirection get effectiveDirection =>
      style?.flexDirection ??
      (direction == Axis.horizontal ? FlexDirection.row : FlexDirection.column);
  MainAxisAlignment get effectiveMainAxisAlignment =>
      style?._main ?? mainAxisAlignment;
  CrossAxisAlignment get effectiveCrossAxisAlignment =>
      (style?._cross ?? crossAxisAlignment).forAxis(effectiveDirection.axis);
  double get effectiveSpacing {
    final physical = effectiveDirection.axis == Axis.horizontal
        ? style?.columnGap
        : style?.rowGap;
    return (physical ?? style?.gap ?? gapSize)?.value ?? spacing;
  }

  const Flex({
    this.gapSize,
    this.style,
    required this.direction,
    this.children = const [],
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.mainAxisSize = MainAxisSize.max,
    this.spacing = 0,
    super.key,
  }) : assert(spacing >= 0);
}

class Row extends Flex {
  const Row({
    super.children,
    super.style,
    super.mainAxisAlignment,
    super.crossAxisAlignment,
    super.mainAxisSize,
    super.spacing,
    super.gapSize,
    super.key,
  }) : super(direction: Axis.horizontal);
}

class Column extends Flex {
  const Column({
    super.children,
    super.style,
    super.mainAxisAlignment,
    super.crossAxisAlignment,
    super.mainAxisSize,
    super.spacing,
    super.gapSize,
    super.key,
  }) : super(direction: Axis.vertical);
}

class Wrap extends Widget {
  final List<Widget> children;
  final Axis direction;
  final double spacing, runSpacing;
  final WrapAlignment alignment, runAlignment;
  final WrapCrossAlignment crossAxisAlignment;
  final bool reverse;
  const Wrap({
    this.alignment = WrapAlignment.start,
    this.runAlignment = WrapAlignment.start,
    this.crossAxisAlignment = WrapCrossAlignment.start,
    this.reverse = false,
    this.children = const [],
    this.direction = Axis.horizontal,
    this.spacing = 0,
    this.runSpacing = 0,
    super.key,
  }) : assert(spacing >= 0 && runSpacing >= 0);

  /// Keeps gaps on their physical axes when [direction] changes.
  /// A null row or column gap inherits [gap]. Explicit zero removes it.
  const Wrap.gaps({
    this.direction = Axis.horizontal,
    double gap = 0,
    double? rowGap,
    double? columnGap,
    this.alignment = WrapAlignment.start,
    this.runAlignment = WrapAlignment.start,
    this.crossAxisAlignment = WrapCrossAlignment.start,
    this.reverse = false,
    this.children = const [],
    super.key,
  }) : assert(gap >= 0),
       assert(rowGap == null || rowGap >= 0),
       assert(columnGap == null || columnGap >= 0),
       spacing = (direction == Axis.horizontal ? columnGap : rowGap) ?? gap,
       runSpacing = (direction == Axis.horizontal ? rowGap : columnGap) ?? gap;
}

class Flexible extends Widget {
  final Widget child;
  final int flex;
  final FlexFit fit;
  const Flexible({
    required this.child,
    this.flex = 1,
    this.fit = FlexFit.loose,
    super.key,
  }) : assert(flex >= 0);
}

class Expanded extends Flexible {
  const Expanded({required super.child, super.flex, super.key})
    : super(fit: FlexFit.tight);
}

class Spacer extends Expanded {
  const Spacer({super.flex, super.key}) : super(child: const SizedBox.shrink());
}

class Stack extends Widget {
  final List<Widget> children;

  /// Override the host default when a positioned child extends past the stack.
  final bool? clipOverflow;
  const Stack({this.children = const [], this.clipOverflow, super.key});
}

class Positioned extends Widget {
  final double? left, top, right, bottom, width, height;
  final Widget child;
  const Positioned.fill({
    required Widget child,
    double? top = 0,
    double? right = 0,
    double? bottom = 0,
    double? left = 0,
    Key? key,
  }) : this(
         top: top,
         right: right,
         bottom: bottom,
         left: left,
         child: child,
         key: key,
       );
  const Positioned({
    this.left,
    this.top,
    this.right,
    this.bottom,
    this.width,
    this.height,
    required this.child,
    super.key,
  });
}

class Align extends Widget {
  final Alignment alignment;
  final Widget child;
  const Align({
    this.alignment = Alignment.center,
    required this.child,
    super.key,
  });
}

class Center extends Align {
  const Center({required super.child, super.key});
}

class AspectRatio extends Widget {
  final double aspectRatio;
  final Widget child;
  const AspectRatio({required this.aspectRatio, required this.child, super.key})
    : assert(aspectRatio > 0);
}

enum Radius {
  none(0),
  xs(4),
  sm(6),
  md(8);

  final double pixels;
  const Radius(this.pixels);
  double resolve(ArcaneTheme theme) => switch (this) {
    none => 0,
    xs => theme.radii?.xs ?? pixels,
    sm => theme.radii?.sm ?? pixels,
    md => theme.radii?.md ?? pixels,
  };
}

class Border {
  final Color color;
  final double width;
  final bool dashed;
  const Border({required this.color, this.width = 1, this.dashed = false})
    : assert(width >= 0 && width < double.infinity);
  const Border.all({
    required Color color,
    double width = 1,
    bool dashed = false,
  }) : this(color: color, width: width, dashed: dashed);
}

class BoxShadow {
  final Color color;
  final double blurRadius, spreadRadius, offsetX, offsetY;
  const BoxShadow({
    this.color = const Color(0x33000000),
    this.blurRadius = 0,
    this.spreadRadius = 0,
    this.offsetX = 0,
    this.offsetY = 0,
  }) : assert(blurRadius >= 0 && blurRadius < double.infinity);
}

class BoxDecoration {
  final Color? color;
  final Radius? borderRadius;
  final Border? border;
  final List<BoxShadow>? boxShadow;
  const BoxDecoration({
    this.color,
    this.borderRadius,
    this.border,
    this.boxShadow,
  });
}

class Container extends Widget {
  final Widget? child;
  final EdgeInsets? margin, padding;
  final double? width, height;
  final Color? color;
  final Alignment? alignment;
  final BoxConstraints? constraints;
  final BoxDecoration? decoration;
  const Container({
    this.child,
    this.width,
    this.height,
    this.color,
    this.alignment,
    this.margin,
    this.padding,
    this.constraints,
    this.decoration,
    super.key,
  }) : assert(color == null || decoration == null);
}

class SizedBox extends Container {
  const SizedBox({super.child, super.width, super.height, super.key});
  const SizedBox.shrink({super.child, super.key}) : super(width: 0, height: 0);
  const SizedBox.expand({super.child, super.key})
    : super(width: double.infinity, height: double.infinity);
}

class Padding extends Container {
  const Padding({required EdgeInsets padding, required Widget child, super.key})
    : super(padding: padding, child: child);
}

class SafeArea extends Widget {
  final Widget child;
  const SafeArea({required this.child, super.key});
}

class SingleChildScrollView extends Widget {
  final Widget child;
  final Axis scrollDirection;
  const SingleChildScrollView({
    required this.child,
    this.scrollDirection = Axis.vertical,
    super.key,
  });
}

class ListView extends Widget {
  final IndexedWidgetBuilder itemBuilder;
  final int itemCount, overscan;
  final double itemExtent, height;
  final double scrollTop;
  final ValueChanged<double>? onScroll;
  const ListView.builder({
    required this.itemBuilder,
    required this.itemCount,
    this.overscan = 2,
    this.scrollTop = 0,
    this.onScroll,
    required this.itemExtent,
    required this.height,
    super.key,
  }) : assert(itemExtent > 0 && height > 0 && itemCount >= 0 && overscan >= 0);

  /// Compute the same bounds during server rendering and after a filter.
  double clampOffset(double offset, {double? viewportHeight}) {
    final limit = itemExtent * itemCount - (viewportHeight ?? height);
    if (limit <= 0 || offset.isNaN) return 0;
    return offset.clamp(0.0, limit);
  }

  /// Half-open range including partially visible rows and the overscan buffer.
  (int, int) visibleRange(double offset) {
    final top = clampOffset(offset);
    final first = (top / itemExtent).floor() - overscan;
    final end = ((top + height) / itemExtent).ceil() + overscan;
    return (first < 0 ? 0 : first, end > itemCount ? itemCount : end);
  }
}

class ResponsiveGrid extends Widget {
  final List<Widget> children;
  final Adaptive<int>? columns;
  final double spacing;
  const ResponsiveGrid({
    required this.children,
    this.columns,
    this.spacing = 12,
    super.key,
  });
}

class Icon extends Widget {
  final String? _text;
  final double? _size;
  final IconData? _factory;
  final IconSize? catalogueSize;
  final String label;
  final TextColor? color;
  final Color? tint;

  const Icon(
    String glyph, {
    required this.label,
    this._size,
    this.color,
    super.key,
  }) : _text = glyph,
       _factory = null,
       catalogueSize = null,
       tint = null;

  /// Display a catalogue glyph with an optional accessible name. Leave the
  /// label off when a containing control already describes its action.
  const Icon.catalogue(
    IconData icon, {
    IconSize size = IconSize.md,
    String? label,
    this.tint,
    super.key,
  }) : _factory = icon,
       catalogueSize = size,
       label = label ?? '',
       color = null,
       _text = null,
       _size = null;

  String get glyph => _text ?? _factory!(size: catalogueSize!).character;
  double? get size => _size ?? catalogueSize?.pixels;
}

class Image extends Widget {
  final String? src;
  final Uint8List? bytes;
  final String alt;
  final double? width, height;
  final bool fillWidth, cover;

  const Image({
    required String this.src,
    required this.alt,
    this.width,
    this.height,
    this.fillWidth = false,
    this.cover = false,
    super.key,
  }) : bytes = null;

  const Image.network(
    String src, {
    required String alt,
    double? width,
    double? height,
    bool fillWidth = false,
    bool cover = false,
    Key? key,
  }) : this(
         src: src,
         alt: alt,
         width: width,
         height: height,
         fillWidth: fillWidth,
         cover: cover,
         key: key,
       );

  const Image.memory(
    Uint8List this.bytes, {
    required this.alt,
    this.width,
    this.height = 160,
    this.fillWidth = false,
    this.cover = false,
    super.key,
  }) : src = null;

  double? get effectiveWidth => width ?? (fillWidth ? double.infinity : null);
}

enum CardVariant { elevated, flat, outlined, ghost, interactive }

class Card extends Widget {
  final CardVariant variant;

  /// A ghost card can paint its own hover and press state without the host
  /// adding its default shadow, opacity or movement. Keep both faces the
  /// same size so the hit area stays fixed.
  final ValueGetter<Widget>? feedbackChild;
  final double restingOffset;
  final double feedbackOffset;

  /// Marks a navigation link to the currently displayed page.
  final bool currentPage;
  final Color? backgroundColor;
  final bool fillWidth;
  final Widget? child;
  final List<Widget>? children;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  final String? href, ariaLabel;
  final ValueChanged<Uri>? onNavigate;
  final bool isExternal, border;

  /// Clip full-bleed media to the card shape without clipping other cards.
  final bool clipContent;

  /// For toggle actions only. Omit this for ordinary buttons and links.
  final bool? pressed;

  /// The visible caption already provides the label to merged semantics.
  /// HTML still needs an explicit accessible name on its section or link.
  final bool labelInContent;
  final Color? borderColor;
  final double? borderRadius;
  const Card({
    this.variant = CardVariant.elevated,
    this.feedbackChild,
    this.restingOffset = 0,
    this.feedbackOffset = 0,
    this.currentPage = false,
    this.backgroundColor,
    this.fillWidth = false,
    this.child,
    this.children,
    this.padding,
    this.onTap,
    this.href,
    this.onNavigate,
    this.ariaLabel,
    this.isExternal = false,
    this.clipContent = false,
    this.pressed,
    this.labelInContent = false,
    this.border = true,
    this.borderColor,
    this.borderRadius,
    super.key,
  }) : assert(feedbackChild == null || variant == CardVariant.ghost),
       assert(!currentPage || href != null),
       assert(child == null || children == null),
       assert(href == null || onTap == null),
       assert(pressed == null || onTap != null),
       assert(
         borderRadius == null ||
             (borderRadius >= 0 && borderRadius < double.infinity),
       );
  const Card.elevated({
    Widget? child,
    List<Widget>? children,
    EdgeInsets? padding,
    double? borderRadius,
    VoidCallback? onTap,
    String? href,
    ValueChanged<Uri>? onNavigate,
    bool isExternal = false,
    String? ariaLabel,
    Color? backgroundColor,
    bool fillWidth = false,
    Key? key,
  }) : this(
         variant: CardVariant.elevated,
         child: child,
         children: children,
         padding: padding,
         borderRadius: borderRadius,
         onTap: onTap,
         href: href,
         onNavigate: onNavigate,
         isExternal: isExternal,
         ariaLabel: ariaLabel,
         backgroundColor: backgroundColor,
         fillWidth: fillWidth,
         key: key,
       );

  const Card.flat({
    Widget? child,
    List<Widget>? children,
    EdgeInsets? padding,
    double? borderRadius,
    VoidCallback? onTap,
    String? href,
    ValueChanged<Uri>? onNavigate,
    bool isExternal = false,
    String? ariaLabel,
    Color? backgroundColor,
    bool fillWidth = false,
    Key? key,
  }) : this(
         variant: CardVariant.flat,
         child: child,
         children: children,
         padding: padding,
         borderRadius: borderRadius,
         onTap: onTap,
         href: href,
         onNavigate: onNavigate,
         isExternal: isExternal,
         ariaLabel: ariaLabel,
         backgroundColor: backgroundColor,
         fillWidth: fillWidth,
         key: key,
       );

  const Card.outlined({
    Widget? child,
    List<Widget>? children,
    EdgeInsets? padding,
    double? borderRadius,
    VoidCallback? onTap,
    String? href,
    ValueChanged<Uri>? onNavigate,
    bool isExternal = false,
    String? ariaLabel,
    Color? backgroundColor,
    bool fillWidth = false,
    Key? key,
  }) : this(
         variant: CardVariant.outlined,
         child: child,
         children: children,
         padding: padding,
         borderRadius: borderRadius,
         onTap: onTap,
         href: href,
         onNavigate: onNavigate,
         isExternal: isExternal,
         ariaLabel: ariaLabel,
         backgroundColor: backgroundColor,
         fillWidth: fillWidth,
         key: key,
       );

  const Card.ghost({
    ValueGetter<Widget>? feedbackChild,
    double restingOffset = 0,
    double feedbackOffset = 0,
    bool currentPage = false,
    Widget? child,
    List<Widget>? children,
    EdgeInsets? padding,
    double? borderRadius,
    VoidCallback? onTap,
    String? href,
    ValueChanged<Uri>? onNavigate,
    bool isExternal = false,
    String? ariaLabel,
    Color? backgroundColor,
    bool fillWidth = false,
    Key? key,
  }) : this(
         variant: CardVariant.ghost,
         feedbackChild: feedbackChild,
         restingOffset: restingOffset,
         feedbackOffset: feedbackOffset,
         currentPage: currentPage,
         child: child,
         children: children,
         padding: padding,
         borderRadius: borderRadius,
         onTap: onTap,
         href: href,
         onNavigate: onNavigate,
         isExternal: isExternal,
         ariaLabel: ariaLabel,
         backgroundColor: backgroundColor,
         fillWidth: fillWidth,
         key: key,
       );

  const Card.interactive({
    Widget? child,
    List<Widget>? children,
    EdgeInsets? padding,
    double? borderRadius,
    VoidCallback? onTap,
    String? href,
    ValueChanged<Uri>? onNavigate,
    bool isExternal = false,
    String? ariaLabel,
    Color? backgroundColor,
    bool fillWidth = false,
    Key? key,
  }) : this(
         variant: CardVariant.interactive,
         child: child,
         children: children,
         padding: padding,
         borderRadius: borderRadius,
         onTap: onTap,
         href: href,
         onNavigate: onNavigate,
         isExternal: isExternal,
         ariaLabel: ariaLabel,
         backgroundColor: backgroundColor,
         fillWidth: fillWidth,
         key: key,
       );

  int background(Palette palette) =>
      backgroundColor?.value ??
      switch (variant) {
        CardVariant.outlined => palette.background,
        CardVariant.ghost => 0x00000000,
        _ => palette.surface,
      };

  bool get castsShadow =>
      variant == CardVariant.elevated || variant == CardVariant.interactive;

  double outlineWidth(ArcaneTheme theme) {
    if (!border || variant == CardVariant.ghost) return 0;
    if (theme.borderWidth == 0 &&
        (variant == CardVariant.outlined || borderColor != null)) {
      return 1;
    }
    return theme.borderWidth;
  }

  Uri? get destination => linkDestination(href);
  Widget get content =>
      child ??
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children ?? const [],
      );
}

class ControlGroup extends Widget {
  final String? id, label;
  final Widget child;
  const ControlGroup({required this.child, this.id, this.label, super.key});
}

class Badge extends Widget {
  final String label;
  const Badge({required this.label, super.key});
}

enum ButtonType {
  button,
  submit,
  reset;

  String get value => name;
}

/// Shared actions for typed buttons in a form or form provider.
class FormActions extends InheritedWidget {
  final VoidCallback? submit, reset;
  const FormActions({this.submit, this.reset, required super.child, super.key});

  static FormActions? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FormActions>();

  @override
  bool updateShouldNotify(FormActions oldWidget) =>
      submit != oldWidget.submit || reset != oldWidget.reset;
}

/// Exposes the underlying button so a menu can reuse the appearance and
/// disabled state without nesting two separate interactive controls.
abstract interface class ButtonSource implements Widget {
  Button get button;
}

class Button extends Widget {
  final String? id, href;
  final ButtonType type;
  final ValueChanged<Uri>? onNavigate;
  final bool? pressed;
  final Widget? child;
  final String? label, semanticLabel;
  final ArcaneGlyph? icon;
  final ButtonIconPosition iconPosition;
  String? get accessibleName =>
      loading ? 'Loading…' : semanticLabel ?? label ?? icon?.description;
  final VoidCallback? onPressed;

  /// Run [onPressed] before following [href] or submitting or resetting the
  /// surrounding form. By default an explicit handler owns the entire press.
  final bool preserveDefaultAction;
  final ButtonVariant variant;
  final ButtonSize size;
  final bool disabled, loading, fullWidth, truncate;
  const Button({
    this.label,
    this.icon,
    this.iconPosition = ButtonIconPosition.leading,
    this.semanticLabel,
    this.pressed,
    this.child,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.id,
    this.href,
    this.onNavigate,
    this.type = ButtonType.button,
    this.variant = ButtonVariant.primary,
    this.size = ButtonSize.medium,
    this.disabled = false,
    this.loading = false,
    this.fullWidth = false,
    this.truncate = false,
    super.key,
  });

  /// Preserve all callbacks and semantics when adapting an existing button.
  Button.from(Button button)
    : this(
        key: button.key,
        id: button.id,
        type: button.type,
        href: button.href,
        onNavigate: button.onNavigate,
        label: button.label,
        semanticLabel: button.semanticLabel,
        icon: button.icon,
        iconPosition: button.iconPosition,
        onPressed: button.onPressed,
        pressed: button.pressed,
        preserveDefaultAction: button.preserveDefaultAction,
        variant: button.variant,
        size: button.size,
        disabled: button.disabled,
        loading: button.loading,
        fullWidth: button.fullWidth,
        truncate: button.truncate,
        child: button.child,
      );

  const Button.primary({
    this.label,
    this.icon,
    this.iconPosition = ButtonIconPosition.leading,
    this.semanticLabel,
    this.pressed,
    this.child,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.id,
    this.href,
    this.onNavigate,
    this.type = ButtonType.button,
    this.size = ButtonSize.medium,
    this.disabled = false,
    this.loading = false,
    this.fullWidth = false,
    this.truncate = false,
    super.key,
  }) : variant = ButtonVariant.primary;
  const Button.secondary({
    this.label,
    this.icon,
    this.iconPosition = ButtonIconPosition.leading,
    this.semanticLabel,
    this.pressed,
    this.child,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.id,
    this.href,
    this.onNavigate,
    this.type = ButtonType.button,
    this.size = ButtonSize.medium,
    this.disabled = false,
    this.loading = false,
    this.fullWidth = false,
    this.truncate = false,
    super.key,
  }) : variant = ButtonVariant.secondary;
  const Button.outline({
    this.label,
    this.icon,
    this.iconPosition = ButtonIconPosition.leading,
    this.semanticLabel,
    this.pressed,
    this.child,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.id,
    this.href,
    this.onNavigate,
    this.type = ButtonType.button,
    this.size = ButtonSize.medium,
    this.disabled = false,
    this.loading = false,
    this.fullWidth = false,
    this.truncate = false,
    super.key,
  }) : variant = ButtonVariant.outline;
  const Button.ghost({
    this.label,
    this.icon,
    this.iconPosition = ButtonIconPosition.leading,
    this.semanticLabel,
    this.pressed,
    this.child,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.id,
    this.href,
    this.onNavigate,
    this.type = ButtonType.button,
    this.size = ButtonSize.medium,
    this.disabled = false,
    this.loading = false,
    this.fullWidth = false,
    this.truncate = false,
    super.key,
  }) : variant = ButtonVariant.ghost;
  const Button.destructive({
    this.label,
    this.icon,
    this.iconPosition = ButtonIconPosition.leading,
    this.semanticLabel,
    this.pressed,
    this.child,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.id,
    this.href,
    this.onNavigate,
    this.type = ButtonType.button,
    this.size = ButtonSize.medium,
    this.disabled = false,
    this.loading = false,
    this.fullWidth = false,
    this.truncate = false,
    super.key,
  }) : variant = ButtonVariant.destructive;
  const Button.link({
    this.label,
    this.icon,
    this.iconPosition = ButtonIconPosition.leading,
    this.semanticLabel,
    this.pressed,
    this.child,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.id,
    this.href,
    this.onNavigate,
    this.type = ButtonType.button,
    this.size = ButtonSize.medium,
    this.disabled = false,
    this.loading = false,
    this.fullWidth = false,
    this.truncate = false,
    super.key,
  }) : variant = ButtonVariant.link;
  const Button.success({
    this.label,
    this.icon,
    this.iconPosition = ButtonIconPosition.leading,
    this.semanticLabel,
    this.pressed,
    this.child,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.id,
    this.href,
    this.onNavigate,
    this.type = ButtonType.button,
    this.size = ButtonSize.medium,
    this.disabled = false,
    this.loading = false,
    this.fullWidth = false,
    this.truncate = false,
    super.key,
  }) : variant = ButtonVariant.success;
  const Button.warning({
    this.label,
    this.icon,
    this.iconPosition = ButtonIconPosition.leading,
    this.semanticLabel,
    this.pressed,
    this.child,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.id,
    this.href,
    this.onNavigate,
    this.type = ButtonType.button,
    this.size = ButtonSize.medium,
    this.disabled = false,
    this.loading = false,
    this.fullWidth = false,
    this.truncate = false,
    super.key,
  }) : variant = ButtonVariant.warning;
  const Button.info({
    this.label,
    this.icon,
    this.iconPosition = ButtonIconPosition.leading,
    this.semanticLabel,
    this.pressed,
    this.child,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.id,
    this.href,
    this.onNavigate,
    this.type = ButtonType.button,
    this.size = ButtonSize.medium,
    this.disabled = false,
    this.loading = false,
    this.fullWidth = false,
    this.truncate = false,
    super.key,
  }) : variant = ButtonVariant.info;
  Uri? get destination =>
      disabled || loading || (onPressed != null && !preserveDefaultAction)
      ? null
      : linkDestination(href);

  bool get enabled =>
      !disabled &&
      !loading &&
      (onPressed != null ||
          destination != null ||
          (href == null && type != ButtonType.button));

  VoidCallback? action(BuildContext context) {
    if (disabled || loading) return null;
    final press = onPressed;
    if (press != null && !preserveDefaultAction) return press;
    final follow = _defaultAction(context);
    if (press == null) return follow;
    if (follow == null) return press;
    return () {
      press();
      follow();
    };
  }

  VoidCallback? _defaultAction(BuildContext context) {
    if (href != null) {
      return linkAction(
        context,
        destination,
        accessibleName ?? 'link',
        navigate: onNavigate,
      );
    }
    return switch (type) {
      ButtonType.button => null,
      ButtonType.submit => FormActions.of(context)?.submit,
      ButtonType.reset => FormActions.of(context)?.reset,
    };
  }
}

class ProgressBar extends Widget {
  final double value;
  final String label;
  final int? indicatorColor, trackColor;
  final double? height;
  final bool indeterminate;
  const ProgressBar({
    required this.value,
    this.label = 'Progress',
    this.height,
    this.indicatorColor,
    this.trackColor,
    this.indeterminate = false,
    super.key,
  }) : assert(value >= 0 && value <= 1);
}

enum TextInputType { text, email, password, number, tel, url, search }

enum TextAreaResize { none, vertical, horizontal, both }

class TextInput extends Widget {
  /// Use a custom field surface while retaining the editor and focus outline.
  final bool borderless;
  final TextInputType type;
  final ComponentSize size;
  final FieldLabelMetrics? labelMetrics;
  final Widget? prefix, suffix;
  final String? placeholder, value, label, name, id, error, helperText;
  final ValueChanged<String>? onChanged, onSubmitted;
  final VoidCallback? onFocus, onBlur;
  final bool disabled, required, readOnly, fullWidth, autofocus;
  const TextInput({
    this.borderless = false,
    this.autofocus = false,
    this.type = TextInputType.text,
    this.size = ComponentSize.md,
    this.prefix,
    this.suffix,
    this.placeholder,
    this.value,
    this.label,
    this.labelMetrics,
    this.name,
    this.id,
    this.error,
    this.helperText,
    this.onChanged,
    this.onSubmitted,
    this.onFocus,
    this.onBlur,
    this.disabled = false,
    this.required = false,
    this.readOnly = false,
    this.fullWidth = false,
    super.key,
  });
}

class TextArea extends TextInput {
  final int rows;
  final int? cols;
  final TextAreaResize resize;
  final double? minWidth, maxWidth, minHeight, maxHeight;
  const TextArea({
    super.autofocus,
    super.placeholder,
    this.rows = 4,
    this.cols,
    super.disabled,
    super.required,
    super.readOnly,
    this.resize = TextAreaResize.vertical,
    this.minWidth,
    this.maxWidth,
    this.minHeight,
    this.maxHeight,
    super.value,
    super.name,
    super.id,
    super.label,
    super.error,
    super.helperText,
    super.onChanged,
    super.fullWidth = true,
    super.key,
  }) : assert(rows > 0 && (cols == null || cols > 0)),
       assert(
         minWidth == null || (minWidth >= 0 && minWidth < double.infinity),
       ),
       assert(
         minHeight == null || (minHeight >= 0 && minHeight < double.infinity),
       ),
       assert(
         maxWidth == null ||
             (maxWidth > 0 &&
                 maxWidth < double.infinity &&
                 maxWidth >= (minWidth ?? 0)),
       ),
       assert(
         maxHeight == null ||
             (maxHeight > 0 &&
                 maxHeight < double.infinity &&
                 maxHeight >= (minHeight ?? 0)),
       );
}

enum ColorVariant {
  primary,
  secondary,
  destructive,
  success,
  warning,
  info;

  int ink(Palette palette) => palette.textInk(
    this == secondary
        ? palette.muted
        : palette.fill(ButtonVariant.values.byName(name)),
  );
}

class Checkbox extends Widget {
  final bool value;
  final String label;
  final String? id, ariaLabel, description, group, itemValue;
  final ComponentSize size;
  final ColorVariant color;
  final ValueChanged<bool>? onChanged;
  const Checkbox({
    required this.value,
    required this.label,
    this.id,
    this.ariaLabel,
    this.description,
    this.group,
    this.itemValue,
    this.size = ComponentSize.md,
    this.color = ColorVariant.primary,
    this.onChanged,
    super.key,
  });

  double get indicatorSize => switch (size) {
    ComponentSize.sm => 16,
    ComponentSize.md => 20,
    ComponentSize.lg => 24,
  };
}

class ToggleSwitch extends Checkbox {
  final bool labelLeft, invalid;
  final String? describedBy;
  const ToggleSwitch({
    required super.value,
    required super.label,
    super.id,
    super.ariaLabel,
    super.group,
    super.itemValue,
    super.color,
    super.size,
    this.labelLeft = false,
    this.invalid = false,
    this.describedBy,
    super.onChanged,
    super.key,
  });
}

class Slider extends Widget {
  final double min, max, value;
  final String label;
  final ValueChanged<double>? onChanged;
  const Slider({
    this.min = 0,
    this.max = 1,
    required this.value,
    required this.label,
    this.onChanged,
    super.key,
  }) : assert(min < max && value >= min && value <= max);
}

class DatePicker extends Widget {
  final DateTime value;
  final String label;
  final ValueChanged<DateTime> onChanged;
  const DatePicker({
    required this.value,
    required this.label,
    required this.onChanged,
    super.key,
  });
}

class Tooltip extends Widget {
  final String message;
  final Widget child;
  const Tooltip({required this.message, required this.child, super.key});
}

class AsciiText extends Widget {
  final String text;
  final bool animated;
  final TextStyle? style;
  const AsciiText(this.text, {this.animated = true, this.style, super.key});
}

class AsciiFieldController {
  AsciiGrid? _current;
  String capture() => _current?.text ?? '';
  void attach(AsciiGrid grid) => _current = grid;
  void detach(AsciiGrid? grid) {
    if (identical(_current, grid)) _current = null;
  }
}

class AsciiNebula extends AsciiField {
  const AsciiNebula({
    super.child,
    super.seed,
    super.controller,
    super.interaction,
    super.glyphs,
    super.strength,
    super.speed,
    super.density,
    super.key,
    super.label,
    super.height,
    super.palette,
  });
}

class AsciiField extends Widget {
  final Widget? child;

  /// Fit the original 6 by 10 cell grid to the available area, even for
  /// standalone illustrations without overlay content.
  final bool fitGrid;
  bool get usesFittedGrid => fitGrid || child != null;
  final AsciiFieldController? controller;
  final double strength;
  final AsciiPalette palette;
  final AsciiEffect effect;
  final AsciiInteraction interaction;
  final AsciiGlyphs glyphs;
  final double speed, density, height;
  final int seed;
  final String? label;
  const AsciiField({
    this.child,
    this.fitGrid = false,
    this.controller,
    this.strength = 1,
    this.palette = AsciiPalette.deepSpace,
    this.effect = AsciiEffect.nebula,
    this.interaction = AsciiInteraction.scene,
    this.glyphs = AsciiGlyphs.original,
    this.seed = 451,
    this.speed = 1,
    this.density = 1,
    this.height = 240,
    this.label,
    super.key,
  }) : assert(height > 0 && speed >= 0 && density >= 0 && density <= 4);

  /// The original observatory fills its bounds with 6 by 10 pixel cells.
  /// Reduce both axes together when the animation misses its frame budget.
  static (int, int) backdropGrid(
    double width,
    double height,
    double densityScale,
  ) => (
    ((width / 6).ceil().clamp(36, 250) * densityScale).ceil(),
    ((height / 10).ceil().clamp(18, 84) * densityScale).ceil(),
  );
}

class ArcaneGap extends SizedBox {
  final double size;
  final bool horizontal;
  const ArcaneGap(this.size, {this.horizontal = false, super.key})
    : super(width: horizontal ? size : null, height: horizontal ? null : size);
  const ArcaneGap.xs({Key? key}) : this(4, key: key);
  const ArcaneGap.sm({Key? key}) : this(8, key: key);
  const ArcaneGap.md({Key? key}) : this(16, key: key);
  const ArcaneGap.lg({Key? key}) : this(24, key: key);
  const ArcaneGap.xl({Key? key}) : this(32, key: key);
}

class ArcaneAspectRatio extends AspectRatio {
  double get ratio => aspectRatio;

  double? clipRadius(ArcaneTheme theme) =>
      switch (theme.controls?.buttonStyle) {
        ButtonStyleId.neon ||
        ButtonStyleId.neucomic => Radius.md.resolve(theme),
        _ => null,
      };

  const ArcaneAspectRatio({
    required double ratio,
    required super.child,
    super.key,
  }) : super(aspectRatio: ratio);
  const ArcaneAspectRatio.square({required super.child, super.key})
    : super(aspectRatio: 1);
  const ArcaneAspectRatio.video({required super.child, super.key})
    : super(aspectRatio: 16 / 9);
  const ArcaneAspectRatio.ultrawide({required super.child, super.key})
    : super(aspectRatio: 21 / 9);
  const ArcaneAspectRatio.portrait({required super.child, super.key})
    : super(aspectRatio: 3 / 4);
  const ArcaneAspectRatio.photo({required super.child, super.key})
    : super(aspectRatio: 4 / 3);
  const ArcaneAspectRatio.golden({required super.child, super.key})
    : super(aspectRatio: 1.618);
}

enum ComponentSize {
  sm,
  md,
  lg;

  static const small = sm, medium = md, large = lg;
  ButtonSize get buttonSize => switch (this) {
    sm => ButtonSize.sm,
    md => ButtonSize.md,
    lg => ButtonSize.lg,
  };
}

class ArcaneSelectOption {
  final String label, value;
  final bool disabled;
  const ArcaneSelectOption({
    required this.label,
    required this.value,
    this.disabled = false,
  });
}

class ArcaneSelect extends Widget {
  final bool invalid;

  /// Space-separated IDs of additional descriptions in the web host.
  final String? describedBy;
  final List<ArcaneSelectOption> options;
  final String? value, placeholder, label, ariaLabel, error, name, id;
  final ComponentSize size;
  final FieldLabelMetrics? labelMetrics;
  final bool disabled, required, fullWidth;
  final ValueChanged<String>? onChanged;
  const ArcaneSelect({
    required this.options,
    this.value,
    this.placeholder,
    this.size = ComponentSize.md,
    this.disabled = false,
    this.required = false,
    this.name,
    this.id,
    this.label,
    this.labelMetrics,
    this.ariaLabel,
    this.error,
    this.invalid = false,
    this.describedBy,
    this.onChanged,
    this.fullWidth = false,
    super.key,
  });

  /// Themed menu for simple string choices whose labels are also their values.
  factory ArcaneSelect.strings({
    required List<String> options,
    required String value,
    required String label,
    FieldLabelMetrics? labelMetrics,
    ValueChanged<String>? onChanged,
    Key? key,
  }) => ArcaneSelect(
    key: key,
    options: [
      for (final option in options)
        ArcaneSelectOption(label: option, value: option),
    ],
    value: value,
    label: label,
    labelMetrics: labelMetrics,
    onChanged: onChanged,
    fullWidth: true,
  );

  bool get enabled => !disabled && onChanged != null;
  String? get selection =>
      options.any((item) => item.value == value) ? value : null;
  void select(String value) {
    if (enabled &&
        options.any((item) => !item.disabled && item.value == value)) {
      onChanged!(value);
    }
  }
}
