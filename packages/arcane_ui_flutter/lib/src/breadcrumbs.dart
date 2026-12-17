import 'dart:ui' show SemanticsRole;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:flutter/material.dart';

Widget breadcrumbs(
  a.BreadcrumbTrail trail,
  a.BuildContext context,
  Widget Function(a.Widget) render, {
  required bool disabled,
}) {
  final source = trail.source;
  final theme = context.theme;
  final face = a.BreadcrumbFace(theme, trail);
  bool highlighted(Set<WidgetState> states) =>
      states.contains(WidgetState.hovered) ||
      states.contains(WidgetState.focused) ||
      states.contains(WidgetState.pressed);

  Widget item(int index) {
    final entry = trail.entry(index);
    final label = source.items[index].label;
    final action = disabled
        ? null
        : entry.activate ?? a.linkAction(context, entry.destination, label);
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        if (entry.icon case final icon?) render(icon),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: face.themed && action != null
                  ? null
                  : Color(entry.current ? face.current : face.link),
              fontSize: trail.fontSize,
              fontFamily: face.themed ? face.font : null,
              height: face.themed ? face.height : null,
              letterSpacing: face.themed ? 0 : null,
              fontWeight: face.themed
                  ? FontWeight.values[face.weight(entry.current) ~/ 100 - 1]
                  : null,
              decoration: action == null || face.themed
                  ? null
                  : TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: face.gap,
      children: [
        if (index > 0)
          ExcludeSemantics(
            child: ExcludeFocus(
              child: IgnorePointer(
                child: source.customSeparator == null
                    ? Text(
                        face.divider,
                        style: TextStyle(
                          fontSize: trail.fontSize,
                          fontFamily: face.iconDivider
                              ? 'ArcaneLucide'
                              : face.font,
                          package: face.iconDivider
                              ? 'arcane_ui_flutter'
                              : null,
                          color: Color(face.separator),
                          height: face.iconDivider ? 1 : face.height,
                          fontWeight:
                              FontWeight.values[face.dividerWeight ~/ 100 - 1],
                          letterSpacing: 0,
                        ),
                      )
                    : render(source.customSeparator!),
              ),
            ),
          ),
        Flexible(
          child: Semantics(
            container: true,
            selected: entry.current ? true : null,
            link: action != null && entry.destination != null,
            button: action != null && entry.destination == null,
            child: action == null
                ? content
                : face.themed
                ? TextButton(
                    onPressed: action,
                    style: ButtonStyle(
                      padding: const WidgetStatePropertyAll(EdgeInsets.zero),
                      minimumSize: const WidgetStatePropertyAll(Size.zero),
                      tapTargetSize: MaterialTapTargetSize.padded,
                      shape: const WidgetStatePropertyAll(LinearBorder()),
                      foregroundColor: WidgetStateProperty.resolveWith(
                        (states) => Color(
                          face.compact && highlighted(states)
                              ? face.current
                              : face.link,
                        ),
                      ),
                      backgroundColor: WidgetStateProperty.resolveWith(
                        (states) => face.printStyle && highlighted(states)
                            ? Color(face.palette!.primary)
                            : Colors.transparent,
                      ),
                    ),
                    child: content,
                  )
                : SurfaceAction(
                    theme: theme,
                    onTap: action,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: theme.targetSize,
                        minHeight: theme.targetSize,
                      ),
                      child: content,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  return Semantics(
    role: SemanticsRole.navigation,
    label: source.label,
    container: true,
    explicitChildNodes: true,
    child: Wrap(
      spacing: face.gap,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [for (var i = 0; i < source.items.length; i++) item(i)],
    ),
  );
}
