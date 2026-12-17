import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui_flutter/src/button_face.dart';
import 'package:flutter/material.dart';

Widget decorateCard(CardFace face, Widget surface) {
  if (face.ascii || face.classic) {
    return CustomPaint(
      foregroundPainter: face.classic
          ? Win95Bevel(face.dark, false, 0)
          : TerminalFrame(
              'ArcaneMono',
              Color(face.edge),
              false,
              false,
              false,
              ornament: '─ ✦ ',
            ),
      child: surface,
    );
  }
  final shadows = face.shadows;
  if (shadows.isEmpty) return surface;
  return DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(face.radius),
      boxShadow: [
        for (final shadow in shadows)
          BoxShadow(
            color: Color(shadow.color.value),
            offset: Offset(shadow.offsetX, shadow.offsetY),
            blurRadius: shadow.blurRadius,
          ),
      ],
    ),
    child: surface,
  );
}

Widget emptyIllustration(EmptyIllustration art, a.ArcaneTheme theme) =>
    ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          art.text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'ArcaneMono',
            fontSize: 16,
            height: 1,
            color: Color(theme.colors.accent),
          ),
        ),
      ),
    );
