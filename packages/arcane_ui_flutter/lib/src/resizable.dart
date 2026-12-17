import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Widget nativeResizable(
  a.ResizableLayout layout,
  Widget Function(a.Widget) render,
) {
  final across = layout.horizontal;
  final count = layout.sizes.length;
  return SizedBox(
    height: layout.config.height,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final length = across ? bounds.maxWidth : bounds.maxHeight;
        final available = length.isFinite
            ? length
            : MediaQuery.sizeOf(context).width;
        final handle = math.min(layout.extent, available / count);
        final content = available - handle * (count - 1);
        return Flex(
          direction: across ? Axis.horizontal : Axis.vertical,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, panel) in layout.config.panels.indexed) ...[
              SizedBox(
                width: across ? content * layout.sizes[i] / 100 : null,
                height: across ? null : content * layout.sizes[i] / 100,
                child: Offstage(
                  offstage: layout.sizes[i] == 0,
                  child: ExcludeFocus(
                    excluding: layout.sizes[i] == 0,
                    child: Semantics(
                      container: true,
                      explicitChildNodes: true,
                      label: layout.label(i),
                      child: SingleChildScrollView(child: render(panel.child)),
                    ),
                  ),
                ),
              ),
              if (i + 1 < count) _Divider(layout, i, handle, content),
            ],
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
  const _Divider(this.layout, this.index, this.extent, this.space);
  @override
  State<_Divider> createState() => _DividerState();
}

class _DividerState extends State<_Divider> {
  bool focused = false;
  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    final i = widget.index;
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
              alignment: Alignment.center,
              child: Container(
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
