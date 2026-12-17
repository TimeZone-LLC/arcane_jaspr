import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';

enum ChoiceKind { checkbox, radio, toggle }

/// The original native control owns focus, touch, dragging, group navigation
/// and semantics. Only replace the visible indicator for a named stylesheet.
class ChoiceFace {
  ChoiceFace._(this.style, this.palette, this.kind, this.size, this.color);

  static ChoiceFace? resolve(
    a.ArcaneTheme theme,
    ChoiceKind kind,
    a.ComponentSize size,
    a.ColorVariant color,
  ) {
    final style = theme.controls?.buttonStyle;
    final palette = theme.colors.roles;
    if (style == null || palette == null) return null;
    final fill = theme.colors.fill(a.ButtonVariant.values.byName(color.name));
    return ChoiceFace._(style, palette, kind, size, Color(fill));
  }

  final a.ButtonStyleId style;
  final a.ThemePalette palette;
  final ChoiceKind kind;
  final a.ComponentSize size;
  final Color color;

  bool get ascii => style == a.ButtonStyleId.ascii;
  bool get classic => style == a.ButtonStyleId.win95;
  bool get minimal => style == a.ButtonStyleId.minimalism;
  bool get neon => style == a.ButtonStyleId.neon;
  bool get comic => style == a.ButtonStyleId.neucomic;
  bool get brutal => style == a.ButtonStyleId.neubrutalism;
  bool get radio => kind == ChoiceKind.radio;
  bool get toggle => kind == ChoiceKind.toggle;

  double metric(double sm, double md, double lg) => switch (size) {
    a.ComponentSize.sm => sm,
    a.ComponentSize.md => md,
    a.ComponentSize.lg => lg,
  };

  double get _width {
    if (ascii) return toggle ? 68 : 30;
    if (classic) return radio ? 12 : 18;
    if (toggle && !comic) {
      if (brutal) return metric(56, 72, 88);
      if (neon) return 40;
      return metric(28, 32, 40);
    }
    if (comic || brutal) return metric(20, 24, 28);
    if (neon) return metric(16, 18, 22);
    return metric(14, 16, 20);
  }

  // Material uses a 40px compact checkbox/radio and a 60px switch.
  double get slot => math.max(toggle ? 60 : 40, _width);
  double get gap => 8 + math.max(0, _width - 60);

  TextStyle label(bool enabled, {bool description = false}) => TextStyle(
    fontFamily: ascii
        ? 'ArcaneMono'
        : minimal
        ? 'Hack'
        : null,
    fontSize: description
        ? 14
        : ascii || classic
        ? 16
        : 14,
    fontWeight: description || ascii || classic || neon
        ? FontWeight.w400
        : comic || brutal
        ? FontWeight.w600
        : FontWeight.w500,
    height: ascii ? 1.6 : 1.4,
    color: Color(
      enabled && !description ? palette.foreground : palette.mutedForeground,
    ),
  );

  Widget decorate(
    Widget control, {
    required bool selected,
    required bool enabled,
    bool trailing = false,
    bool compact = false,
    double inset = 0,
  }) {
    final mark = ExcludeSemantics(
      child: IgnorePointer(
        child: Opacity(
          opacity: enabled || classic ? 1 : .5,
          child: _indicator(selected, enabled),
        ),
      ),
    );
    if (compact) {
      return Stack(
        alignment: Alignment.center,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: math.max(48, slot),
              minHeight: 48,
            ),
            child: Opacity(
              opacity: 0,
              alwaysIncludeSemantics: true,
              child: control,
            ),
          ),
          mark,
        ],
      );
    }
    return Stack(
      children: [
        control,
        PositionedDirectional(
          start: trailing ? null : inset,
          end: trailing ? inset : null,
          top: 0,
          bottom: 0,
          width: slot,
          child: Center(child: mark),
        ),
      ],
    );
  }

  Widget _indicator(bool selected, bool enabled) {
    if (ascii) {
      final glyph = switch (kind) {
        ChoiceKind.checkbox => selected ? '[×]' : '[ ]',
        ChoiceKind.radio => selected ? '(●)' : '( )',
        ChoiceKind.toggle => selected ? '────(●)' : '(●)────',
      };
      return SizedBox(
        width: _width,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            glyph,
            textDirection: TextDirection.ltr,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontFamily: 'ArcaneMono',
              fontSize: 16,
              height: 1.5,
              color: Color(selected ? palette.success : palette.primary),
            ),
          ),
        ),
      );
    }
    if (toggle && !classic && !comic) return _track(selected);
    final ink = Color(enabled ? palette.foreground : palette.mutedForeground);
    final line = Color(palette.input);
    final paper = Color(palette.card);
    final classicPaper = !enabled
        ? paper
        : palette.isDark
        ? const Color(0xff242424)
        : Colors.white;
    final outline = brutal
        ? Colors.black
        : comic
        ? (palette.isDark ? const Color(0xff767b83) : ink)
        : selected && !minimal && (!radio || neon)
        ? color
        : line;
    final fill = switch (style) {
      a.ButtonStyleId.win95 => classicPaper,
      a.ButtonStyleId.neubrutalism when radio && selected => const Color(
        0xffff6b6b,
      ),
      a.ButtonStyleId.neucomic when radio && selected => Color(
        palette.isDark ? 0xff383d44 : 0xffe5dfd2,
      ),
      _ => selected && !radio ? color : paper,
    };
    final check = classic
        ? ink
        : a.contrastRatio(fill.toARGB32(), 0xffffffff) >= 4.5
        ? Colors.white
        : Colors.black;
    final side = brutal
        ? 3.0
        : comic
        ? 2.0
        : neon && radio && selected
        ? 5.0
        : 1.0;
    final round = radio && !brutal;
    return Container(
      width: _width,
      height: _width,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        shape: round ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: round
            ? null
            : BorderRadius.circular(
                comic
                    ? 1
                    : classic || minimal || brutal
                    ? 0
                    : 4,
              ),
        border: classic ? null : Border.all(width: side, color: outline),
        boxShadow: brutal && !radio
            ? const [BoxShadow(color: Colors.black, offset: Offset(2, 2))]
            : null,
      ),
      child: CustomPaint(
        size: Size.square(_width),
        painter: _ChoicePaint(
          classic: classic,
          radio: radio,
          selected: selected && !(radio && neon),
          ink: radio && !(brutal || comic || classic) ? color : check,
        ),
      ),
    );
  }

  Widget _track(bool selected) {
    final height = brutal
        ? metric(36, 44, 52)
        : neon
        ? 22.4
        : metric(16, 18, 22);
    final track = minimal
        ? Color(selected ? palette.accent : palette.card)
        : selected
        ? color
        : Color(
            brutal
                ? palette.secondary
                : neon
                ? palette.border
                : palette.input,
          );
    final thumb = minimal
        ? selected
              ? color
              : Color(palette.mutedForeground)
        : selected && !brutal && !neon
        ? Color(palette.primaryForeground)
        : Colors.white;
    final radius = brutal || minimal
        ? 0.0
        : neon
        ? 4.0
        : 8.0;
    final thumbSize = brutal
        ? height - 10
        : neon
        ? 16.0
        : height - 2;
    return Container(
      width: _width,
      height: height,
      padding: EdgeInsets.all(
        brutal || neon
            ? 2
            : minimal
            ? 0
            : 1,
      ),
      alignment: selected
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      decoration: BoxDecoration(
        color: track,
        borderRadius: BorderRadius.circular(radius),
        border: brutal
            ? Border.all(width: 3)
            : minimal
            ? Border.all(color: Color(palette.input))
            : null,
        boxShadow: brutal
            ? const [BoxShadow(color: Colors.black, offset: Offset(3, 3))]
            : null,
      ),
      child: Container(
        width: thumbSize,
        height: thumbSize,
        decoration: BoxDecoration(
          color: thumb,
          borderRadius: BorderRadius.circular(neon ? 8 : radius),
          border: brutal ? Border.all(width: 2) : null,
        ),
      ),
    );
  }
}

class _ChoicePaint extends CustomPainter {
  const _ChoicePaint({
    required this.classic,
    required this.radio,
    required this.selected,
    required this.ink,
  });
  final bool classic, radio, selected;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint();
    if (classic) {
      for (final (n, dark, light) in const [
        (0.5, Color(0xff808080), Colors.white),
        (1.5, Colors.black, Color(0xffdfdfdf)),
      ]) {
        final edge = rect.deflate(n);
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = dark;
        if (radio) {
          canvas.drawArc(edge, math.pi * .75, math.pi, false, paint);
          canvas.drawArc(
            edge,
            -math.pi * .25,
            math.pi,
            false,
            paint..color = light,
          );
        } else {
          canvas.drawPath(
            Path()
              ..moveTo(edge.left, edge.bottom)
              ..lineTo(edge.left, edge.top)
              ..lineTo(edge.right, edge.top),
            paint,
          );
          canvas.drawPath(
            Path()
              ..moveTo(edge.right, edge.top)
              ..lineTo(edge.right, edge.bottom)
              ..lineTo(edge.left, edge.bottom),
            paint..color = light,
          );
        }
      }
    }
    if (!selected) return;
    paint
      ..color = ink
      ..style = PaintingStyle.fill;
    if (radio) {
      canvas.drawCircle(
        rect.center,
        classic ? 2 : size.shortestSide * .28,
        paint,
      );
    } else {
      final s = size.shortestSide;
      canvas.drawPath(
        Path()
          ..moveTo(s * .2, s * .51)
          ..lineTo(s * .42, s * .74)
          ..lineTo(s * .81, s * .26),
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.6, s * .13)
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_ChoicePaint old) =>
      old.selected != selected ||
      old.ink != ink ||
      old.classic != classic ||
      old.radio != radio;
}
