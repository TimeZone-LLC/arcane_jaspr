import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/button_face.dart';
import 'package:flutter/material.dart';

extension NativeFieldMetrics on a.FieldFace {
  TextStyle get textStyle => TextStyle(
    color: Color(ink),
    fontFamily: font,
    fontWeight: FontWeight.values[weight ~/ 100 - 1],
    fontSize: fontSize,
    height: lineHeight / fontSize,
    letterSpacing: 0,
  );

  EdgeInsets get padding {
    final gutter = ascii ? (select ? 12.04 : 14.4) : 0.0;
    return EdgeInsets.symmetric(
      horizontal: paddingX + gutter + borderWidth,
      vertical: multiline
          ? paddingY + borderWidth
          : math.max(
              0,
              (height - (select ? math.max(24.0, lineHeight) : lineHeight)) / 2,
            ),
    );
  }

  InputDecoration decoration(
    a.TextInput input,
    Widget Function(a.Widget) render,
  ) => InputDecoration(
    hintText: input.placeholder,
    hintStyle: textStyle.copyWith(
      color: Color(hint),
      fontWeight: FontWeight.values[hintWeight ~/ 100 - 1],
    ),
    prefixIcon: input.prefix == null ? null : render(input.prefix!),
    suffixIcon: input.suffix == null ? null : render(input.suffix!),
    prefixIconConstraints: const BoxConstraints(),
    suffixIconConstraints: const BoxConstraints(),
    border: InputBorder.none,
    isDense: true,
    contentPadding: padding,
    constraints: BoxConstraints(minHeight: height),
  );
}

/// A fixed label and independently painted edges leave the platform editor,
/// selection handles and dropdown traversal in charge of input.
class StyledField extends StatelessWidget {
  const StyledField({
    required this.face,
    required this.enabled,
    required this.child,
    this.label,
    this.helper,
    this.error,
    this.invalid = false,
    this.fillColor,
    this.edgeColor,
    this.focusLabel,
    super.key,
  });

  final a.FieldFace face;
  final Color? fillColor, edgeColor;
  final bool enabled, invalid;
  final String? label, helper, error;
  final VoidCallback? focusLabel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final alert = Color(face.palette.destructive);
    final message = error ?? helper;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: face.labelGap,
      children: [
        if (label != null)
          ExcludeSemantics(
            child: GestureDetector(
              onTap: enabled ? focusLabel : null,
              child: Text(
                label!,
                style: TextStyle(
                  fontFamily: face.labelFont,
                  color: Color(face.ink),
                  fontSize: face.labelSize,
                  fontWeight: FontWeight.values[face.labelWeight ~/ 100 - 1],
                  height: face.labelLineHeight / face.labelSize,
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
        Flexible(
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            child: Builder(
              builder: (context) {
                final focused = enabled && Focus.of(context).hasFocus;
                final offset = focused
                    ? face.focusShadowOffset
                    : face.shadowOffset;
                final radius = BorderRadius.circular(face.radius);
                final shadow = face.shadcn
                    ? const BoxShadow(
                        color: Color(0x0d000000),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      )
                    : offset > 0
                    ? BoxShadow(
                        color: Color(face.shadowColor),
                        offset: Offset(offset, offset),
                      )
                    : null;
                final edge = invalid || error != null
                    ? alert
                    : edgeColor ??
                          Color(focused ? face.focusBorder : face.border);
                return Opacity(
                  opacity: enabled ? 1 : .55,
                  child: CustomPaint(
                    painter: shadow == null
                        ? null
                        : OuterCardShadow(radius, shadow),
                    foregroundPainter: face.ascii
                        ? TerminalFrame(
                            face.font,
                            invalid || error != null
                                ? alert
                                : Color(focused ? face.ring : face.ink),
                            false,
                            focused,
                            !enabled,
                            square: true,
                          )
                        : _FieldEdges(face, edge, focused),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        color: fillColor ?? Color(face.fill),
                      ),
                      child: Semantics(label: label, child: child),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        if (message != null)
          Semantics(
            liveRegion: error != null,
            child: Text(
              message,
              style: face.textStyle.copyWith(
                fontSize: 13,
                color: error == null ? Color(face.hint) : alert,
              ),
            ),
          ),
      ],
    );
  }
}

class _FieldEdges extends CustomPainter {
  const _FieldEdges(this.face, this.edge, this.focused);
  final a.FieldFace face;
  final Color edge;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    if (face.classic) {
      final dark = face.palette.isDark;
      void bevel(double inset, int shade, int light) {
        final deep = BorderSide(color: Color(shade));
        final raised = BorderSide(color: Color(light));
        Border(
          left: deep,
          top: deep,
          bottom: raised,
          right: raised,
        ).paint(canvas, bounds.deflate(inset));
      }

      bevel(0, dark ? 0xff1c1c1c : 0xff808080, dark ? 0xff8e8e8e : 0xffffffff);
      bevel(1, 0xff000000, dark ? 0xff646464 : 0xffdfdfdf);
      if (focused) {
        final paint = Paint()..color = Color(face.ring);
        final rect = bounds.deflate(3);
        for (double x = rect.left; x < rect.right; x += 2) {
          canvas.drawRect(Rect.fromLTWH(x, rect.top, 1, 1), paint);
          canvas.drawRect(Rect.fromLTWH(x, rect.bottom - 1, 1, 1), paint);
        }
        for (double y = rect.top; y < rect.bottom; y += 2) {
          canvas.drawRect(Rect.fromLTWH(rect.left, y, 1, 1), paint);
          canvas.drawRect(Rect.fromLTWH(rect.right - 1, y, 1, 1), paint);
        }
      }
      return;
    }
    final shape = BorderRadius.circular(face.radius).toRRect(bounds);
    final pen = Paint()..style = PaintingStyle.stroke;
    canvas.drawRRect(
      shape.deflate(face.borderWidth / 2),
      pen
        ..strokeWidth = face.borderWidth
        ..color = edge,
    );
    if (!focused) return;
    final width = face.shadcn || face.brutal ? 3.0 : 2.0;
    final ring = Color(face.ring);
    canvas.drawRRect(
      shape.inflate(width / 2 + (face.shadcn ? 0 : 2)),
      pen
        ..strokeWidth = width
        ..color = face.shadcn ? ring.withValues(alpha: .5) : ring,
    );
  }

  @override
  bool shouldRepaint(_FieldEdges old) =>
      old.face != face || old.edge != edge || old.focused != focused;
}
