import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/toggle_face.dart';
import 'package:flutter/material.dart';

Widget styledToggle(
  ToggleFace face,
  a.ArcaneTheme theme,
  Widget Function(a.Widget) render,
  FocusNode? node,
  VoidCallback? press,
) {
  final classic = face.classic;
  final light = Color(
    face.plain
        ? face.bevelLight
        : face.dark
        ? 0xff8e8e8e
        : 0xffffffff,
  );
  final shade = Color(
    face.plain
        ? face.bevelDark
        : face.dark
        ? 0xff1c1c1c
        : 0xff808080,
  );
  final label = face.label;
  final ink = Color(face.ink);
  return TextButton(
    focusNode: node,
    onPressed: press,
    style: TextButton.styleFrom(
      splashFactory: NoSplash.splashFactory,
      overlayColor: Colors.transparent,
      minimumSize: Size(face.minimum, face.faceHeight),
      padding: EdgeInsets.symmetric(
        horizontal: face.paddingX + face.borderSize,
      ),
      tapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      foregroundColor: ink,
      backgroundColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(face.corner),
      ),
      textStyle: TextStyle(
        fontFamily: face.font ?? theme.font,
        fontSize: face.fontSize,
        height: face.line,
        letterSpacing: face.tracking,
        fontWeight: FontWeight.values[face.weight ~/ 100 - 1],
      ),
      foregroundBuilder: (context, states, child) {
        if (!states.contains(WidgetState.focused)) return child!;
        return DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border.all(color: Color(theme.colors.focusRing), width: 2),
            borderRadius: BorderRadius.circular(face.corner),
          ),
          child: child,
        );
      },
      backgroundBuilder: (context, states, child) {
        final down =
            (face.active && !face.plain) ||
            states.contains(WidgetState.pressed);
        final edge = BorderSide(
          color: Color(face.borderInk),
          width: face.borderSize,
        );
        final high = BorderSide(color: down ? shade : light, width: 2);
        final low = BorderSide(color: down ? light : shade, width: 2);
        return DecoratedBox(
          decoration: BoxDecoration(
            color: Color(face.fill),
            borderRadius: classic ? null : BorderRadius.circular(face.corner),
            border: classic
                ? Border(top: high, left: high, bottom: low, right: low)
                : face.plain
                ? face.dark
                      ? null
                      : Border.all(color: const Color(0xff767676))
                : face.borderSize == 0
                ? null
                : Border.fromBorderSide(edge),
            boxShadow: [
              if (face.shadow > 0)
                BoxShadow(
                  color: Color(face.edge),
                  offset: Offset(face.shadow, face.shadow),
                ),
              if (face.shadcn && !face.grouped)
                const BoxShadow(
                  color: Color(0x0d000000),
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
            ],
          ),
          child: child,
        );
      },
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (face.framed) const ExcludeSemantics(child: Text('[')),
        if (face.icon != null) render(face.icon!),
        if (face.icon != null && label != null) const SizedBox(width: 8),
        if (label != null)
          Flexible(
            child: Text(
              face.comic ? label.toUpperCase() : label,
              semanticsLabel: label,
            ),
          )
        else if (face.child != null)
          Flexible(child: render(face.child!)),
        if (face.framed) const ExcludeSemantics(child: Text(']')),
      ],
    ),
  );
}
