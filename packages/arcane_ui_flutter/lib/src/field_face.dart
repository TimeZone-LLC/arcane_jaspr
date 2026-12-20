import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/button_face.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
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

  Widget get selectIcon {
    if (ascii) return const SizedBox(width: 16);
    if (classic) return _classicArrow(this, height - 4);
    return ExcludeSemantics(
      child: Text(
        a.ArcaneIcon.chevronDown().character,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontFamily: 'ArcaneLucide',
          package: 'arcane_ui_flutter',
          fontSize: 16,
          height: 1,
          fontWeight: FontWeight.normal,
          color: Color(comic || brutal ? ink : palette.mutedForeground),
        ),
      ),
    );
  }

  EdgeInsets get padding {
    if (classic && select) return const EdgeInsets.fromLTRB(6, 2, 2, 2);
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
    // Desktop compact density otherwise removes 8px from the stylesheet's
    // vertical padding. Multiline editors size themselves from their rows.
    visualDensity: multiline ? VisualDensity.standard : null,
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
                face.comic ? label!.toUpperCase() : label!,
                style: TextStyle(
                  fontFamily: face.brutal && !face.multiline
                      ? face.font
                      : face.labelFont,
                  color: Color(face.ink),
                  fontSize: face.labelSize,
                  fontWeight: FontWeight.values[face.labelWeight ~/ 100 - 1],
                  height: face.labelLineHeight / face.labelSize,
                  letterSpacing: face.labelTracking,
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
                        ? face.select
                              ? null
                              : TerminalFrame(
                                  face.font,
                                  invalid || error != null
                                      ? alert
                                      : Color(
                                          focused
                                              ? face.palette.secondaryForeground
                                              : face.hint,
                                        ),
                                  false,
                                  focused,
                                  !enabled,
                                  square: true,
                                  dashed: true,
                                  ornament: !enabled
                                      ? '─ × '
                                      : invalid || error != null
                                      ? '─ ! '
                                      : focused
                                      ? '═╤'
                                      : '─┬',
                                )
                        : _FieldEdges(face, edge, focused),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        color: fillColor ?? Color(face.fill),
                      ),
                      child: Semantics(
                        label: label,
                        child: face.ascii && face.select
                            ? _terminalSelect(child, face, focused)
                            : child,
                      ),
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

Widget _terminalSelect(Widget menu, a.FieldFace face, bool focused) {
  Widget mark(String value, Color ink, {double? right, double size = 21.6}) =>
      Positioned(
        top: 0,
        bottom: 0,
        left: right == null ? 0 : null,
        right: right,
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: SizedBox(
              width: value == '⌄' ? 16 : null,
              child: Center(
                child: Text(
                  value,
                  style: TextStyle(
                    fontFamily: face.font,
                    fontSize: size,
                    height: 1,
                    color: ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
  final cyan = Color(face.palette.primary);
  return Stack(
    children: [
      menu,
      mark(
        focused ? '›' : '[',
        focused ? Color(face.palette.secondaryForeground) : cyan,
      ),
      mark(']', cyan, right: 0),
      mark('⌄', Color(face.hint), right: 14, size: 16),
    ],
  );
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

Widget _classicArrow(a.FieldFace field, double height) {
  final dark = field.palette.isDark;
  final top = BorderSide(color: Color(dark ? 0xff8e8e8e : 0xffffffff));
  final bottom = BorderSide(color: Color(dark ? 0xff1c1c1c : 0xff808080));
  return Container(
    width: 18.4,
    height: height,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Color(field.palette.card),
      border: Border(top: top, left: top, bottom: bottom, right: bottom),
    ),
    child: CustomPaint(
      size: const Size(8, 5),
      painter: _DownTriangle(Color(field.ink)),
    ),
  );
}

class _DownTriangle extends CustomPainter {
  final Color ink;
  const _DownTriangle(this.ink);
  @override
  void paint(Canvas canvas, Size size) {
    final triangle = Path()
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(triangle, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(_DownTriangle oldDelegate) => ink != oldDelegate.ink;
}

/// Preserve dialog keyboard navigation and expose clearing as an independent
/// action rather than consuming the trailing tap inside the dialog button.
Widget pickerTrigger(
  a.ChoiceTrigger trigger,
  a.PickerFace face,
  FocusNode? focus,
  VoidCallback? open,
) {
  final f = face.field;
  final enabled = open != null;
  final shrink = face.inline || f.ascii && face.date;
  final winMenu = f.classic && !face.date;
  final inlineInk = f.palette.isDark ? 0xffffffff : 0xff000000;
  final fill = Color(face.inline && f.palette.isDark ? 0xff6b6b6b : face.fill);
  Widget mark = Text(
    face.glyph,
    style: TextStyle(
      fontFamily: face.iconFont ? 'ArcaneLucide' : f.font,
      package: face.iconFont ? 'arcane_ui_flutter' : null,
      fontSize: winMenu ? 10 : face.iconSize,
      height: 1,
      fontWeight: FontWeight.normal,
      color: Color(face.inline ? inlineInk : face.iconInk),
    ),
  );
  if (face.iconOpacity != 1) {
    mark = Opacity(opacity: face.iconOpacity, child: mark);
  }
  if (f.ascii) {
    mark = SizedBox.square(
      dimension: face.iconSize,
      child: Center(child: mark),
    );
  } else if (winMenu) {
    mark = _classicArrow(f, face.height - 4);
  } else if (f.classic) {
    mark = SizedBox.square(dimension: 20.8, child: Center(child: mark));
  }
  Widget bracket(String value) {
    final expanded = value == '[' && !face.date && trigger.expanded;
    final glyph = Text(
      expanded ? '⌄' : value,
      style: TextStyle(
        fontFamily: f.font,
        color: Color(
          expanded ? f.palette.secondaryForeground : f.palette.primary,
        ),
        fontSize: 21.6,
      ),
    );
    // ASCII fields reserve 1.25ch even though the ornament is wider.
    return SizedBox(
      width: 1.25 * face.size * .602,
      height: 21.6 * 1.6,
      child: OverflowBox(
        alignment: value == '[' ? Alignment.centerLeft : Alignment.centerRight,
        maxWidth: double.infinity,
        child: glyph,
      ),
    );
  }

  Widget body = Padding(
    padding: EdgeInsets.only(
      left: f.ascii ? 0 : face.padding + f.borderWidth,
      right: f.ascii
          ? 0
          : winMenu
          ? 2
          : face.padding + f.borderWidth,
    ),
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: face.height),
      child: Row(
        mainAxisSize: shrink ? MainAxisSize.min : MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (f.ascii) bracket('['),
          Flexible(
            fit: shrink ? FlexFit.loose : FlexFit.tight,
            child: Text(
              trigger.label!,
              style: TextStyle(
                fontFamily: face.inline ? 'Arial' : f.font,
                fontSize: face.size,
                color: Color(face.inline ? inlineInk : f.ink),
                fontWeight: FontWeight.values[face.weight ~/ 100 - 1],
                letterSpacing: 0,
              ),
            ),
          ),
          if (f.ascii) SizedBox(width: face.size * .602),
          mark,
          if (f.ascii) bracket(']'),
        ],
      ),
    ),
  );
  if (face.inline) {
    body = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        border: f.palette.isDark
            ? null
            : Border.all(color: const Color(0xff767676)),
        borderRadius: BorderRadius.circular(3),
      ),
      child: body,
    );
  }
  // Inline, terminal and clear targets lack StyledField's focus border.
  // Shadcn's translucent outer halo also needs a solid inner edge.
  final framed = !f.ascii && !face.inline;
  Color focusColor() {
    final base = Color.alphaBlend(fill, Color(f.palette.background));
    for (final ink in [f.ring, face.inline ? inlineInk : f.ink]) {
      final painted = Color.alphaBlend(Color(ink), base);
      if (a.contrastRatio(painted.toARGB32(), base.toARGB32()) >= 3) {
        return Color(ink);
      }
    }
    return Color(a.PaletteGenerator.contrastingForeground(base.toARGB32()));
  }

  Widget focusMark([Widget? content]) => Builder(
    builder: (context) => DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: enabled && Focus.of(context).hasFocus
            ? Border.all(color: focusColor(), width: 2)
            : null,
        borderRadius: BorderRadius.circular(f.ascii ? 0 : 3),
      ),
      child: content,
    ),
  );
  Widget action(VoidCallback? tap, Widget child, {FocusNode? node}) => InkWell(
    enableFeedback: false,
    splashFactory: NoSplash.splashFactory,
    overlayColor: noOverlay,
    onTap: tap,
    focusNode: node,
    child: child,
  );
  Widget button = Semantics(
    label: trigger.accessibleName,
    button: true,
    enabled: enabled,
    expanded: trigger.expanded,
    onTap: open,
    excludeSemantics: true,
    child: action(
      open,
      framed && !f.shadcn ? body : focusMark(body),
      node: focus,
    ),
  );
  if (framed) {
    button = StyledField(
      face: f,
      enabled: enabled,
      fillColor: fill,
      edgeColor: Color(
        !face.date && trigger.expanded && (f.minimal || f.shadcn)
            ? f.focusBorder
            : face.edge,
      ),
      child: button,
    );
  }
  final control = Stack(
    children: [
      button,
      if (face.clear != null)
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: face.inline ? 16 : 36,
          child: Semantics(
            label: 'Clear date',
            button: true,
            child: action(enabled ? face.clear : null, focusMark()),
          ),
        ),
    ],
  );
  final caption = face.caption;
  final content = Flex(
    mainAxisSize: MainAxisSize.min,
    direction: face.inline ? Axis.horizontal : Axis.vertical,
    crossAxisAlignment: face.inline
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start,
    spacing: face.gap,
    children: [
      if (caption != null)
        ExcludeSemantics(
          child: Text(
            face.uppercase ? caption.toUpperCase() : caption,
            style: TextStyle(
              fontSize: face.labelSize,
              fontFamily: face.labelFont,
              letterSpacing: face.tracking,
              fontWeight: FontWeight.values[face.labelWeight ~/ 100 - 1],
              height: face.labelLine / face.labelSize,
              color: Color(face.labelInk),
            ),
          ),
        ),
      if (face.inline) Flexible(child: control) else control,
    ],
  );
  if (face.date && f.classic) {
    return Align(
      alignment: Alignment.centerLeft,
      heightFactor: 1,
      child: SizedBox(width: 192, child: content),
    );
  }
  return content;
}
