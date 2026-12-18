import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui_flutter/src/sidebar.dart' show Win95SelectionOutline;
import 'package:flutter/material.dart';

Widget styledCalendarButton(
  CalendarButton button,
  a.ArcaneTheme theme,
  FocusNode? node,
  VoidCallback? press,
) {
  final face = button.face;
  final corners = BorderRadius.circular(face.corner);
  final ink = Color(button.ink);
  return SizedBox(
    width: button.width,
    height: button.height,
    child: Opacity(
      opacity: button.opacity,
      child: TextButton(
        focusNode: node,
        onPressed: press,
        style: TextButton.styleFrom(
          splashFactory: NoSplash.splashFactory,
          overlayColor: Colors.transparent,
          minimumSize: Size.zero,
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.standard,
          foregroundColor: ink,
          disabledForegroundColor: ink,
          backgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: corners),
          textStyle: TextStyle(
            fontFamily: face.minimal ? 'Hack' : theme.font,
            fontSize: button.sizePx,
            height: button.lineHeight,
            letterSpacing: face.comic && button.todayAction ? .585 : 0,
            fontWeight: button.bold ? FontWeight.bold : FontWeight.normal,
          ),
          backgroundBuilder: (context, states, child) {
            final down = states.contains(WidgetState.pressed);
            final hover = states.contains(WidgetState.hovered);
            final focus = states.contains(WidgetState.focused);
            final light = Color(face.dark ? 0xff8e8e8e : 0xffffffff);
            final shade = Color(face.dark ? 0xff1c1c1c : 0xff808080);
            final high = BorderSide(color: down ? shade : light, width: 2);
            final low = BorderSide(color: down ? light : shade, width: 2);
            return DecoratedBox(
              decoration: BoxDecoration(
                color: Color(button.fill),
                borderRadius: button.raised ? null : corners,
                border: focus
                    ? Border.all(color: Color(theme.colors.focusRing), width: 2)
                    : button.raised
                    ? Border(top: high, left: high, bottom: low, right: low)
                    : down || hover
                    ? Border.all(color: ink, width: down ? 2 : 1)
                    : button.lineWidth == 0
                    ? null
                    : Border.all(
                        color: Color(button.lineColor),
                        width: button.lineWidth,
                      ),
                boxShadow: [
                  if (button.shadow > 0 && !down)
                    BoxShadow(
                      color: Color(face.edge),
                      offset: Offset(button.shadow, button.shadow),
                    ),
                ],
              ),
              child: face.classic && button.active
                  ? CustomPaint(
                      foregroundPainter: const Win95SelectionOutline(2),
                      child: child,
                    )
                  : child,
            );
          },
        ),
        child: button.bracketed
            ? Text.rich(
                TextSpan(
                  style: TextStyle(color: Color(button.palette.primary)),
                  children: [
                    const TextSpan(text: '['),
                    TextSpan(
                      text: button.label,
                      style: TextStyle(color: ink),
                    ),
                    const TextSpan(text: ']'),
                  ],
                ),
                semanticsLabel: button.accessibleName,
              )
            : Text(
                button.caption,
                semanticsLabel: button.accessibleName,
                style: button.underline
                    ? TextStyle(
                        decoration: TextDecoration.underline,
                        decorationColor: ink,
                      )
                    : null,
              ),
      ),
    ),
  );
}
