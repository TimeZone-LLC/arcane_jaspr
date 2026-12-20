import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';

const noOverlay = WidgetStatePropertyAll(Colors.transparent);

/// ListTile needs a local paint surface inside decorated panels. The
/// transparent surface keeps the Arcane background and feedback visible.
Widget choiceSurface(Widget tile) =>
    Material(type: MaterialType.transparency, child: tile);

/// Arcane renders interaction states itself. Keep Material's hit testing,
/// shortcut bindings and semantics without painting a second set of effects.
ThemeData controlTheme(ThemeData data, a.ArcaneTheme theme) {
  final style = ButtonStyle(
    enableFeedback: false,
    splashFactory: NoSplash.splashFactory,
    overlayColor: noOverlay,
    elevation: const WidgetStatePropertyAll(0),
    backgroundBuilder: buttonFeedback(theme, a.ButtonVariant.ghost),
  );
  return data.copyWith(
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    hoverColor: Colors.transparent,
    focusColor: Colors.transparent,
    highlightColor: Colors.transparent,
    listTileTheme: data.listTileTheme.copyWith(enableFeedback: false),
    tooltipTheme: const TooltipThemeData(
      enableFeedback: false,
      triggerMode: TooltipTriggerMode.manual,
    ),
    checkboxTheme: data.checkboxTheme.copyWith(
      overlayColor: noOverlay,
      splashRadius: 0,
    ),
    radioTheme: data.radioTheme.copyWith(
      overlayColor: noOverlay,
      splashRadius: 0,
    ),
    switchTheme: data.switchTheme.copyWith(
      overlayColor: noOverlay,
      splashRadius: 0,
    ),
    // FieldFeedback paints the press state. Material's thumbs otherwise
    // animate a shadow even with a transparent overlay.
    sliderTheme: data.sliderTheme.copyWith(
      overlayColor: Colors.transparent,
      thumbShape: const RoundSliderThumbShape(
        elevation: 0,
        pressedElevation: 0,
      ),
      rangeThumbShape: const RoundRangeSliderThumbShape(
        elevation: 0,
        pressedElevation: 0,
      ),
    ),
    menuButtonTheme: MenuButtonThemeData(style: style),
    iconButtonTheme: IconButtonThemeData(style: style),
    filledButtonTheme: FilledButtonThemeData(style: style),
    textButtonTheme: TextButtonThemeData(style: style),
    outlinedButtonTheme: OutlinedButtonThemeData(style: style),
  );
}

/// An InkWell still arbitrates double taps, cancellation, scrolling and
/// intentional long presses. Only rebuild the decoration when states change.
class SurfaceAction extends StatefulWidget {
  const SurfaceAction({
    required this.theme,
    required this.child,
    this.onTap,
    this.onDoubleTap,
    this.onSecondaryTap,
    this.onLongPress,
    this.excludeFromSemantics = false,
    this.focusNode,
    this.card,
    this.parentPaintsFace = false,
    this.feedbackChild,
    this.restingOffset = 0,
    this.feedbackOffset = 0,
    this.borderRadius,
    this.fill,
    super.key,
  });

  final a.ArcaneTheme theme;
  final Widget child;
  final VoidCallback? onTap, onDoubleTap, onSecondaryTap, onLongPress;
  final bool excludeFromSemantics;
  final FocusNode? focusNode;
  final a.CardVariant? card;
  final bool parentPaintsFace;
  final ValueGetter<Widget>? feedbackChild;
  final double restingOffset;
  final double feedbackOffset;
  final BorderRadius? borderRadius;
  final Color? fill;

  @override
  State<SurfaceAction> createState() => _SurfaceActionState();
}

class _SurfaceActionState extends State<SurfaceAction> {
  final states = WidgetStatesController();

  @override
  void dispose() {
    states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InkWell(
    focusNode: widget.focusNode,
    statesController: states,
    enableFeedback: false,
    splashFactory: NoSplash.splashFactory,
    overlayColor: noOverlay,
    excludeFromSemantics: widget.excludeFromSemantics,
    onTap: widget.onTap,
    onDoubleTap: widget.onDoubleTap,
    onSecondaryTap: widget.onSecondaryTap,
    onLongPress: widget.onLongPress,
    borderRadius: widget.borderRadius,
    child: ValueListenableBuilder(
      valueListenable: states,
      builder: buttonFeedback(
        widget.theme,
        a.ButtonVariant.ghost,
        fill: widget.fill,
        card: widget.card,
        parentPaintsFace: widget.parentPaintsFace,
        feedbackChild: widget.feedbackChild,
        restingOffset: widget.restingOffset,
        feedbackOffset: widget.feedbackOffset,
        radius: widget.borderRadius?.topLeft.x,
      ),
      child: widget.child,
    ),
  );
}

/// Material paints a button's fill outside its background builder. Listen
/// to the same controller so opacity and brightness include the entire face.
class ControlPress extends StatefulWidget {
  const ControlPress({required this.theme, required this.builder, super.key});

  final a.ArcaneTheme theme;
  final Widget Function(WidgetStatesController) builder;

  @override
  State<ControlPress> createState() => _ControlPressState();
}

class _ControlPressState extends State<ControlPress> {
  late final states = WidgetStatesController()..addListener(_syncHold);
  final held = ValueNotifier(false);

  void _syncHold() {
    // FilledButton changes disabled state while its parent is building.
    // Only publish a change in the hold, and defer a cancellation on disable.
    if (states.value.contains(WidgetState.disabled)) {
      if (held.value) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) held.value = states.value.contains(WidgetState.pressed);
        });
      }
    } else {
      held.value = states.value.contains(WidgetState.pressed);
    }
  }

  @override
  void dispose() {
    states.dispose();
    held.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: held,
    builder: (context, value, child) =>
        pressEffect(widget.theme.surfaceStyle, value, child!),
    child: widget.builder(states),
  );
}

// CSS brightness multiplies RGB and preserves alpha. Keep the child mounted
// across pointer changes and avoid allocating an image layer while idle.
Widget pressEffect(a.SurfaceStyle style, bool held, Widget child) {
  switch (style) {
    case a.SurfaceStyle.plain:
      return ImageFiltered(
        enabled: held,
        imageFilter: const ColorFilter.matrix([
          .92, 0, 0, 0, 0, // red
          0, .92, 0, 0, 0, // green
          0, 0, .92, 0, 0, // blue
          0, 0, 0, 1, 0, // alpha
        ]),
        child: child,
      );
    case a.SurfaceStyle.outlined:
      return Opacity(opacity: held ? .9 : 1, child: child);
    case a.SurfaceStyle.glow:
      return Opacity(opacity: held ? .88 : 1, child: child);
    default:
      return child;
  }
}

Color focusInk(a.Palette colors, Color base) => Color(
  a.contrastRatio(colors.focusRing, base.toARGB32()) >= 3
      ? colors.focusRing
      : a.contrastRatio(colors.ink, base.toARGB32()) >= 3
      ? colors.ink
      : colors.onAccent,
);

/// Paint inside the control so a scroll viewport cannot clip its focus ring.
/// Transform the content only. Its pointer target stays fixed while held.
ButtonLayerBuilder buttonFeedback(
  a.ArcaneTheme theme,
  a.ButtonVariant variant, {
  double borderWidth = 0,
  Color? fill,
  double? radius,
  bool field = false,
  a.CardVariant? card,
  ValueGetter<Widget>? feedbackChild,
  double restingOffset = 0,
  double feedbackOffset = 0,
  bool outerEffect = false,
  bool parentPaintsFace = false,
}) => (context, states, child) {
  final enabled = !states.contains(WidgetState.disabled);
  final held = enabled && states.contains(WidgetState.pressed);
  final hover = enabled && states.contains(WidgetState.hovered);
  final focused = enabled && states.contains(WidgetState.focused);
  final style = theme.surfaceStyle;
  final colors = theme.colors;
  final base = fill == null
      ? Color(colors.fill(variant))
      : Color.alphaBlend(fill, Color(colors.surface));
  final ring = focusInk(colors, base);
  final edge = radius ?? theme.radius;
  final motion =
      !theme.reducedMotion && !MediaQuery.disableAnimationsOf(context);
  if (feedbackChild != null) {
    // A custom face owns the whole hover and press treatment. Keep the
    // keyboard ring and hit testing anchored to the original target.
    final active = held || hover;
    final delta = motion ? (active ? feedbackOffset : restingOffset) : 0.0;
    return CustomPaint(
      foregroundPainter: focused
          ? _ControlEdge(theme, ring, edge, borderWidth, false, false, true)
          : null,
      child: Transform.translate(
        offset: Offset(delta, delta),
        transformHitTests: false,
        child: active ? feedbackChild() : child,
      ),
    );
  }
  // A ghost card wraps a control that paints its own surface. Keep the
  // keyboard ring without painting a second face across its hit target.
  final ghost =
      card == a.CardVariant.ghost &&
      (style == a.SurfaceStyle.bold || parentPaintsFace);
  final interactive = !ghost && (held || hover);
  if (style == a.SurfaceStyle.bold && motion && !field) {
    final comic = theme.name.toLowerCase().contains('neucomic');
    // Card presses use the sidebar offset even in the Comic theme.
    final comicPress = comic && card == null;
    final offset = held
        ? (comicPress ? const Offset(3, 3) : const Offset(2, 2))
        : !hover
        ? Offset.zero
        : ghost
        ? const Offset(-1, -1)
        : comic
        ? const Offset(0, -1)
        : const Offset(-2, -2);
    child = Transform.translate(
      offset: offset,
      transformHitTests: false,
      child: child,
    );
  } else if (ghost &&
      (style == a.SurfaceStyle.bold ||
          style == a.SurfaceStyle.classic ||
          style == a.SurfaceStyle.terminal ||
          style == a.SurfaceStyle.paper)) {
    child = Opacity(opacity: held ? .9 : 1, child: child);
  }
  final control = CustomPaint(
    painter:
        interactive &&
            (field ||
                style == a.SurfaceStyle.bold ||
                style == a.SurfaceStyle.paper)
        ? _ControlFill(theme, base, edge, held)
        : null,
    foregroundPainter: interactive || focused
        ? _ControlEdge(
            theme,
            ring,
            edge,
            borderWidth,
            !ghost && held,
            !ghost && hover,
            focused,
          )
        : null,
    child: child,
  );
  return field || outerEffect ? control : pressEffect(style, held, control);
};

class _ControlFill extends CustomPainter {
  const _ControlFill(this.theme, this.base, this.radius, this.held);

  final a.ArcaneTheme theme;
  final Color base;
  final double radius;
  final bool held;

  @override
  void paint(Canvas canvas, Size size) {
    final p = theme.colors;
    final color = switch (theme.surfaceStyle) {
      a.SurfaceStyle.classic || a.SurfaceStyle.terminal => null,
      a.SurfaceStyle.plain when held => Color.lerp(base, Colors.black, .08),
      a.SurfaceStyle.glow => Color.lerp(base, Color(p.accent), .12),
      a.SurfaceStyle.bold => Color.lerp(base, Color(p.ink), held ? .14 : .05),
      _ => Color.lerp(
        base,
        Color(base == Color(p.surface) ? p.ink : p.background),
        held ? .16 : .10,
      ),
    };
    if (color != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_ControlFill old) =>
      theme != old.theme ||
      base != old.base ||
      radius != old.radius ||
      held != old.held;
}

class _ControlEdge extends CustomPainter {
  const _ControlEdge(
    this.theme,
    this.ring,
    this.radius,
    this.inset,
    this.held,
    this.hover,
    this.focused,
  );

  final a.ArcaneTheme theme;
  final Color ring;
  final double radius, inset;
  final bool held, hover, focused;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(
      rect,
      Radius.circular(radius),
    ).scaleRadii();
    final paint = Paint();
    void stroke(Color color, double width, double gap) {
      final outer = shape.deflate(gap);
      if (outer.isEmpty) return;
      final inner = outer.deflate(width);
      paint.color = color;
      if (inner.isEmpty) {
        canvas.drawRRect(outer, paint);
      } else {
        canvas.drawDRRect(outer, inner, paint);
      }
    }

    final p = theme.colors;
    if (held || hover) {
      switch (theme.surfaceStyle) {
        case a.SurfaceStyle.classic:
          final face = rect.deflate(inset + 1);
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2;
          paint.color = held ? Colors.black : Colors.white;
          canvas.drawPath(
            Path()
              ..moveTo(face.left, face.bottom)
              ..lineTo(face.left, face.top)
              ..lineTo(face.right, face.top),
            paint,
          );
          paint.color = held ? Colors.white : Colors.black;
          canvas.drawPath(
            Path()
              ..moveTo(face.right, face.top)
              ..lineTo(face.right, face.bottom)
              ..lineTo(face.left, face.bottom),
            paint,
          );
          paint.style = PaintingStyle.fill;
        case a.SurfaceStyle.terminal:
          stroke(
            Color(
              held
                  ? p.roles?.success ?? p.accent
                  : p.roles?.accentForeground ?? p.ink,
            ),
            held ? 2 : 1,
            inset,
          );
        case a.SurfaceStyle.glow:
          if (!held) stroke(Color(p.accent), 1, inset);
        case a.SurfaceStyle.bold:
          stroke(ring, held ? 2 : 1, inset);
        case a.SurfaceStyle.plain:
          if (!held) stroke(Color(p.muted), 1, inset);
        case a.SurfaceStyle.paper:
          stroke(held ? ring : Color(p.muted), held ? 2 : 1, inset);
        case a.SurfaceStyle.outlined:
          stroke(ring, 1, inset);
      }
    }
    if (focused) stroke(ring, 3, inset + 1);
  }

  @override
  bool shouldRepaint(_ControlEdge old) =>
      theme != old.theme ||
      ring != old.ring ||
      radius != old.radius ||
      inset != old.inset ||
      held != old.held ||
      hover != old.hover ||
      focused != old.focused;
}
