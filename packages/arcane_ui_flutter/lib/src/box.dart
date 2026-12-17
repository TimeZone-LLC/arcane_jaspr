import 'package:flutter/material.dart';

/// Keep the normal border's layout insets. Fit a whole number of dashes
/// around a single continuous path so the seam is a regular gap.
class DashedBorder extends Border {
  const DashedBorder(super.side) : super.fromBorderSide();

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    TextDirection? textDirection,
    BoxShape shape = BoxShape.rectangle,
    BorderRadius? borderRadius,
  }) {
    final width = top.width;
    if (rect.isEmpty || width <= 0) return;
    if (rect.shortestSide <= width) {
      super.paint(
        canvas,
        rect,
        textDirection: textDirection,
        shape: shape,
        borderRadius: borderRadius,
      );
      return;
    }
    final radius = borderRadius ?? BorderRadius.zero;
    final path = Path();
    if (shape == BoxShape.circle) {
      path.addOval(
        Rect.fromCircle(
          center: rect.center,
          radius: (rect.shortestSide - width) / 2,
        ),
      );
    } else {
      path.addRRect(radius.toRRect(rect).scaleRadii().deflate(width / 2));
    }
    final paint = Paint()
      ..color = top.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    for (final metric in path.computeMetrics()) {
      final count = (metric.length / (6 * width)).round().clamp(1, 4096);
      final step = metric.length / count;
      final dashes = Path();
      for (var i = 0; i < count; i++) {
        dashes.addPath(
          metric.extractPath((i + .25) * step, (i + .75) * step),
          Offset.zero,
        );
      }
      canvas.drawPath(dashes, paint);
    }
  }
}

/// Flutter paints a BoxShadow through the entire box. For translucent cards,
/// keep the exterior shadow and let the actual parent show through inside,
/// matching an outer CSS box-shadow.
class OuterCardShadow extends CustomPainter {
  const OuterCardShadow(this.radius, this.shadow);

  final BorderRadius radius;
  final BoxShadow shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final shape = radius.toRRect(bounds);
    final exterior = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(canvas.getLocalClipBounds().expandToInclude(bounds))
      ..addRRect(shape);
    canvas.save();
    canvas.clipPath(exterior);
    canvas.drawRRect(shape.inflate(shadow.spreadRadius), shadow.toPaint());
    canvas.restore();
  }

  @override
  bool shouldRepaint(OuterCardShadow oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.shadow != shadow;
}
