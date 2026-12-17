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
              color: Color(
                entry.current ? theme.colors.ink : theme.colors.muted,
              ),
              fontSize: trail.fontSize,
              decoration: action == null ? null : TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (index > 0)
          ExcludeSemantics(
            child: ExcludeFocus(
              child: IgnorePointer(
                child: source.customSeparator == null
                    ? Text(
                        trail.divider,
                        style: TextStyle(fontSize: trail.fontSize),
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
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [for (var i = 0; i < source.items.length; i++) item(i)],
    ),
  );
}
