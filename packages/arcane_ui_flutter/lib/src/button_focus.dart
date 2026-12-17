import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';

/// Keep the focus indicator inside the hit area so scroll views cannot clip it.
/// Painting over the padding leaves the child mounted and its layout unchanged.
ButtonLayerBuilder buttonFocus(
  a.ArcaneTheme theme,
  a.ButtonVariant variant, {
  double borderWidth = 0,
}) => (context, states, child) {
  final focused =
      states.contains(WidgetState.focused) &&
      !states.contains(WidgetState.disabled);
  return CustomPaint(
    foregroundPainter: focused
        ? _FocusRing(
            Color(_ringColor(theme.colors, variant)),
            theme.radius,
            borderWidth + 1,
          )
        : null,
    child: child,
  );
};

// Unlike an external web outline, this ring is adjacent to the button fill.
int _ringColor(a.Palette colors, a.ButtonVariant variant) {
  final ring = colors.focusRing;
  if (a.contrastRatio(ring, colors.fill(variant)) >= 3) return ring;
  return colors.foreground(variant);
}

class _FocusRing extends CustomPainter {
  final Color color;
  final double radius, inset;
  const _FocusRing(this.color, this.radius, this.inset);

  @override
  void paint(Canvas canvas, Size size) {
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    ).scaleRadii().deflate(inset);
    if (outer.isEmpty) return;
    final inner = outer.deflate(3);
    final paint = Paint()..color = color;
    if (inner.isEmpty) {
      canvas.drawRRect(outer, paint);
    } else {
      canvas.drawDRRect(outer, inner, paint);
    }
  }

  @override
  bool shouldRepaint(_FocusRing old) =>
      old.color != color || old.radius != radius || old.inset != inset;
}
