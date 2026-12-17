import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/pulse.dart';
import 'package:flutter/material.dart';

Widget nativeSkeleton(
  BuildContext context,
  a.ArcaneSkeleton item,
  a.ArcaneTheme theme,
) {
  return ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, box) {
        final available = box.hasBoundedWidth
            ? box.maxWidth
            : MediaQuery.sizeOf(context).width;
        final width = math.min(
          available,
          item.fixedWidth ?? available * (item.widthFactor ?? 1),
        );
        final height = item.circle
            ? math.min(box.maxHeight, width)
            : item.extent;
        final shape = Container(
          width: item.circle ? height : width,
          height: height,
          decoration: BoxDecoration(
            color: Color(item.fill(theme.colors)),
            borderRadius: BorderRadius.circular(item.radius(theme)),
          ),
        );
        return Align(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 1,
          heightFactor: 1,
          child: motionPulse(context, theme, item.animate, shape),
        );
      },
    ),
  );
}

Widget nativeSeparator(
  a.ArcaneSeparator item,
  a.ArcaneTheme theme,
  Widget Function(a.Widget) render,
) {
  final vertical = item.vertical;
  final color = Color(item.stroke(theme.colors));
  final margin = item.margin ?? 0;
  Widget line() {
    final paint = item.dashed
        ? CustomPaint(painter: _Dashes(vertical, color))
        : ColoredBox(color: color);
    if (vertical) {
      return LayoutBuilder(
        builder: (_, box) => SizedBox(
          width: item.thickness,
          height: item.height ?? (box.hasBoundedHeight ? box.maxHeight : 20),
          child: paint,
        ),
      );
    }
    return SizedBox(
      height: item.thickness,
      width: double.infinity,
      child: paint,
    );
  }

  final label = item.caption;
  final icon = item.icon;
  final middle = !vertical && (icon != null || (label?.isNotEmpty ?? false));
  final body = Padding(
    padding: vertical
        ? EdgeInsets.symmetric(horizontal: margin)
        : EdgeInsets.symmetric(vertical: margin),
    child: middle
        ? Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              Expanded(child: line()),
              if (icon != null) render(icon),
              if (label != null && label.isNotEmpty)
                Flexible(
                  flex: 3,
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(theme.colors.muted)),
                  ),
                ),
              Expanded(child: line()),
            ],
          )
        : line(),
  );
  final name = item.semantics;
  return name == null
      ? ExcludeSemantics(child: body)
      : Semantics(
          container: true,
          label: name,
          excludeSemantics: true,
          child: body,
        );
}

class _Dashes extends CustomPainter {
  final bool vertical;
  final Color color;
  const _Dashes(this.vertical, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final brush = Paint()..color = color;
    final extent = vertical ? size.height : size.width;
    for (double start = 0; start < extent; start += 8) {
      final length = math.min(4.0, extent - start);
      canvas.drawRect(
        vertical
            ? Rect.fromLTWH(0, start, size.width, length)
            : Rect.fromLTWH(start, 0, length, size.height),
        brush,
      );
    }
  }

  @override
  bool shouldRepaint(_Dashes oldDelegate) =>
      vertical != oldDelegate.vertical || color != oldDelegate.color;
}
