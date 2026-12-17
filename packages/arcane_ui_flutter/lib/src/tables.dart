import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/field_feedback.dart';
import 'package:arcane_ui_flutter/src/menu.dart' show ActionContent;
import 'package:flutter/material.dart';

Widget nativeTable(
  a.StaticTable table,
  Widget Function(a.Widget) render,
  a.ArcaneTheme theme,
) {
  final face = a.TableFace.resolve(theme);
  final columns = table.columnCount;
  if (columns == 0) return const SizedBox.shrink();
  final hasHeader = table.showHeader && table.headers.isNotEmpty;
  Widget row(int index) {
    final heading = index < 0;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: table.striped && index.isOdd && !heading
            ? Color(theme.colors.background)
            : null,
        border: table.showDividers && index < table.rows.length - 1
            ? Border(bottom: BorderSide(color: Color(theme.borderColor)))
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int col = 0; col < columns; col++)
            Expanded(
              child: Container(
                constraints: face == null
                    ? null
                    : BoxConstraints(
                        minHeight: heading ? face.headerHeight : face.rowHeight,
                      ),
                alignment: face == null ? null : Alignment.center,
                padding: face == null
                    ? const EdgeInsets.all(10)
                    : EdgeInsets.symmetric(horizontal: face.inset),
                child: Semantics(
                  container: true,
                  header: heading,
                  label: !heading && hasHeader ? table.header(col) : null,
                  child: Align(
                    alignment: switch (table.alignment(col)) {
                      a.TextAlign.right => Alignment.topRight,
                      a.TextAlign.left => Alignment.topLeft,
                      a.TextAlign.end => AlignmentDirectional.topEnd,
                      a.TextAlign.center => Alignment.topCenter,
                      _ => AlignmentDirectional.topStart,
                    },
                    child: heading
                        ? render(
                            a.Text(
                              table.header(col),
                              selectable: false,
                              weight: face == null
                                  ? a.FontWeight.w600
                                  : face.headerWeight == 700
                                  ? a.FontWeight.w700
                                  : a.FontWeight.w500,
                              style: face == null
                                  ? null
                                  : a.TextStyle(
                                      fontSize: face.headerSize,
                                      color:
                                          theme.controls?.buttonStyle ==
                                              a.ButtonStyleId.ascii
                                          ? a.Color(theme.colors.accent)
                                          : null,
                                    ),
                            ),
                          )
                        : render(table.cell(index, col)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  final body = Column(
    mainAxisSize: MainAxisSize.min,
    children: [for (int i = 0; i < table.rows.length; i++) row(i)],
  );
  return LayoutBuilder(
    builder: (context, box) {
      final minWidth =
          MediaQuery.textScalerOf(context).scale(face?.columnWidth ?? 128) *
          columns;
      final width = math.max(
        minWidth,
        box.hasBoundedWidth ? box.maxWidth : 0.0,
      );
      return Semantics(
        container: true,
        explicitChildNodes: true,
        label: table.label,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasHeader) row(-1),
                if (table.stickyHeader)
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: table.maxHeight),
                    child: SingleChildScrollView(primary: false, child: body),
                  )
                else
                  body,
              ],
            ),
          ),
        ),
      );
    },
  );
}

Widget nativeKeyValues(
  a.KeyValueTable table,
  Widget Function(a.Widget) render,
  a.ArcaneTheme theme,
) {
  return LayoutBuilder(
    builder: (context, box) {
      final width = box.hasBoundedWidth
          ? box.maxWidth
          : MediaQuery.sizeOf(context).width;
      final stack = width < MediaQuery.textScalerOf(context).scale(16) * 28;
      final keyWidth = math.min(width * .5, table.keyWidth ?? width * .35);
      return SizedBox(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, entry) in table.rows.indexed) ...[
              if (index > 0 && table.showDividers)
                Divider(height: 1, color: Color(theme.borderColor)),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Semantics(
                  container: true,
                  child: Flex(
                    direction: stack ? Axis.vertical : Axis.horizontal,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: stack ? width : keyWidth,
                        child: render(a.Text.label(entry.key)),
                      ),
                      if (stack)
                        render(entry.value)
                      else
                        Expanded(child: render(entry.value)),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

Widget nativeDataTable(
  a.DataTableView view,
  Widget Function(a.Widget) render,
  a.ArcaneTheme theme, {
  required bool disabled,
}) {
  return LayoutBuilder(
    builder: (context, box) {
      final available = box.hasBoundedWidth
          ? box.maxWidth
          : MediaQuery.sizeOf(context).width;
      final face = a.TableFace.resolve(theme, data: true);
      final compact = view.canStack && available < 600;
      final scale = MediaQuery.textScalerOf(context);
      final flexible = view.headings.where((col) => col.width == null).length;
      final selectWidth = math.max(48.0, theme.targetSize) + 16;
      final actionWidth = math.max(104.0, scale.scale(16) * 5);
      final fixed =
          view.headings.fold<double>(0, (n, col) => n + (col.width ?? 0)) +
          (view.selectable ? selectWidth : 0) +
          (view.hasAction ? actionWidth : 0);
      final cellWidth = flexible == 0
          ? 0.0
          : math.max(scale.scale(16) * 8, (available - fixed) / flexible);
      final width = compact
          ? available
          : math.max(available, fixed + flexible * cellWidth);
      final border = BorderSide(color: Color(theme.borderColor));

      Widget checkbox(String label, bool? value, a.VoidCallback? toggle) {
        return Semantics(
          label: label,
          child: FieldFeedback(
            theme: theme,
            enabled: !disabled && toggle != null,
            child: Checkbox(
              overlayColor: noOverlay,
              value: value,
              tristate: value == null,
              onChanged: disabled || toggle == null ? null : (_) => toggle(),
            ),
          ),
        );
      }

      Widget row(int index) {
        final header = index < 0;
        final record = header ? null : view.rows[index];
        final open = disabled ? null : record?.open;
        Widget cell(
          Widget child,
          double size, {
          a.DataTableTextAlign align = a.DataTableTextAlign.center,
          String? title,
          bool control = false,
        }) {
          final alignment = switch (align) {
            a.DataTableTextAlign.left => Alignment.centerLeft,
            a.DataTableTextAlign.center => Alignment.center,
            a.DataTableTextAlign.right => Alignment.centerRight,
          };
          final content = Container(
            width: compact ? width : size,
            constraints: face == null || compact
                ? null
                : BoxConstraints(
                    minHeight: header ? face.headerHeight : face.rowHeight,
                  ),
            alignment: face == null || compact ? null : Alignment.center,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Semantics(
                container: true,
                header: header,
                label: !compact && !header && view.showHeader ? title : null,
                child: Align(
                  alignment: alignment,
                  child: DefaultTextStyle.merge(
                    textAlign: TextAlign.values.byName(align.name),
                    child: child,
                  ),
                ),
              ),
            ),
          );
          if (control || open == null) return content;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: open,
            child: ActionContent(child: content),
          );
        }

        final children = <Widget>[
          if (view.selectable)
            cell(
              record == null
                  ? checkbox('Select all', view.allSelected, view.toggleAll)
                  : checkbox(
                      'Select ${record.label}',
                      record.selected,
                      record.toggle,
                    ),
              selectWidth,
              control: true,
            ),
          for (final (i, heading) in view.headings.indexed) ...[
            if (compact && view.showHeader && !header)
              cell(
                render(a.Text(heading.title, muted: true)),
                width,
                align: heading.align,
              ),
            if (!compact || !header)
              cell(
                render(record == null ? view.heading(i) : record.cells[i]),
                heading.width ?? cellWidth,
                align: heading.align,
                title: heading.title,
              ),
          ],
          if (view.hasAction && (!compact || !header))
            cell(
              record == null
                  ? const Text('Action')
                  : render(view.openButton(record)),
              actionWidth,
              control: true,
            ),
        ];
        final contents = compact
            ? Column(mainAxisSize: MainAxisSize.min, children: children)
            : Row(children: children);
        return DecoratedBox(
          key: record == null ? null : ValueKey(record.key),
          decoration: BoxDecoration(
            color: record?.selected == true
                ? Color(theme.colors.background)
                : null,
            border: view.showDividers && index < view.rows.length - 1
                ? Border(bottom: border)
                : null,
          ),
          child: contents,
        );
      }

      final body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [for (var i = 0; i < view.rows.length; i++) row(i)],
      );
      final content = SizedBox(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (view.showHeader && (!compact || view.selectable)) row(-1),
            if (view.stickyHeader)
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: view.maxHeight),
                  child: SingleChildScrollView(primary: false, child: body),
                ),
              )
            else
              body,
          ],
        ),
      );
      return Semantics(
        container: true,
        explicitChildNodes: true,
        label: view.label,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          primary: false,
          child: content,
        ),
      );
    },
  );
}
