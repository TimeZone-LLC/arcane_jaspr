import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show BoxParentData, RenderShiftedBox;

import 'box.dart';
import 'control_feedback.dart';
import 'panel.dart';

double _faceHeight(BuildContext context, a.ButtonFace face, bool command) {
  if (!face.classic) return face.height;
  if (MediaQuery.sizeOf(context).width <= 600 ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS) {
    return 44;
  }
  return command ? 34 : face.height;
}

double buttonTapPadding(
  BuildContext context,
  a.ButtonFace face, {
  bool command = false,
}) =>
    math.max(0, kMinInteractiveDimension - _faceHeight(context, face, command));

// A horizontal button row measures its gap between painted faces. Count
// the invisible touch padding towards that gap when the row wraps.
class ButtonRun extends InheritedWidget {
  const ButtonRun(
    this.inset, {
    this.top,
    this.forRow,
    required super.child,
    super.key,
  });

  final double inset;
  final double? top;
  final a.Wrap? forRow;

  static a.ButtonFace? plainFace(a.Widget child, a.ArcaneTheme theme) {
    if (child is! a.Button ||
        (child.runtimeType != a.Button && !a.ArcaneToolbar.isCommand(child)) ||
        child.label == null ||
        child.icon != null ||
        child.truncate ||
        child.loading) {
      return null;
    }
    return theme.buttonFace(child.variant, child.size);
  }

  static double sharedInset(a.Wrap row, a.ArcaneTheme theme) {
    if (row.direction != a.Axis.horizontal ||
        row.runSpacing == 0 ||
        row.children.length < 2 ||
        theme.controls?.buttonStyle == null) {
      return 0;
    }
    double inset = 0;
    for (final child in row.children) {
      // Mixed rows and specialized controls keep their own layout rules.
      final face = plainFace(child, theme);
      if (face == null) return 0;
      inset = math.max(inset, kMinInteractiveDimension - face.height);
    }
    return math.min(row.runSpacing, inset);
  }

  @override
  bool updateShouldNotify(ButtonRun oldWidget) =>
      oldWidget.inset != inset ||
      oldWidget.top != top ||
      oldWidget.forRow != forRow;

  // The toolbar and panel include padding around the action row. Spend
  // that space on the outer halves of the first and last hit targets.
  static EdgeInsets? surfacePadding(
    BuildContext context,
    a.ArcaneTheme theme,
    a.Widget? child,
    EdgeInsets? padding,
  ) {
    if (padding == null ||
        padding.vertical == 0 ||
        theme.controls?.buttonStyle == null) {
      return padding;
    }
    // A width constraint does not add any space around the controls.
    if (child is a.ArcaneBox &&
        child.child is a.Collection &&
        child.margin == null &&
        child.padding == null &&
        child.border == null &&
        child.background == null &&
        child.height == null) {
      child = child.child;
    }
    // Only the outer edges of a shrink-wrapped stack can use its padding.
    // The column already credits the gap above its last action.
    final stack = switch (child) {
      a.Collection() => (child.children, child.gap),
      a.Column()
          when child.mainAxisSize == a.MainAxisSize.min &&
              child.effectiveDirection == a.FlexDirection.column &&
              child.effectiveMainAxisAlignment == a.MainAxisAlignment.start =>
        (child.children, child.effectiveSpacing),
      _ => null,
    };
    if (stack != null) {
      final (items, gap) = stack;
      if (items.isEmpty) return padding;
      final first = items.first;
      final last = items.last;
      final top = first is a.Wrap ? sharedInset(first, theme) / 2 : 0.0;
      double bottom = items.length == 1 ? top : 0;
      if (items.length > 1 && gap > 0 && last.runtimeType == a.Button) {
        final face = plainFace(last, theme);
        if (face != null && theme.targetSize <= kMinInteractiveDimension) {
          bottom = math.max(
            0,
            theme.targetSize - _faceHeight(context, face, false) - gap,
          );
        }
      }
      return padding.copyWith(
        top: math.max(0, padding.top - top),
        bottom: math.max(0, padding.bottom - bottom),
      );
    }
    if (child is! a.Wrap ||
        child.direction != a.Axis.horizontal ||
        child.children.isEmpty) {
      return padding;
    }
    final inset = sharedInset(child, theme);
    double? extra;
    for (final button in child.children) {
      final face = plainFace(button, theme);
      if (face == null) return padding;
      final height = _faceHeight(
        context,
        face,
        a.ArcaneToolbar.isCommand(button as a.Button),
      );
      final space = inset > 0
          ? math.max(inset, theme.targetSize - height)
          : math.max(0.0, kMinInteractiveDimension - height);
      extra = math.min(extra ?? space, space);
    }
    final used = math.min(extra ?? 0.0, padding.vertical);
    final top = (used / 2).clamp(
      math.max(0.0, used - padding.bottom),
      padding.top,
    );
    return padding.copyWith(
      top: padding.top - top,
      bottom: math.max(0, padding.bottom - (used - top)),
    );
  }
}

// A thick border adds several pixels to the natural width. On narrow
// surfaces let the label use that much of the inner padding before wrapping.
class _FlexibleInset extends SingleChildRenderObjectWidget {
  final double inset;
  const _FlexibleInset(this.inset, {required super.child});

  @override
  _RenderFlexibleInset createRenderObject(BuildContext context) =>
      _RenderFlexibleInset(inset);

  @override
  void updateRenderObject(BuildContext context, _RenderFlexibleInset box) {
    if (box.inset == inset) return;
    box.inset = inset;
    box.markNeedsLayout();
  }
}

class _RenderFlexibleInset extends RenderShiftedBox {
  double inset;
  _RenderFlexibleInset(this.inset) : super(null);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      super.computeMaxIntrinsicWidth(height) + 2 * inset;

  Size _size(BoxConstraints bounds, Size label) =>
      bounds.constrain(Size(label.width + 2 * inset, label.height));

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _size(constraints, child!.getDryLayout(constraints));

  @override
  void performLayout() {
    final label = child!..layout(constraints, parentUsesSize: true);
    size = _size(constraints, label.size);
    (label.parentData! as BoxParentData).offset = Offset(
      (size.width - label.size.width) / 2,
      0,
    );
  }
}

/// Paint the entire face inside Material's stationary tap and focus target.
/// Padded targets let even a 30px Win95 face receive taps over 48px.
Widget styledButton(
  BuildContext context,
  a.Button button,
  a.ArcaneTheme theme,
  a.ButtonFace face,
  FocusNode? focusNode,
  VoidCallback? action,
) {
  final reduced =
      theme.reducedMotion || MediaQuery.disableAnimationsOf(context);
  final target = theme.targetSize;
  final command = face.classic && a.ArcaneToolbar.isCommand(button);
  final classicAction =
      face.classic && (button is a.InputGroupButton || face.ghost);
  final dark = theme.colors.roles!.isDark;
  final minimum = button is a.InputGroupButton && face.comic
      ? math.max(face.height, button.editorHeight)
      : _faceHeight(context, face, command);
  final height = target > kMinInteractiveDimension
      ? math.max(minimum, target)
      : minimum;
  final radius = BorderRadius.circular(face.radius);
  final row = context.dependOnInheritedWidgetOfExactType<ButtonRun>();
  final gap = row?.inset ?? 0;
  // Place the gap inside the hit area but outside the paint, even when
  // an enlarged label wraps. Keep at least the theme's target size when
  // the available gap is smaller than the transparent tap padding.
  final inset = gap > 0 ? math.max(gap, target - height) : 0.0;
  final flexibleInset = face.brutal ? face.borderWidth : 0.0;
  return FilledButton(
    // The background builder paints raised shadows and translates the face.
    // Material's default clip would cut both off at the resting bounds.
    clipBehavior: Clip.none,
    focusNode: focusNode,
    onPressed: action,
    style: FilledButton.styleFrom(
      elevation: 0,
      enableFeedback: false,
      splashFactory: NoSplash.splashFactory,
      overlayColor: Colors.transparent,
      backgroundColor: Colors.transparent,
      disabledBackgroundColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: radius),
      tapTargetSize: inset > 0
          ? MaterialTapTargetSize.shrinkWrap
          : MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      minimumSize: Size(target, height + inset),
      padding: EdgeInsets.symmetric(
        horizontal: button is a.InputGroupButton && face.terminal
            ? a.InputGroupButton.paddingX
            : face.paddingX - flexibleInset,
      ),
      animationDuration: reduced ? Duration.zero : theme.motionDuration,
      textStyle: TextStyle(
        fontFamily: face.font,
        fontSize: face.size,
        height: face.lineHeight / face.size,
        letterSpacing: face.tracking,
        fontWeight: FontWeight.values[(face.weight ~/ 100 - 1).clamp(0, 8)],
      ),
      foregroundBuilder: (context, states, child) {
        final disabled = states.contains(WidgetState.disabled);
        final held = !disabled && states.contains(WidgetState.pressed);
        // Play keeps its brackets when focus leaves. Reduced motion uses
        // the same brackets with muted text, without toggled semantics.
        final paused =
            face.terminal &&
            face.ghost &&
            button is a.AsciiButton &&
            button.motionPaused == true;
        final hover =
            !disabled &&
            (states.contains(WidgetState.hovered) || button.pressed == true);
        final ink = Color(
          disabled && classicAction
              ? (dark ? 0xffaaaaaa : 0xff808080)
              : disabled && face.terminal
              ? theme.colors.muted
              : held
              ? face.heldInk
              : hover || paused
              ? face.hoverInk
              : face.ink,
        );
        final secondary = button.variant == a.ButtonVariant.secondary;
        final bracketed =
            paused || hover || states.contains(WidgetState.focused);
        final chevrons = face.ghost && !bracketed;
        Widget glyph(String text) => ExcludeSemantics(
          child: Text(
            text,
            style: (secondary || face.ghost) && (!disabled || paused)
                ? TextStyle(
                    color: Color(
                      bracketed
                          ? theme.colors.accent
                          : face.ghost
                          ? theme.colors.muted
                          : face.hoverInk,
                    ),
                  )
                : null,
          ),
        );
        return DefaultTextStyle.merge(
          style: TextStyle(
            color: ink,
            shadows: disabled && classicAction
                ? [
                    Shadow(
                      color: Color(dark ? 0xff8e8e8e : 0xffffffff),
                      offset: const Offset(1, 1),
                    ),
                  ]
                : null,
          ),
          child: flexibleInset > 0
              ? _FlexibleInset(flexibleInset, child: child!)
              : !face.terminal || button.variant == a.ButtonVariant.outline
              ? child!
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: face.size * .60205 * face.gapCh,
                  children: [
                    if (secondary || face.ghost) glyph(chevrons ? '‹' : '['),
                    Flexible(child: child!),
                    glyph(
                      chevrons
                          ? '›'
                          : secondary || face.ghost
                          ? ']'
                          : disabled
                          ? '×'
                          : held
                          ? '✓'
                          : hover
                          ? '»'
                          : '→',
                    ),
                  ],
                ),
        );
      },
      backgroundBuilder: (context, states, child) {
        final disabled = states.contains(WidgetState.disabled);
        final held = !disabled && states.contains(WidgetState.pressed);
        final hover =
            !disabled &&
            (states.contains(WidgetState.hovered) || button.pressed == true);
        final active = hover || held;
        final fill = Color(active ? face.hoverFill : face.fill);
        final border = Color(active ? face.hoverBorder : face.border);
        final timing = held ? theme.transitions.fast : theme.transitions.base;
        final duration = reduced ? Duration.zero : timing.duration;
        final curve = motionCurve(timing.easing);
        final offset = held
            ? 0.0
            : hover && !reduced
            ? face.hoverShadowOffset
            : face.shadowOffset;
        final shadow = disabled && button is a.InputGroupButton && face.comic
            ? null
            : face.shadcn && !face.ghost
            ? const BoxShadow(
                color: Color(0x0d000000),
                offset: Offset(0, 1),
                blurRadius: 2,
              )
            : offset > 0
            ? BoxShadow(
                color: Color(face.shadowColor),
                offset: Offset(offset, offset),
              )
            : null;
        final focus = !disabled && states.contains(WidgetState.focused);
        Widget result = CustomPaint(
          painter: shadow == null ? null : OuterCardShadow(radius, shadow),
          foregroundPainter: face.classic
              ? Win95Bevel(
                  dark,
                  held,
                  face.borderWidth,
                  thin: face.ghost && !active,
                )
              : face.terminal &&
                    !face.ghost &&
                    button.variant != a.ButtonVariant.secondary
              ? TerminalFrame(
                  face.font,
                  Color(
                    disabled
                        ? theme.colors.muted
                        : held
                        ? face.heldInk
                        : hover || button.variant == a.ButtonVariant.outline
                        ? face.hoverInk
                        : face.ink,
                  ),
                  button.variant == a.ButtonVariant.primary,
                  active,
                  disabled,
                )
              : null,
          child: AnimatedContainer(
            duration: duration,
            curve: curve,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: radius,
              border: face.borderWidth > 0
                  ? Border.all(width: face.borderWidth, color: border)
                  : null,
            ),
            child: child,
          ),
        );
        if (focus) {
          final base = Color.alphaBlend(fill, Color(theme.colors.background));
          result = DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(width: 3, color: focusInk(theme.colors, base)),
            ),
            child: result,
          );
        }
        result = Padding(
          padding: row?.top != null
              ? EdgeInsets.only(
                  top: row!.top!,
                  bottom: math.max(0, inset - row.top!),
                )
              : EdgeInsets.symmetric(vertical: inset / 2),
          child: result,
        );
        if (disabled) {
          return Opacity(
            opacity: face.terminal || classicAction ? 1 : .5,
            child: result,
          );
        }
        if ((face.brutal || face.comic) && face.shadowOffset > 0 && !reduced) {
          final delta = held
              ? (face.comic ? const Offset(3, 3) : const Offset(2, 2))
              : hover
              ? (face.comic ? const Offset(0, -1) : const Offset(-2, -2))
              : Offset.zero;
          return TweenAnimationBuilder<Offset>(
            tween: Tween(end: delta),
            duration: duration,
            curve: curve,
            builder: (_, value, child) => Transform.translate(
              offset: value,
              transformHitTests: false,
              child: child,
            ),
            child: result,
          );
        }
        return switch (face.style) {
          a.ButtonStyleId.minimalism => pressEffect(
            a.SurfaceStyle.plain,
            held,
            result,
          ),
          a.ButtonStyleId.neon => pressEffect(
            a.SurfaceStyle.glow,
            held,
            result,
          ),
          _ => result,
        };
      },
    ),
    child: Text(
      face.uppercase ? button.label!.toUpperCase() : button.label!,
      semanticsLabel: button.accessibleName,
      textAlign: TextAlign.center,
    ),
  );
}

class Win95Bevel extends CustomPainter {
  const Win95Bevel(this.dark, this.held, this.inset, {this.thin = false});
  final bool dark, held, thin;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    void band(double depth, Color light, Color shade) {
      final top = BorderSide(color: held ? shade : light);
      final bottom = BorderSide(color: held ? light : shade);
      Border(
        left: top,
        top: top,
        right: bottom,
        bottom: bottom,
      ).paint(canvas, (Offset.zero & size).deflate(inset + depth));
    }

    final highlight = dark ? const Color(0xff8e8e8e) : Colors.white;
    final shade = Color(dark ? 0xff1c1c1c : 0xff808080);
    band(0, highlight, thin ? shade : Colors.black);
    if (thin) return;
    band(1, Color(dark ? 0xff646464 : 0xffdfdfdf), shade);
  }

  @override
  bool shouldRepaint(Win95Bevel old) =>
      dark != old.dark ||
      held != old.held ||
      inset != old.inset ||
      thin != old.thin;
}

class TerminalFrame extends CustomPainter {
  const TerminalFrame(
    this.font,
    this.ink,
    this.primary,
    this.hover,
    this.disabled, {
    this.square = false,
    this.dashed = false,
    this.ornament = '',
  });
  final String font;
  final Color ink;
  final bool primary, hover, disabled, square, dashed;
  final String ornament;

  @override
  void paint(Canvas canvas, Size size) {
    final corners = hover
        ? '╔╗╚╝'
        : primary
        ? '++++'
        : square
        ? '┌┐└┘'
        : '╭╮╰╯';
    final across = hover
        ? '═'
        : disabled || dashed || primary
        ? '┄'
        : '─';
    final down = hover
        ? '║'
        : disabled || dashed
        ? '┊'
        : '│';
    final pen = TextPainter(textDirection: TextDirection.ltr);
    final style = TextStyle(
      color: ink,
      fontFamily: font,
      fontSize: 16,
      height: 1,
    );
    void layout(String text) {
      pen.text = TextSpan(text: text, style: style);
      pen.layout();
    }

    layout(across);
    final width = pen.width;
    if (width > 0 && size.width >= width * 2 && size.height >= 32) {
      final right = size.width - width;
      final bottom = size.height - 16;
      final run = across * (right / width).ceil();
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, right, size.height));
      layout(corners[0] + ornament + run);
      pen.paint(canvas, Offset.zero);
      layout(corners[2] + run);
      pen.paint(canvas, Offset(0, bottom));
      canvas.restore();
      layout(corners[1]);
      pen.paint(canvas, Offset(right, 0));
      layout(corners[3]);
      pen.paint(canvas, Offset(right, bottom));
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(0, 16, size.width, bottom));
      layout(down);
      for (var y = 16.0; y < bottom; y += 16) {
        pen.paint(canvas, Offset(0, y));
        pen.paint(canvas, Offset(right, y));
      }
      canvas.restore();
    }
    pen.dispose();
  }

  @override
  bool shouldRepaint(TerminalFrame old) =>
      ornament != old.ornament ||
      square != old.square ||
      dashed != old.dashed ||
      font != old.font ||
      ink != old.ink ||
      primary != old.primary ||
      hover != old.hover ||
      disabled != old.disabled;
}
