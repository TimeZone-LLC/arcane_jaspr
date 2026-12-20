import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/menu.dart' show ActionContent;
import 'package:arcane_ui_flutter/src/selectable_text.dart';
import 'package:flutter/material.dart';

// Disclosure labels and bodies use inline Text even when they occupy
// several lines. Keep the original line advance on both sides of the fold.
Widget disclosureText(BuildContext context, a.Widget node, Widget content) =>
    node is a.Text &&
        node is! a.TextSpan &&
        node.role == a.TextRole.inline &&
        !node.heading
    ? fractionalBlock(context, node.style, content)
    : content;

Widget styledDisclosureTrigger(
  a.DisclosureTrigger w,
  a.ArcaneTheme theme,
  Widget Function(a.Widget) render,
  bool disabled,
) {
  final face = w.face!;
  final mark = face.mark(w.expanded);
  final high = Color(face.high);
  final low = Color(face.low);
  final corners = face.roundTopOnly(w.expanded)
      ? BorderRadius.vertical(top: Radius.circular(face.radius))
      : BorderRadius.circular(face.radius);
  final iconColor = Color(
    w.chevronColor == null ? face.iconInk : w.chevronInk(theme.colors),
  );
  Widget marker(bool hover) => ExcludeSemantics(
    child: AnimatedRotation(
      duration: Duration(milliseconds: theme.reducedMotion ? 0 : 180),
      turns: face.turns(w.expanded),
      child: Container(
        width: face.intrinsicMarker ? null : face.iconWidth,
        height: face.intrinsicMarker ? null : face.iconHeight,
        alignment: face.iconTopInset > 0
            ? Alignment.topCenter
            : Alignment.center,
        padding: EdgeInsets.only(top: face.iconTopInset),
        decoration: BoxDecoration(
          border: face.bevel ? Border.all(color: low) : null,
          borderRadius: face.comic ? BorderRadius.circular(13) : null,
          color: face.bevel
              ? Color(face.well)
              : face.comic
              ? Color(face.colors.card)
              : null,
        ),
        child: DefaultTextStyle(
          style: TextStyle(
            fontFamily: theme.font,
            fontSize: face.iconSize,
            height: face.iconLineHeight,
            fontWeight: face.classic ? FontWeight.bold : FontWeight.normal,
            color: hover && face.ascii && w.chevronColor == null
                ? Color(face.colors.primary)
                : iconColor,
          ),
          child: mark == null
              ? render(a.ArcaneIcon.chevronDown(size: a.IconSize.sm))
              : Text(mark, textScaler: TextScaler.noScaling),
        ),
      ),
    ),
  );
  return MergeSemantics(
    child: Semantics(
      expanded: w.expanded,
      child: TextButton(
        onPressed: disabled ? null : w.onPressed,
        style: TextButton.styleFrom(
          splashFactory: NoSplash.splashFactory,
          overlayColor: Colors.transparent,
          padding: EdgeInsets.symmetric(
            horizontal: face.horizontal,
            vertical: face.vertical,
          ),
          minimumSize: Size.zero,
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: corners),
          foregroundColor: Color(face.colors.foreground),
          backgroundBuilder: (context, states, child) {
            final press = states.contains(WidgetState.pressed);
            final hover = states.contains(WidgetState.hovered);
            final up = BorderSide(color: press ? low : high, width: 2);
            final down = BorderSide(color: press ? high : low, width: 2);
            return DecoratedBox(
              decoration: BoxDecoration(
                color: Color(hover ? face.hoverFill : face.fill),
                borderRadius: face.bevel ? null : corners,
                border: states.contains(WidgetState.focused)
                    ? Border.all(color: Color(theme.colors.focusRing), width: 2)
                    : face.bevel
                    ? Border(top: up, left: up, bottom: down, right: down)
                    : null,
              ),
              child: child,
            );
          },
          foregroundBuilder: (context, states, child) {
            final hover = states.contains(WidgetState.hovered);
            final summary = w.summary;
            final content =
                hover &&
                    summary is a.Text &&
                    summary.style != null &&
                    (face.ascii || face.underline)
                ? Text(
                    summary.displayed,
                    maxLines: summary.maxLines,
                    softWrap: summary.wrap,
                    style: TextStyle(
                      fontFamily: summary.style!.fontFamily ?? theme.font,
                      fontWeight:
                          FontWeight.values[(summary.style!.fontWeight ??
                                  a.FontWeight.normal)
                              .index],
                      fontSize: summary.style!.fontSize,
                      height: summary.style!.height,
                      leadingDistribution: TextLeadingDistribution.even,
                      letterSpacing: summary.style!.letterSpacing,
                      color: face.ascii
                          ? Color(face.colors.primary)
                          : Color(face.colors.foreground),
                      decoration: face.underline
                          ? TextDecoration.underline
                          : null,
                    ),
                  )
                : child!;
            return Row(
              spacing: face.iconGap,
              children: [
                if (w.showChevron && face.leading) marker(hover),
                Flexible(
                  fit: face.inline ? FlexFit.loose : FlexFit.tight,
                  child: disclosureText(context, summary, content),
                ),
                if (w.showChevron && !face.leading) marker(hover),
              ],
            );
          },
        ),
        child: ActionContent(
          child: ExcludeFocus(child: IgnorePointer(child: render(w.summary))),
        ),
      ),
    ),
  );
}
