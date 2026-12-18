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
        final brutal = style == a.ButtonStyleId.neubrutalism;
        final dark = theme.colors.roles?.isDark == true;
        final edge = dark ? const Color(0xff080808) : Colors.black;
        final depth = dark ? 1.0 : 2.0;
        final shape = Container(
          width: item.circle ? height : width,
          height: height,
          decoration: BoxDecoration(
            color: ascii || classic ? null : color,
            border: brutal ? Border.all(width: 2, color: edge) : null,
            boxShadow: brutal
                ? [BoxShadow(color: edge, offset: Offset(depth, depth))]
                : null,
            gradient: style == a.ButtonStyleId.minimalism
                ? LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    tileMode: TileMode.repeated,
                    colors: [color, Color(theme.colors.background)],
                    stops: const [.75, .75],
                    transform: const _StripePeriod(),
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
              ? CustomPaint(painter: _Dither(dark))
              : null,
        );
        final pulse = item.pulse(theme);
        final moving =
            pulse != null && !MediaQuery.disableAnimationsOf(context);
        return Align(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 1,
          heightFactor: 1,
          child: moving
              ? motionPulse(
                  context,
                  theme,
                  true,
                  shape,
                  start: pulse.start,
                  end: pulse.end,
                  duration: Duration(milliseconds: pulse.milliseconds),
                  steps: pulse.steps,
                  curve: style == a.ButtonStyleId.shadcn
                      ? const Cubic(.4, 0, .6, 1)
                      : Curves.easeInOut,
                )
              : brutal
              ? Opacity(opacity: item.restingOpacity(theme), child: shape)
              : shape,
        );
      },
    ),
  );
}

class _StripePeriod extends GradientTransform {
  const _StripePeriod();
  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.diagonal3Values(8 / math.max(1, bounds.width), 1, 1);
}

class _Dither extends CustomPainter {
  final bool dark;
  const _Dither(this.dark);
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
    paint.color = dark ? const Color(0xff1c1c1c) : const Color(0xff808080);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 1), paint);
    canvas.drawRect(Rect.fromLTWH(0, 0, 1, size.height), paint);
    paint.color = dark ? const Color(0xff8e8e8e) : Colors.white;
    canvas.drawRect(Rect.fromLTWH(0, size.height - 1, size.width, 1), paint);
    canvas.drawRect(Rect.fromLTWH(size.width - 1, 0, 1, size.height), paint);
  }

  @override
  bool shouldRepaint(_Dither oldDelegate) => oldDelegate.dark != dark;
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
  final color = Color(item.ruleColor(theme));
  final margin = item.margin ?? 0;
  Widget line({bool inset = false}) {
    final bevel = inset && classic && item.color == null && !item.dashed;
    final shade = BorderSide(color: Color(dark ? 0xff1c1c1c : 0xff808080));
    final highlight = BorderSide(color: Color(dark ? 0xff8e8e8e : 0xffffffff));
    final paint = item.dashed
        ? CustomPaint(painter: _Dashes(vertical, color))
        : bevel
        ? DecoratedBox(
            decoration: BoxDecoration(
              border: vertical
                  ? Border(left: shade, right: highlight)
                  : Border(top: shade, bottom: highlight),
            ),
          )
        : ColoredBox(color: color);
    if (vertical) {
      return LayoutBuilder(
        builder: (_, box) => SizedBox(
          width: bevel ? 2 : item.thickness,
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
    if (vertical || (!captioned && icon == null)) return line(inset: classic);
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
    final row = LayoutBuilder(
      builder: (_, bounds) => Row(
        spacing: style == null
            ? 8
            : terminal
            ? 0
            : 16,
        children: [
          Expanded(child: line()),
          if (terminal && captioned) const Spacer(),
          if (icon != null) render(icon),
          if (captioned)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: bounds.maxWidth * .6),
              child: Text(
                bold ? label.toUpperCase() : label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: terminal
                      ? color
                      : Color(style?.color?.value ?? theme.colors.muted),
                  fontSize: style?.fontSize,
                  fontFamily: style?.fontFamily,
                  height: style?.height,
                  letterSpacing: style?.letterSpacing,
                  fontWeight: style?.fontWeight == a.FontWeight.w500
                      ? FontWeight.w500
                      : FontWeight.normal,
                ),
              ),
            ),
          if (terminal && captioned) const Spacer(),
          Expanded(child: line()),
        ],
      ),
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
