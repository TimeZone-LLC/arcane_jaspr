import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/label_face.dart';
import 'package:flutter/material.dart';

Widget _label(
  LabelFace f,
  String value, {
  Widget? leading,
  bool start = false,
}) {
  final hi = BorderSide(color: Color(f.highlight));
  final lo = BorderSide(color: Color(f.shade));
  final style = TextStyle(
    fontFamily: f.font,
    fontSize: f.size,
    fontFamilyFallback: f.font == 'Courier New'
        ? const ['Hack', 'monospace']
        : null,
    height: f.lineHeight,
    letterSpacing: f.tracking,
    fontWeight: FontWeight.values[f.weight ~/ 100 - 1],
    color: Color(f.ink),
  );
  final label = Text(
    f.uppercase ? value.toUpperCase() : value,
    semanticsLabel: value,
    style: style,
  );
  final bracket = f.bracketed;
  Widget mark(String text) => ExcludeSemantics(
    child: Text(text, style: style.copyWith(color: Color(f.mark))),
  );
  final inset = f.bevel ? 1.0 : 0.0;
  return Container(
    constraints: BoxConstraints(minWidth: f.minWidth, minHeight: f.minHeight),
    padding: EdgeInsets.symmetric(
      horizontal: f.x - inset,
      vertical: f.y - inset,
    ),
    decoration: BoxDecoration(
      color: Color(f.fill),
      borderRadius: f.radius == 0 ? null : BorderRadius.circular(f.radius),
      border: f.bevel
          ? Border(top: hi, left: hi, bottom: lo, right: lo)
          : f.stroke == 0
          ? null
          : Border.all(color: Color(f.border), width: f.stroke),
      boxShadow: [
        if (f.shadow > 0)
          BoxShadow(color: Color(f.border), offset: Offset(f.shadow, f.shadow)),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: start
          ? MainAxisAlignment.start
          : MainAxisAlignment.center,
      spacing: bracket ? 4.21436 : f.gap,
      children: [
        ?leading,
        if (bracket) mark('['),
        Flexible(child: label),
        if (bracket) mark(']'),
      ],
    ),
  );
}

Widget themedBadge(
  a.ArcaneStatusBadge badge,
  LabelFace f,
  Widget Function(a.Widget) render,
) {
  Widget? leading;
  if (badge.icon != null) {
    leading = render(badge.icon!);
  } else if (badge.hasDot) {
    leading = f.symbol != null
        ? ExcludeSemantics(
            child: Text(
              f.symbol!,
              style: TextStyle(
                fontFamily: f.font,
                fontSize: f.size,
                height: f.lineHeight,
                color: Color(f.mark),
              ),
            ),
          )
        : Container(
            width: f.diameter,
            height: f.diameter,
            decoration: BoxDecoration(
              color: Color(f.mark),
              shape: BoxShape.circle,
              border: f.dotStroke == 0
                  ? null
                  : Border.all(color: Color(f.border), width: f.dotStroke),
            ),
          );
  }
  if (!f.fitBadge) return _label(f, badge.label, leading: leading, start: true);
  return Align(
    alignment: AlignmentDirectional.centerStart,
    widthFactor: 1,
    heightFactor: 1,
    child: _label(f, badge.label, leading: leading),
  );
}

Widget themedShortcut(a.ArcaneKbd shortcut, LabelFace f) => Semantics(
  label: shortcut.label,
  excludeSemantics: true,
  child: Wrap(
    spacing: f.gap,
    runSpacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      for (final (i, key) in shortcut.parts.indexed) ...[
        if (i > 0 && shortcut.separator.isNotEmpty)
          Text(
            shortcut.separator,
            style: TextStyle(
              fontSize: 12,
              height: f.separatorHeight,
              fontWeight: FontWeight.w400,
              color: Color(f.palette.mutedForeground),
            ),
          ),
        _label(f, key),
      ],
    ],
  ),
);
