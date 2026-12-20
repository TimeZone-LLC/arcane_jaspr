import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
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
  bool get shadcn => style == a.ButtonStyleId.shadcn;
  bool get radio => kind == ChoiceKind.radio;
  bool get toggle => kind == ChoiceKind.toggle;
  bool get inkCheckbox => kind == ChoiceKind.checkbox && (comic || brutal);

  double metric(double sm, double md, double lg) => switch (size) {
    a.ComponentSize.sm => sm,
    a.ComponentSize.md => md,
    a.ComponentSize.lg => lg,
  };

  double get _width {
    if (ascii) {
      if (toggle) return 7 * 9.635;
      return radio ? 30 : 3 * 9.635;
    }
    if (classic) {
      if (toggle) return 24;
      return radio ? 12 : 18;
    }
    if (toggle && !comic) {
      if (brutal) return metric(56, 72, 88);
      if (neon) return 40;
      return metric(28, 32, 40);
    }
    if (comic || brutal) return metric(20, 24, 28);
    if (neon) return metric(16, 18, 22);
    return metric(14, 16, 20);
  }

  bool get _touchCheckbox =>
      kind == ChoiceKind.checkbox &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  double get checkboxHeight => _touchCheckbox
      ? kMinInteractiveDimension
      : ascii
      ? 44
      : _width;
  double get checkboxDescriptionGap => ascii || classic ? 3.2 : 4;

  // Material uses a 40px compact checkbox/radio and a 60px switch.
  double get slot => math.max(toggle ? 60 : 40, _width);
  double get gap {
    final base = switch (style) {
      a.ButtonStyleId.win95 when toggle => 6.0,
      a.ButtonStyleId.ascii when toggle || radio => 9.625,
      a.ButtonStyleId.neon => 10.0,
      a.ButtonStyleId.neucomic ||
      a.ButtonStyleId.neubrutalism => radio ? 11.2 : 10.0,
      _ => 8.0,
    };
    // The native control already reserves the slot, including any extra
    // width needed by large switches. Start the label after the painted face.
    return base + _width - slot;
  }

  // A trailing SwitchListTile uses the native switch's own width. Its
  // minLeadingWidth setting only applies when the switch leads the label.
  double get trailingGap => gap + slot - 60;

  double get radioPadding => comic || brutal ? 4 : 0;
  double get descriptionGap => comic || brutal || classic
      ? 3.2
      : neon
      ? 4
      : 0;

  double get _trackHeight {
    if (brutal) return metric(36, 44, 52);
    if (neon) return 22.4;
    return metric(16, 18, 22);
  }

  // The entire labelled row remains one hit target. The label can grow
  // beyond the stylesheet minimum when the user enlarges text.
  double get toggleHeight {
    if (classic) return 24;
    if (comic || ascii || brutal) return math.max(44, _trackHeight);
    return _trackHeight;
  }

  double radioHeight(bool enabled) {
    if (ascii || enabled) return 44;
    if (comic || brutal) return math.max(34, _width + 8);
    return _width;
  }

  Color get _hardEdge =>
      palette.isDark ? const Color(0xff080808) : Colors.black;
  Color get _input => Color(palette.input);
  Color get _disabledInk => Color(palette.isDark ? 0xffaaaaaa : 0xff808080);
  Color get _shadcnLine {
    // CSS color-mix interpolates the premultiplied channels.
    final weight = palette.isDark ? .72 : .6;
    final alpha = _input.a * weight + 1 - weight;
    return Color.lerp(
      Color(palette.foreground),
      _input.withValues(alpha: 1),
      _input.a * weight / alpha,
    )!.withValues(alpha: alpha);
  }

  List<BoxShadow>? get _shadows {
    if (brutal && !radio) {
      final offset = palette.isDark ? 1.0 : 2.0;
      return [BoxShadow(color: _hardEdge, offset: Offset(offset, offset))];
    }
    if (shadcn) {
      return const [
        BoxShadow(
          color: Color(0x0d000000),
          offset: Offset(0, 1),
          blurRadius: 2,
        ),
      ];
    }
    return null;
  }

  double _lineHeight(bool description) {
    if (classic && toggle) return 1.25;
    if (toggle) {
      if (brutal) return 1.7;
      if (comic || minimal) return 1.5;
      if (shadcn) return 1;
      return ascii ? 1.6 : 1.4;
    }
    if (description) {
      if ((shadcn || minimal) && radio) return 25.6 / 14;
      if (ascii && radio || shadcn) return 1.6;
      if (comic || brutal) return radio ? 1.35 : 1.4;
      return ascii || classic ? 1.4 : 1.5;
    }
    if (ascii || classic) return 1.6;
    if (shadcn || minimal && radio) return 1;
    if (minimal || comic && radio) return 1.5;
    if (brutal && radio) return 1.7;
    return 1.4;
  }

  TextStyle label(bool enabled, {bool description = false}) => TextStyle(
    fontFamily: ascii ? 'ArcaneMono' : null,
    fontSize: description
        ? (ascii && radio ? 14.4 : 14)
        : ascii || classic
        ? 16
        : 14,
    fontWeight: description || ascii || classic || (neon && toggle)
        ? FontWeight.w400
        : neon || (comic || brutal) && !radio
        ? FontWeight.w600
        : FontWeight.w500,
    height: _lineHeight(description),
    letterSpacing: 0,
    shadows: classic && !enabled
        ? [
            Shadow(
              color: Color(palette.isDark ? 0xff8e8e8e : 0xffffffff),
              offset: const Offset(1, 1),
            ),
          ]
        : null,
    color: classic && !enabled
        ? _disabledInk
        : !toggle && !ascii
        ? Color(
            description && !inkCheckbox
                ? palette.mutedForeground
                : palette.foreground,
          ).withValues(
            alpha: enabled || brutal && radio
                ? 1
                : comic && radio
                ? .45
                : .5,
          )
        : Color(
            (enabled || (neon || ascii) && toggle) && !description
                ? palette.foreground
                : palette.mutedForeground,
          ),
  );

  Widget decorate(
    Widget control, {
    required bool selected,
    required bool enabled,
    bool trailing = false,
    bool compact = false,
    bool hasDescription = false,
    double inset = 0,
  }) {
    final mark = ExcludeSemantics(
      child: IgnorePointer(
        child: Opacity(
          opacity: enabled || classic || ascii || (brutal && radio)
              ? 1
              : comic && radio
              ? .45
              : .5,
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
    // Align described controls with the first line of the label. Neon
    // and the illustrated checkboxes keep this alignment on wrapped text.
    final top = switch (kind) {
      ChoiceKind.checkbox when _touchCheckbox && !hasDescription => null,
      ChoiceKind.checkbox when neon => 1.0,
      ChoiceKind.checkbox when inkCheckbox => 0.0,
      _ when !hasDescription || toggle => null,
      ChoiceKind.checkbox when ascii || classic => 2.0,
      ChoiceKind.checkbox => 0.0,
      ChoiceKind.radio when shadcn || minimal => 0.0,
      ChoiceKind.radio when neon => 1.0,
      ChoiceKind.radio when classic => 11.0,
      _ => null,
    };
    return Stack(
      children: [
        // ListTile can shrink below minTileHeight when it stacks a subtitle.
        // Constrain the tile itself so the entire row accepts taps.
        if (_touchCheckbox)
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: control,
          )
        else
          control,
        PositionedDirectional(
          start: trailing ? null : inset,
          end: trailing ? inset : null,
          top: top ?? 0,
          bottom: top == null ? 0 : null,
          width: toggle ? _width : slot,
          child: Align(
            alignment: toggle
                ? Alignment.center
                : AlignmentDirectional.centerStart,
            child: mark,
          ),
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
    final ink = classic && !enabled ? _disabledInk : Color(palette.foreground);
    final paper = Color(palette.card);
    final outline = switch (style) {
      a.ButtonStyleId.neubrutalism =>
        selected ? _hardEdge : Color(palette.border),
      a.ButtonStyleId.neucomic when palette.isDark => Color(
        radio && selected ? 0xff111315 : 0xff767b83,
      ),
      a.ButtonStyleId.neucomic => const Color(0xff171717),
      a.ButtonStyleId.neon =>
        selected ? color : Color(palette.isDark ? 0xff707070 : 0xff858585),
      a.ButtonStyleId.shadcn => selected && !radio ? color : _shadcnLine,
      _ => _input,
    };
    final fill = switch (style) {
      a.ButtonStyleId.win95 => enabled ? _input : paper,
      a.ButtonStyleId.neubrutalism when radio && selected => const Color(
        0xffff6b6b,
      ),
      a.ButtonStyleId.neucomic when radio && selected => Color(
        palette.isDark ? 0xff383d44 : 0xffe5dfd2,
      ),
      a.ButtonStyleId.neon when radio || !selected => _input,
      a.ButtonStyleId.shadcn when radio || !selected =>
        palette.isDark
            ? _input.withValues(alpha: _input.a * .3)
            : Colors.transparent,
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
    final round = radio && !brutal && !classic;
    return Container(
      width: _width,
      height: _width,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: classic && radio ? null : fill,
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
        boxShadow: _shadows,
      ),
      child: !radio && selected && (neon || shadcn)
          ? Text(
              a.ArcaneIcon.check().character,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontFamily: 'ArcaneLucide',
                package: 'arcane_ui_flutter',
                fontSize: neon ? 12 : metric(12, 14, 16),
                color: check,
                height: 1,
                fontWeight: FontWeight.normal,
              ),
            )
          : minimal && !radio && selected
          ? _minimalTick(check)
          : inkCheckbox && selected
          ? Text(
              '✓',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: metric(13, 15, 17),
                color: check,
                height: 1,
                fontWeight: FontWeight.w900,
              ),
            )
          : CustomPaint(
              size: Size.square(_width),
              painter: _ChoicePaint(
                classic: classic,
                radio: radio,
                selected: selected && !(radio && neon),
                ink: !radio
                    ? check
                    : brutal
                    ? Colors.black
                    : comic || classic
                    ? ink
                    : color,
                dark: palette.isDark,
                square: brutal,
                field: fill,
                dotSize: classic
                    ? 4
                    : (brutal || comic)
                    ? 10
                    : _width / 2,
              ),
            ),
    );
  }

  Widget _minimalTick(Color ink) {
    final dimension = metric(12, 14, 16);
    final stroke = BorderSide(color: ink, width: 2);
    return FractionalTranslation(
      translation: const Offset(0, -.12),
      child: Transform.rotate(
        angle: math.pi / 4,
        child: Container(
          width: dimension * .36,
          height: dimension * .64,
          decoration: BoxDecoration(
            border: Border(right: stroke, bottom: stroke),
          ),
        ),
      ),
    );
  }

  Widget _track(bool selected) {
    final height = _trackHeight;
    final track = switch (style) {
      a.ButtonStyleId.minimalism => Color(
        selected ? palette.accent : palette.muted,
      ),
      _ when selected => color,
      a.ButtonStyleId.neubrutalism => Color(palette.secondary),
      a.ButtonStyleId.neon => Color(palette.border),
      _ =>
        palette.isDark ? _input.withValues(alpha: _input.a * .8) : _shadcnLine,
    };
    final thumb = switch (style) {
      a.ButtonStyleId.minimalism =>
        selected ? color : Color(palette.mutedForeground),
      a.ButtonStyleId.neubrutalism => Color(
        palette.isDark ? palette.foreground : palette.card,
      ),
      a.ButtonStyleId.shadcn when !palette.isDark => Color(palette.background),
      a.ButtonStyleId.shadcn => Color(
        selected ? palette.primaryForeground : palette.foreground,
      ),
      _ => Colors.white,
    };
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
      padding: neon
          ? const EdgeInsetsDirectional.fromSTEB(2, 2, 4.4, 2)
          : EdgeInsets.all(
              brutal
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
            ? Border.all(
                width: 3,
                color: selected ? _hardEdge : Color(palette.border),
              )
            : minimal
            ? Border.all(color: Color(palette.input))
            : null,
        boxShadow: _shadows,
      ),
      child: Container(
        width: thumbSize,
        height: thumbSize,
        decoration: BoxDecoration(
          color: thumb,
          borderRadius: BorderRadius.circular(neon ? 8 : radius),
          border: brutal ? Border.all(width: 2, color: _hardEdge) : null,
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
    required this.dark,
    required this.square,
    required this.dotSize,
    required this.field,
  });
  final bool classic, radio, selected, dark, square;
  final Color ink, field;
  final double dotSize;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint();
    if (classic) {
      final shade = Color(dark ? 0xff1c1c1c : 0xff808080);
      final light = Color(dark ? 0xff8e8e8e : 0xffffffff);
      final inset = Color(dark ? 0xff646464 : 0xffdfdfdf);
      if (radio) {
        // Same stepped 12-pixel ring and clipped 4-pixel dot as the web control.
        const widths = [4, 8, 10, 10, 12, 12, 12, 12, 10, 10, 8, 4];
        paint.isAntiAlias = false;
        for (var y = 0; y < widths.length; y++) {
          final start = (12 - widths[y]) ~/ 2;
          for (var x = start; x < 12 - start; x++) {
            final u = x < 6 ? x : 11 - x;
            final v = y < 6 ? y : 11 - y;
            final outer = u == start || v == (12 - widths[x]) ~/ 2;
            final inner =
                u == 1 || v == 1 || u == 2 && v <= 3 || v == 2 && u <= 3;
            final top = x + y < 11;
            paint.color = outer
                ? (top ? shade : light)
                : inner
                ? (top ? Colors.black : inset)
                : field;
            canvas.drawRect(
              Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
              paint,
            );
          }
        }
        if (selected) {
          canvas.drawRect(const Rect.fromLTWH(5, 4, 2, 4), paint..color = ink);
          canvas.drawRect(const Rect.fromLTWH(4, 5, 4, 2), paint);
        }
        return;
      }
      for (final (n, low, high) in [
        (0.5, shade, light),
        (1.5, Colors.black, inset),
      ]) {
        final edge = rect.deflate(n);
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = low;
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
          paint..color = high,
        );
      }
    }
    if (!selected) return;
    paint
      ..color = ink
      ..style = PaintingStyle.fill;
    if (classic) {
      // The Windows tick is a centered 12px mask on a seven-unit grid.
      const rows = [3, 4, 5, 4, 3, 2, 1];
      const unit = 12 / 7;
      final origin = rect.center - const Offset(6, 6);
      final tick = Path();
      for (final (x, y) in rows.indexed) {
        tick.addRect(
          Rect.fromLTWH(
            origin.dx + x * unit,
            origin.dy + y * unit,
            unit,
            2 * unit,
          ),
        );
      }
      canvas.drawPath(tick, paint);
      return;
    }
    if (radio) {
      if (square) {
        canvas.drawRect(
          Rect.fromCenter(center: rect.center, width: dotSize, height: dotSize),
          paint,
        );
      } else {
        canvas.drawCircle(rect.center, dotSize / 2, paint);
      }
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
      old.radio != radio ||
      old.dark != dark ||
      old.square != square ||
      old.dotSize != dotSize ||
      old.field != field;
}
