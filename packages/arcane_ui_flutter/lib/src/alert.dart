import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/alert_face.dart';
import 'package:flutter/material.dart';

Widget _mark(AlertFace f, Widget Function(a.Widget) render) {
  final symbol = f.symbol;
  Widget mark = symbol == null
      ? DefaultTextStyle.merge(
          style: TextStyle(color: Color(f.markInk)),
          child: render(f.glyph),
        )
      : Text(
          symbol,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: f.font,
            fontSize: f.ascii
                ? 32
                : f.bold
                ? 14
                : 16,
            color: Color(f.markInk),
            height: f.neon ? 1.6 : 1,
            fontWeight: f.bold
                ? FontWeight.w900
                : f.ascii
                ? FontWeight.w700
                : FontWeight.w400,
          ),
        );
  if (!f.neon) {
    mark = Container(
      width: f.markSize,
      height: f.markSize,
      alignment: Alignment.center,
      decoration: !f.bold
          ? null
          : BoxDecoration(
              color: Color(f.tone),
              shape: f.comic ? BoxShape.circle : BoxShape.rectangle,
              border: Border.all(width: f.stroke / 2, color: Color(f.border)),
            ),
      child: mark,
    );
  }
  return ExcludeSemantics(
    child: Padding(
      padding: EdgeInsets.only(top: f.markTop),
      child: mark,
    ),
  );
}

Widget themedAlert(
  a.AlertBody body,
  AlertFace f,
  Widget Function(a.Widget) render,
) {
  final alert = body.alert;
  final messageStyle = TextStyle(
    color: Color(f.bodyInk),
    fontFamily: f.font,
    fontSize: f.bodySize,
    height: f.bodyHeight,
    fontWeight: f.brutal ? FontWeight.w500 : FontWeight.w400,
    letterSpacing: 0,
  );
  final content = Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 10,
    children: [
      Semantics(
        liveRegion: true,
        container: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: f.gap,
          children: [
            if (alert.mark != null) _mark(f, render),
            Expanded(
              child: DefaultTextStyle.merge(
                style: messageStyle,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: f.titleGap,
                  children: [
                    if (alert.title != null)
                      Text(
                        alert.title!,
                        style: TextStyle(
                          color: Color(f.titleInk),
                          fontFamily: f.titleFont,
                          fontSize: f.titleSize,
                          height: f.titleHeight,
                          letterSpacing: f.tracking,
                          fontWeight:
                              FontWeight.values[f.titleWeight ~/ 100 - 1],
                        ),
                      ),
                    if (alert.message != null) Text(alert.message!),
                    if (alert.child != null) render(alert.child!),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      if (body.actions.isNotEmpty)
        render(a.Wrap(spacing: 8, runSpacing: 8, children: body.actions)),
    ],
  );
  Border bevel(int light, int dark) {
    final high = BorderSide(color: Color(light)),
        low = BorderSide(color: Color(dark));
    return Border(top: high, left: high, right: low, bottom: low);
  }

  final inset = f.classic ? 2.0 : 0.0;
  Widget panel = Padding(
    padding: EdgeInsets.symmetric(
      horizontal: f.x - inset,
      vertical: f.y - inset,
    ),
    child: content,
  );
  if (f.classic) {
    panel = Container(
      decoration: BoxDecoration(border: bevel(f.middle, f.low)),
      child: panel,
    );
  }
  return Container(
    decoration: BoxDecoration(
      color: Color(f.fill),
      border: f.classic
          ? bevel(f.high, 0xff000000)
          : f.ascii
          ? null
          : Border.all(color: Color(f.border), width: f.stroke),
      borderRadius: f.radius == 0 ? null : BorderRadius.circular(f.radius),
      boxShadow: [
        if (f.shadow > 0)
          BoxShadow(color: Color(f.border), offset: Offset(f.shadow, f.shadow)),
      ],
    ),
    child: f.ascii
        ? Stack(
            fit: StackFit.passthrough,
            children: [
              panel,
              Positioned.fill(
                left: 5,
                right: 5,
                top: 7.5,
                bottom: 7.5,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: Color(f.tone)),
                    ),
                  ),
                ),
              ),
            ],
          )
        : panel,
  );
}
