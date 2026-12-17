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
        final style = theme.controls?.buttonStyle;
        final ascii = style == a.ButtonStyleId.ascii;
        final classic = style == a.ButtonStyleId.win95;
        final color = Color(item.surface(theme));
        final shape = Container(
          width: item.circle ? height : width,
          height: height,
          decoration: BoxDecoration(
            color: ascii || classic ? null : color,
            border: style == a.ButtonStyleId.neubrutalism
                ? Border.all(
                    width: 2,
                    color: theme.colors.roles?.isDark == true
                        ? const Color(0xff080808)
                        : Colors.black,
                  )
                : null,
            borderRadius: BorderRadius.circular(item.radius(theme)),
          ),
          child: ascii
              ? ClipRect(
                  child: Text(
                    '░░▒▒▓▓▒▒' * 9,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1,
                      fontFamily: 'ArcaneMono',
                      color: color,
                    ),
                  ),
                )
              : classic
              ? const CustomPaint(painter: _Dither())
              : null,
        );
        return Align(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 1,
          heightFactor: 1,
          child: motionPulse(context, theme, item.animate && !classic, shape),
        );
      },
    ),
  );
}

class _Dither extends CustomPainter {
  const _Dither();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..isAntiAlias = false
      ..color = Colors.white;
    canvas.drawRect(Offset.zero & size, paint);
    paint.color = const Color(0xffc0c0c0);
    final dots = Path();
    for (double y = 1; y < size.height - 1; y++) {
      for (double x = 1 + y % 2; x < size.width - 1; x += 2) {
        dots.addRect(Rect.fromLTWH(x, y, 1, 1));
      }
    }
    canvas.drawPath(dots, paint);
    paint.color = const Color(0xff808080);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 1), paint);
    canvas.drawRect(Rect.fromLTWH(0, 0, 1, size.height), paint);
  }

  @override
  bool shouldRepaint(_Dither oldDelegate) => false;
}

Widget nativeSeparator(
  a.ArcaneSeparator item,
  a.ArcaneTheme theme,
  Widget Function(a.Widget) render,
) {
  final vertical = item.vertical;
  final style = item.labelStyle(theme);
  final id = theme.controls?.buttonStyle;
  final terminal = id == a.ButtonStyleId.ascii;
  final classic = id == a.ButtonStyleId.win95;
  final comic = id == a.ButtonStyleId.neucomic;
  final bold = comic || id == a.ButtonStyleId.neubrutalism;
  final palette = theme.colors.roles;
  final dark = palette?.isDark == true;
  final label = item.caption;
  final icon = item.icon;
  final captioned = !vertical && label != null && label.isNotEmpty;
  final stacked =
      captioned && icon == null && (classic || id == a.ButtonStyleId.neon);
  final asciiRule = terminal && captioned && item.color == null;
  final color = Color(
    asciiRule
        ? (dark ? 0xff358492 : 0xff6da8b1)
        : style != null && item.color == null
        ? palette?.border ?? item.stroke(theme.colors)
        : item.stroke(theme.colors),
  );
  final margin = item.margin ?? 0;
  Widget line({bool inset = false}) {
    final bevel = inset && classic && item.color == null && !item.dashed;
    final paint = item.dashed
        ? CustomPaint(painter: _Dashes(vertical, color))
        : bevel
        ? DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Color(dark ? 0xff4a4a4a : 0xff808080)),
                bottom: BorderSide(
                  color: Color(dark ? 0xff8e8e8e : 0xffffffff),
                ),
              ),
            ),
          )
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
      height: bevel ? 2 : item.thickness,
      width: double.infinity,
      child: paint,
    );
  }

  Widget content() {
    if (vertical || (!captioned && icon == null)) return line();
    if (stacked) {
      // Keep the caption and the lower rule visible inside Flutter's layout.
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          line(inset: true),
          Text(
            label,
            style: TextStyle(
              color: Color(palette?.foreground ?? theme.colors.ink),
              fontSize: 16,
              fontFamily: theme.font,
              height: 1.6,
            ),
          ),
          line(),
        ],
      );
    }
    final row = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: style == null
          ? 8
          : terminal
          ? 0
          : 16,
      children: [
        Expanded(child: line()),
        if (icon != null) render(icon),
        if (captioned)
          Flexible(
            flex: terminal ? 2 : 3,
            fit: terminal ? FlexFit.tight : FlexFit.loose,
            child: Text(
              bold ? label.toUpperCase() : label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: asciiRule
                    ? color
                    : Color(style?.color?.value ?? theme.colors.muted),
                fontSize: style?.fontSize,
                fontFamily: comic ? theme.font : style?.fontFamily,
                height: style?.height,
                letterSpacing: style?.letterSpacing,
                fontWeight: style?.fontWeight == a.FontWeight.w500
                    ? FontWeight.w500
                    : FontWeight.normal,
              ),
            ),
          ),
        Expanded(child: line()),
      ],
    );
    return bold && captioned
        ? ColoredBox(color: Color(comic ? 0xff171717 : 0xff000000), child: row)
        : row;
  }

  final body = Padding(
    padding: vertical
        ? EdgeInsets.symmetric(horizontal: margin)
        : EdgeInsets.symmetric(vertical: margin),
    child: content(),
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
