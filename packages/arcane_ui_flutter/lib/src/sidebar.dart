import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/sidebar_face.dart';
import 'package:arcane_ui_flutter/src/box.dart' show DashedBorder;
import 'package:flutter/material.dart';

Widget styledSidebarButton(
  SidebarButton w,
  a.ArcaneTheme theme,
  Widget Function(a.Widget) render,
  FocusNode? node,
  VoidCallback? press,
) {
  final face = w.face;
  final radius = BorderRadius.circular(w.radius);
  final ink = Color(w.ink);
  final button = TextButton(
    focusNode: node,
    onPressed: press,
    style: TextButton.styleFrom(
      splashFactory: NoSplash.splashFactory,
      overlayColor: Colors.transparent,
      minimumSize: Size(0, w.height),
      padding: EdgeInsets.symmetric(horizontal: w.pad + w.border),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.standard,
      foregroundColor: ink,
      disabledForegroundColor: ink,
      textStyle: TextStyle(
        fontFamily: w.font,
        fontSize: w.fontSize,
        height: w.line,
        letterSpacing: 0,
        fontWeight: FontWeight.values[(w.weight / 100).round().clamp(1, 9) - 1],
      ),
      shape: RoundedRectangleBorder(borderRadius: radius),
      backgroundBuilder: (context, states, child) {
        final hover = states.contains(WidgetState.hovered);
        final press = states.contains(WidgetState.pressed);
        final focus = states.contains(WidgetState.focused);
        final border = hover && face.bold ? Color(face.edge) : Color(w.edge);
        final high = Color(face.dark ? 0xffffffff : 0xffaaaaaa);
        final low = Color(face.dark ? 0xffaaaaaa : 0xff555555);
        final top = BorderSide(color: press ? low : high, width: 2);
        final bottom = BorderSide(color: press ? high : low, width: 2);
        return DecoratedBox(
          decoration: BoxDecoration(
            color: Color(hover && face.simple ? w.selectedFill : w.fill),
            // The button clips the two-tone bevel to its outline.
            borderRadius: w.raised ? null : radius,
            border: focus
                ? Border.all(color: Color(theme.colors.focusRing), width: 2)
                : w.raised && !(face.neon && w.selected)
                ? Border(top: top, left: top, right: bottom, bottom: bottom)
                : press || w.border != 0
                ? Border.all(color: press ? ink : border, width: 2)
                : null,
          ),
          child: face.classic && w.selected
              ? Stack(
                  children: [
                    child!,
                    const Positioned.fill(
                      left: 3,
                      right: 3,
                      top: 3,
                      bottom: 3,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: DashedBorder(
                              BorderSide(color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : child,
        );
      },
      foregroundBuilder: (context, states, child) {
        final hover = states.contains(WidgetState.hovered);
        return Row(
          mainAxisSize: w.fullWidth ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: w.compact
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          spacing: w.gap,
          children: [
            if (w.tree)
              ExcludeSemantics(
                child: Text(
                  hover ? '└▶' : w.prefix,
                  style: TextStyle(
                    fontWeight: FontWeight.normal,
                    color: Color(
                      w.selected || hover
                          ? face.colors.primary
                          : face.dark
                          ? 0xff358492
                          : 0xff6da8b1,
                    ),
                  ),
                ),
              ),
            if (!w.compact && w.icon != null) render(w.icon!),
            if (!w.compact) Flexible(child: child!) else child!,
          ],
        );
      },
    ),
    child: w.compact
        ? Semantics(label: w.semanticLabel, child: render(w.icon!))
        : Text(w.label!, semanticsLabel: w.semanticLabel),
  );
  final action = w.disabled ? Opacity(opacity: .45, child: button) : button;
  return w.fullWidth
      ? action
      : Align(
          alignment: AlignmentDirectional.centerStart,
          heightFactor: 1,
          child: action,
        );
}
