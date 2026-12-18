import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/resize_face.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Widget nativeResizable(
  a.ResizableLayout layout,
  Widget Function(a.Widget) render,
  a.ArcaneTheme theme,
) {
  final face = ResizeFace.resolve(theme);
  final across = layout.horizontal;
  final count = layout.sizes.length;
  return Container(
    height: layout.config.height,
    decoration: face != null && face.bold
        ? BoxDecoration(
            color: Color(face.colors.card),
            border: Border.all(width: face.frame, color: Color(face.edge)),
            boxShadow: [
              if (face.panelShadow case final shadow?)
                BoxShadow(
                  color: Color(shadow.color.value),
                  offset: Offset(shadow.offsetX, shadow.offsetY),
                ),
            ],
          )
        : null,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final length = across ? bounds.maxWidth : bounds.maxHeight;
        final available = length.isFinite
            ? length
            : MediaQuery.sizeOf(context).width;
        final handle = math.min(
          face?.width(layout.config) ?? layout.extent,
          available / count,
        );
        final target = math.min(layout.extent, available);
        final content = available - handle * (count - 1);
        final sized = face?.sizedPane(layout.config);
        final space = sized == null ? content : available;
        double paneLength(int index) {
          if (sized == null) return content * layout.sizes[index] / 100;
          final fixed = math.min(
            content,
            available * layout.sizes[sized] / 100,
          );
          return index == sized ? fixed : content - fixed;
        }

        final dividers = <Widget>[];
        double offset = 0;
        for (var i = 0; i < count - 1; i++) {
          offset += paneLength(i);
          final alignment = ResizeFace.alignment(layout, i);
          final start = offset - (target - handle) * (1 + alignment) / 2;
          dividers.add(
            PositionedDirectional(
              start: across ? start : 0,
              end: across ? null : 0,
              top: across ? 0 : start,
              bottom: across ? 0 : null,
              width: across ? target : null,
              height: across ? null : target,
              child: _Divider(layout, i, target, space, face, handle),
            ),
          );
          offset += handle;
        }
        return Stack(
          children: [
            Flex(
              direction: across ? Axis.horizontal : Axis.vertical,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, panel) in layout.config.panels.indexed) ...[
                  SizedBox(
                    width: across ? paneLength(i) : null,
                    height: across ? null : paneLength(i),
                    child: Offstage(
                      offstage: layout.sizes[i] == 0,
                      child: ExcludeFocus(
                        excluding: layout.sizes[i] == 0,
                        child: Semantics(
                          container: true,
                          explicitChildNodes: true,
                          label: layout.label(i),
                          child: SingleChildScrollView(
                            child: render(panel.child),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (i + 1 < count)
                    SizedBox(
                      width: across ? handle : null,
                      height: across ? null : handle,
                    ),
                ],
              ],
            ),
            ...dividers,
          ],
        );
      },
    ),
  );
}

class _Divider extends StatefulWidget {
  final a.ResizableLayout layout;
  final int index;
  final double extent, space;
  final ResizeFace? face;
  final double handle;
  const _Divider(
    this.layout,
    this.index,
    this.extent,
    this.space,
    this.face,
    this.handle,
  );
  @override
  State<_Divider> createState() => _DividerState();
}

class _DividerState extends State<_Divider> {
  bool focused = false;
  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    final i = widget.index;
    final face = widget.face;
    final alignment = ResizeFace.alignment(layout, i);
    final across = layout.horizontal;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final (low, high) = layout.limits(i);
    final value = layout.sizes[i];
    final colors = Theme.of(context).colorScheme;
    void drag(DragUpdateDetails details) {
      if (widget.space <= 0) return;
      layout.resize(
        i,
        details.primaryDelta! * 100 / widget.space * (across && rtl ? -1 : 1),
      );
    }

    final toggle = layout.collapsible(i) ? () => layout.toggle(i) : null;
    String percent(double n) => '${n.round()}%';
    return Semantics(
      label: 'Resize ${layout.label(i)}',
      value: percent(value),
      slider: true,
      increasedValue: value < high ? percent(layout.adjusted(i, 5)) : null,
      decreasedValue: value > low ? percent(layout.adjusted(i, -5)) : null,
      onIncrease: value < high ? () => layout.resize(i, 5) : null,
      onDecrease: value > low ? () => layout.resize(i, -5) : null,
      onTap: toggle,
      child: Focus(
        onFocusChange: (v) => setState(() => focused = v),
        onKeyEvent: (_, event) {
          if (event is KeyUpEvent) return KeyEventResult.ignored;
          final name = {
            LogicalKeyboardKey.arrowLeft: 'ArrowLeft',
            LogicalKeyboardKey.arrowRight: 'ArrowRight',
            LogicalKeyboardKey.arrowUp: 'ArrowUp',
            LogicalKeyboardKey.arrowDown: 'ArrowDown',
            LogicalKeyboardKey.home: 'Home',
            LogicalKeyboardKey.end: 'End',
            LogicalKeyboardKey.enter: 'Enter',
          }[event.logicalKey];
          if (name == null || (event is KeyRepeatEvent && name == 'Enter')) {
            return KeyEventResult.ignored;
          }
          return layout.keyPress(i, name, rtl: rtl)
              ? KeyEventResult.handled
              : KeyEventResult.ignored;
        },
        child: MouseRegion(
          cursor: across
              ? SystemMouseCursors.resizeColumn
              : SystemMouseCursors.resizeRow,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onDoubleTap: toggle,
            onHorizontalDragUpdate: across ? drag : null,
            onVerticalDragUpdate: across ? null : drag,
            child: Container(
              width: across ? widget.extent : null,
              height: across ? null : widget.extent,
              decoration: BoxDecoration(
                border: focused
                    ? Border.all(color: colors.primary, width: 2)
                    : null,
              ),
              alignment: across
                  ? AlignmentDirectional(alignment, 0)
                  : Alignment(0, alignment),
              child: face != null
                  ? _grip(face, across, layout.config.showGrip, widget.handle)
                  : Container(
                      width: across ? layout.config.handleSize : 36,
                      height: across ? 36 : layout.config.handleSize,
                      color: layout.config.showGrip
                          ? colors.onSurface
                          : colors.outline,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _grip(ResizeFace face, bool across, bool show, double width) {
  final side = BorderSide(color: Color(face.outline), width: face.leadingEdge);
  final direction = across ? Axis.vertical : Axis.horizontal;
  Widget dots() => Flex(
    direction: direction,
    mainAxisSize: MainAxisSize.min,
    spacing: face.spacing,
    children: [
      for (var i = 0; i < 3; i++)
        Container(
          width: 2,
          height: 2,
          decoration: BoxDecoration(
            color: Color(face.dot),
            shape: face.simple || face.neon
                ? BoxShape.circle
                : BoxShape.rectangle,
          ),
        ),
    ],
  );
  return Container(
    width: across ? width : double.infinity,
    height: across ? double.infinity : width,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Color(face.track(show)),
      border: face.leadingEdge > 0
          ? (across ? BorderDirectional(start: side) : Border(top: side))
          : null,
    ),
    child: !show
        ? null
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              width: across ? face.breadth : face.length,
              height: across ? face.length : face.breadth,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Color(face.fill),
                border: face.stroke == 0
                    ? null
                    : Border.all(
                        color: Color(face.outline),
                        width: face.stroke,
                      ),
                borderRadius: BorderRadius.circular(face.corner),
                boxShadow: face.brutal
                    ? [
                        BoxShadow(
                          color: Color(face.edge),
                          offset: const Offset(2, 2),
                        ),
                      ]
                    : null,
              ),
              child: face.ascii
                  ? Padding(
                      padding: const EdgeInsetsDirectional.only(end: 2),
                      child: ExcludeSemantics(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '⣿',
                            style: TextStyle(
                              fontFamily: 'ArcaneMono',
                              height: 1,
                              fontSize: 16,
                              color: Color(face.dot),
                            ),
                          ),
                        ),
                      ),
                    )
                  : dots(),
            ),
          ),
  );
}
