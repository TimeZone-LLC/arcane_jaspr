import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';

Widget styledPageButton(
  a.PageButton button,
  a.ArcaneTheme theme,
  Widget Function(a.Widget) render,
  FocusNode? node,
  VoidCallback? press,
) {
  final face = button.face!;
  final current = button.current;
  final edge = Color(face.edge(current));
  final icon = face.glyph(button.label!);
  final label = face.caption(button);
  final radius = BorderRadius.circular(face.radius);
  bool hover(Set<WidgetState> states) =>
      states.contains(WidgetState.pressed) ||
      states.contains(WidgetState.hovered);
  return Opacity(
    opacity: press == null && !current ? .5 : 1,
    child: TextButton(
      focusNode: node,
      onPressed: press,
      style:
          TextButton.styleFrom(
            splashFactory: NoSplash.splashFactory,
            overlayColor: Colors.transparent,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.standard,
            minimumSize: Size(face.width(button.label!), face.height),
            padding: EdgeInsets.symmetric(
              horizontal: icon == null ? 12 + face.borderWidth(current) : 0,
            ),
            backgroundColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: radius),
            textStyle: TextStyle(
              fontFamily: face.minimal
                  ? 'Hack'
                  : face.neon || face.classic
                  ? 'Arial'
                  : theme.font,
              fontSize: 14,
              fontWeight: FontWeight.values[face.weight ~/ 100 - 1],
              letterSpacing: 0,
              height: 1.4,
            ),
            backgroundBuilder: (context, states, child) {
              final down = current || states.contains(WidgetState.pressed);
              final light = Color(face.dark ? 0xff8e8e8e : 0xffffffff);
              final shade = Color(face.dark ? 0xff1c1c1c : 0xff808080);
              final first = BorderSide(color: down ? shade : light, width: 2);
              final last = BorderSide(color: down ? light : shade, width: 2);
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(face.fill(current, hover: hover(states))),
                  borderRadius: face.classic ? null : radius,
                  border: states.contains(WidgetState.focused)
                      ? Border.all(
                          color: Color(theme.colors.focusRing),
                          width: 2,
                        )
                      : face.classic
                      ? Border(
                          top: first,
                          left: first,
                          bottom: last,
                          right: last,
                        )
                      : Border.all(
                          color: edge,
                          width: face.borderWidth(current),
                        ),
                  boxShadow: [
                    if (face.brutal)
                      BoxShadow(
                        color: edge,
                        offset: Offset(face.shadow, face.shadow),
                      ),
                    if (face.style == a.ButtonStyleId.shadcn && current)
                      const BoxShadow(
                        color: Color(0x0d000000),
                        offset: Offset(0, 1),
                        blurRadius: 2,
                      ),
                  ],
                ),
                child: child,
              );
            },
          ).copyWith(
            foregroundColor: WidgetStateProperty.resolveWith(
              (states) => Color(face.ink(current, hover: hover(states))),
            ),
          ),
      child: Semantics(
        label: button.accessibleName,
        excludeSemantics: true,
        child: icon == null ? Text(label) : render(icon),
      ),
    ),
  );
}
