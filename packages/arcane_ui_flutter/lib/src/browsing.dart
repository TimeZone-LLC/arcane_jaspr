import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/tab_face.dart';
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';

class NativeTabBar extends StatefulWidget {
  final a.ArcaneTabBar bar;
  final Widget Function(a.Widget) render;
  final a.ArcaneTheme theme;
  const NativeTabBar(this.bar, this.render, this.theme, {super.key});
  @override
  State<NativeTabBar> createState() => _Tabs();
}

class _Tabs extends State<NativeTabBar> {
  final nodes = <FocusNode>[];

  @override
  void dispose() {
    for (final node in nodes) {
      node.dispose();
    }
    super.dispose();
  }

  KeyEventResult handleKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final from = nodes.indexWhere((n) => n.hasFocus);
    if (from < 0) return KeyEventResult.ignored;
    final key = {
      LogicalKeyboardKey.arrowRight: 'ArrowRight',
      LogicalKeyboardKey.arrowLeft: 'ArrowLeft',
      LogicalKeyboardKey.home: 'Home',
      LogicalKeyboardKey.end: 'End',
    }[event.logicalKey];
    if (key == null) return KeyEventResult.ignored;
    final next = widget.bar.destination(
      from,
      key,
      rtl: Directionality.of(context) == TextDirection.rtl,
    );
    if (next == null) return KeyEventResult.ignored;
    nodes[next].requestFocus();
    widget.bar.select(next);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final bar = widget.bar;
    while (nodes.length > bar.tabs.length) {
      nodes.removeLast().dispose();
    }
    while (nodes.length < bar.tabs.length) {
      nodes.add(FocusNode());
    }
    if (nodes.isEmpty) return const SizedBox.shrink();
    final active = bar.active;
    final tabStop = bar.tabStop;
    final face = TabFace.resolve(widget.theme);
    final gap = face?.gap ?? 8.0;
    final palette = widget.theme.colors;
    final tabButtons = <Widget>[];
    for (final (i, item) in bar.tabs.indexed) {
      final selected = i == active;
      final variant = selected
          ? a.ButtonVariant.primary
          : a.ButtonVariant.outline;
      final press = item.disabled ? null : () => bar.select(i);
      nodes[i].skipTraversal = i != tabStop;
      Widget button = Semantics(
        role: SemanticsRole.tab,
        container: true,
        selected: selected,
        enabled: !item.disabled,
        label: item.caption,
        onTap: press,
        excludeSemantics: true,
        child: OutlinedButton(
          focusNode: nodes[i],
          onPressed: press,
          style: face == null
              ? OutlinedButton.styleFrom(
                  overlayColor: Colors.transparent,
                  minimumSize: Size(
                    widget.theme.targetSize,
                    widget.theme.targetSize,
                  ),
                  backgroundBuilder: buttonFeedback(
                    widget.theme,
                    variant,
                    borderWidth: 1,
                  ),
                  backgroundColor: Color(palette.fill(variant)),
                  foregroundColor: Color(palette.foreground(variant)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(widget.theme.radius),
                  ),
                  side: BorderSide(
                    color: Color(selected ? palette.accent : palette.muted),
                  ),
                )
              : _tabButton(face, selected),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              if (item.icon != null) widget.render(item.icon!),
              Text(
                face?.ascii == true && selected
                    ? '[ ${item.caption} ]'
                    : face?.comic == true
                    ? item.caption.toUpperCase()
                    : item.caption,
              ),
            ],
          ),
        ),
      );
      if (selected && face != null && (face.brutal || face.comic)) {
        button = DecoratedBox(
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Color(face.shadow),
                offset: Offset(face.shadowOffset, face.shadowOffset),
              ),
            ],
          ),
          child: button,
        );
        if (face.comic) {
          button = Transform.rotate(angle: -.7 * math.pi / 180, child: button);
        }
      }
      tabButtons.add(button);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: bar.panelGap ?? face?.panelGap ?? 16,
      children: [
        Semantics(
          role: SemanticsRole.tabBar,
          container: true,
          explicitChildNodes: true,
          label: bar.label,
          child: Focus(
            canRequestFocus: false,
            includeSemantics: false,
            onKeyEvent: handleKey,
            child: LayoutBuilder(
              builder: (context, bounds) {
                if (!bar.fill || !bounds.hasBoundedWidth) {
                  return _strip(
                    face,
                    Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: tabButtons,
                    ),
                  );
                }
                final min = MediaQuery.textScalerOf(context).scale(100);
                final count = ((bounds.maxWidth + 8) / (min + 8)).floor().clamp(
                  1,
                  tabButtons.length,
                );
                final width = (bounds.maxWidth - 8 * (count - 1)) / count;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final button in tabButtons)
                      SizedBox(width: width, child: button),
                  ],
                );
              },
            ),
          ),
        ),
        if (bar.panel != null && active >= 0)
          Semantics(
            role: SemanticsRole.tabPanel,
            container: true,
            label: bar.tabs[active].caption,
            child: KeyedSubtree(
              key: ValueKey(active),
              child: face?.classic == true
                  ? Container(
                      color: Color(face!.palette.card),
                      padding: const EdgeInsets.all(13.6),
                      child: widget.render(bar.panel!),
                    )
                  : widget.render(bar.panel!),
            ),
          ),
      ],
    );
  }
}

class _TabPrint extends CustomPainter {
  const _TabPrint(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (double y = 3; y < size.height - 2; y += 4) {
      for (double x = 3; x < size.width - 2; x += 4) {
        canvas.drawCircle(Offset(x, y), .7, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_TabPrint old) => old.color != color;
}

Widget _strip(TabFace? face, Widget child) {
  if (face == null) return child;
  return Align(
    alignment: AlignmentDirectional.centerStart,
    child: Container(
      constraints: BoxConstraints(minHeight: face.modern ? 36 : 0),
      padding: EdgeInsets.all(face.inset),
      decoration: BoxDecoration(
        color: Color(face.frameFill),
        borderRadius: BorderRadius.circular(face.frameRadius),
        border: face.frame > 0
            ? Border.all(color: Color(face.palette.border), width: face.frame)
            : null,
      ),
      child: child,
    ),
  );
}

ButtonStyle _tabButton(TabFace face, bool selected) {
  final border = face.edge == 0
      ? BorderSide.none
      : BorderSide(color: Color(face.border(selected)), width: face.edge);
  return OutlinedButton.styleFrom(
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    elevation: 0,
    minimumSize: Size(0, face.height(selected)),
    padding: EdgeInsets.symmetric(
      horizontal: face.horizontal(selected) + face.edge,
    ),
    backgroundBuilder: face.comic && selected
        ? (_, _, child) => CustomPaint(
            painter: _TabPrint(Color(face.ink(true)).withValues(alpha: .12)),
            child: child,
          )
        : null,
    backgroundColor: Color(face.fill(selected)),
    foregroundColor: Color(face.ink(selected)),
    overlayColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(face.radius),
    ),
    side: border,
    textStyle: TextStyle(
      fontFamily: face.font,
      fontSize: face.fontSize,
      letterSpacing: face.comic ? .585 : 0,
      fontWeight: FontWeight.values[face.weight ~/ 100 - 1],
      height: face.lineHeight / face.fontSize,
    ),
  ).copyWith(
    side: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.focused)
          ? BorderSide(color: Color(face.palette.ring), width: 2)
          : border,
    ),
    backgroundColor: WidgetStateProperty.resolveWith(
      (states) => Color(
        states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.hovered) && !selected
            ? face.palette.muted
            : face.fill(selected),
      ),
    ),
  );
}

class NativeScrollArea extends StatefulWidget {
  final a.ArcaneScrollArea area;
  final Widget child;
  final a.ArcaneTheme theme;
  const NativeScrollArea(this.area, this.child, this.theme, {super.key});
  @override
  State<NativeScrollArea> createState() => _Area();
}

class _Area extends State<NativeScrollArea> {
  final vertical = ScrollController(), horizontal = ScrollController();
  // The optional scrollbar and hover wrappers can change independently of
  // the scroll positions, focused editor and keyed state in the viewport.
  final viewport = GlobalKey();
  bool hover = false;
  @override
  void dispose() {
    vertical.dispose();
    horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final area = widget.area;
    final frame = area.frame(widget.theme);
    final padding =
        area.padding ?? (frame == null ? null : const a.EdgeInsets.all(16));
    // The viewport invalidates its paint on every offset change. Retain
    // the document below it so a scroll can translate the same layer
    // without recording every paragraph and control, including clipped ones.
    Widget child = RepaintBoundary(child: widget.child);
    if (padding != null) {
      child = Padding(
        padding: EdgeInsets.fromLTRB(
          padding.left,
          padding.top,
          padding.right,
          padding.bottom,
        ),
        child: child,
      );
    }
    if (area.horizontal) {
      child = SingleChildScrollView(
        controller: horizontal,
        scrollDirection: Axis.horizontal,
        child: child,
      );
    }
    if (area.vertical) {
      child = SingleChildScrollView(
        key: area.scrollPersistenceId == null
            ? null
            : PageStorageKey<String>(area.scrollPersistenceId!),
        controller: vertical,
        child: child,
      );
    }
    child = KeyedSubtree(key: viewport, child: child);
    final visible =
        area.scrollbar == a.ScrollbarVisibility.always ||
        area.scrollbar == a.ScrollbarVisibility.hover && hover;
    if (area.scrollbar != a.ScrollbarVisibility.hidden) {
      for (final axis in [
        if (area.vertical) Axis.vertical,
        if (area.horizontal) Axis.horizontal,
      ]) {
        child = RawScrollbar(
          controller: axis == Axis.vertical ? vertical : horizontal,
          notificationPredicate: (n) =>
              n.metrics.axis == axis &&
              n.depth == (area.vertical && axis == Axis.horizontal ? 1 : 0),
          thickness: area.thickness,
          thumbVisibility: visible,
          trackVisibility: visible && area.trackColor != null,
          thumbColor: area.thumbColor == null
              ? Theme.of(context).colorScheme.onSurfaceVariant
              : Color(area.thumbColor!.value),
          trackColor: area.trackColor == null
              ? null
              : Color(area.trackColor!.value),
          child: child,
        );
      }
    }
    child = ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: child,
    );
    if (area.scrollbar == a.ScrollbarVisibility.hover) {
      child = MouseRegion(
        onEnter: (_) => setState(() => hover = true),
        onExit: (_) => setState(() => hover = false),
        child: child,
      );
    }
    if (frame != null) {
      final edge = Color(frame.edge);
      child = Container(
        decoration: BoxDecoration(
          color: Color(frame.fill),
          border: Border.all(color: edge, width: frame.border),
          borderRadius: BorderRadius.circular(frame.radius),
          boxShadow: [
            if (frame.depth > 0)
              BoxShadow(color: edge, offset: Offset(frame.depth, frame.depth)),
          ],
        ),
        child: child,
      );
    }
    return Semantics(
      label: area.label,
      container: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: area.maxWidth ?? double.infinity,
          maxHeight: area.maxHeight ?? double.infinity,
        ),
        child: SizedBox(width: area.width, height: area.height, child: child),
      ),
    );
  }
}

class NativeCommandRegion extends StatefulWidget {
  final Widget child;
  const NativeCommandRegion({required this.child, super.key});
  @override
  State<NativeCommandRegion> createState() => _CommandRegionState();
}

class _CommandRegionState extends State<NativeCommandRegion> {
  final region = FocusNode(skipTraversal: true, canRequestFocus: false);
  @override
  void dispose() {
    region.dispose();
    super.dispose();
  }

  void move(int step) {
    final nodes = WidgetOrderTraversalPolicy()
        .sortDescendants(region.traversalDescendants, region)
        .toList();
    final current = nodes.indexWhere((node) => node.hasPrimaryFocus);
    if (current < 0) return;
    final next = nodes[(current + step) % nodes.length];
    next.requestFocus();
    if (next.context != null) {
      Scrollable.ensureVisible(next.context!, alignment: 0.5);
    }
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: region,
    skipTraversal: true,
    canRequestFocus: false,
    child: CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => move(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => move(-1),
      },
      // Announce headings and keyboard hints in their own reading order.
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: widget.child,
      ),
    ),
  );
}

/// Each embedded list owns its position independently of the page scroll.
class NativeVirtualList extends StatefulWidget {
  final a.ListView list;
  final double viewportHeight;
  final IndexedWidgetBuilder buildItem;
  const NativeVirtualList(
    this.list,
    this.viewportHeight,
    this.buildItem, {
    super.key,
  });

  @override
  State<NativeVirtualList> createState() => _VirtualListState();
}

class _VirtualListState extends State<NativeVirtualList> {
  late final ScrollController controller;
  late double offset;
  bool applying = false;

  @override
  void initState() {
    super.initState();
    final list = widget.list;
    offset = list.clampOffset(
      list.scrollTop,
      viewportHeight: widget.viewportHeight,
    );
    controller = ScrollController(
      initialScrollOffset: offset,
      keepScrollOffset: false,
    )..addListener(report);
  }

  void report() {
    if (applying || !controller.hasClients) return;
    final position = controller.position;
    if (!position.hasContentDimensions) return;
    final next = position.pixels.clamp(0.0, position.maxScrollExtent);
    if (next == offset) return;
    offset = next;
    widget.list.onScroll?.call(next);
  }

  @override
  void didUpdateWidget(NativeVirtualList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final list = widget.list;
    final previous = oldWidget.list;
    final requested = list.scrollTop != previous.scrollTop;
    if ((!requested || offset == list.scrollTop) &&
        widget.viewportHeight == oldWidget.viewportHeight &&
        list.itemCount == previous.itemCount &&
        list.itemExtent == previous.itemExtent) {
      return;
    }
    // A filter may have shortened the list. Wait for the new viewport bounds
    // before jumping, and avoid cancelling a user drag on a parent echo.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !controller.hasClients) return;
      final position = controller.position;
      if (!position.hasContentDimensions) return;
      final target = requested ? list.scrollTop : offset;
      final next = target.isNaN
          ? 0.0
          : target.clamp(0.0, position.maxScrollExtent);
      final changed = next != offset;
      offset = next;
      if (position.pixels != next) {
        applying = true;
        try {
          controller.jumpTo(next);
        } finally {
          applying = false;
        }
      }
      if (!requested && changed) widget.list.onScroll?.call(next);
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.list;
    return SizedBox(
      height: widget.viewportHeight,
      child: CustomScrollView(
        controller: controller,
        semanticChildCount: list.itemCount,
        scrollCacheExtent: ScrollCacheExtent.pixels(
          list.itemExtent * list.overscan,
        ),
        slivers: [_VirtualRows(list, widget.buildItem)],
      ),
    );
  }
}

// The visible fixed-height boxes can stay identical when a filter changes
// thousands of rows beyond the viewport. Invalidate the scroll extent even
// then, without replacing the position or the state of visible rows.
class _VirtualRows extends SliverFixedExtentList {
  _VirtualRows(a.ListView list, IndexedWidgetBuilder buildItem)
    : super.builder(
        itemExtent: list.itemExtent,
        itemCount: list.itemCount,
        itemBuilder: buildItem,
      );

  @override
  SliverMultiBoxAdaptorElement createElement() => _VirtualRowsElement(this);
}

class _VirtualRowsElement extends SliverMultiBoxAdaptorElement {
  _VirtualRowsElement(_VirtualRows super.widget);

  @override
  void update(_VirtualRows newWidget) {
    final previous = (widget as _VirtualRows).delegate.estimatedChildCount;
    super.update(newWidget);
    if (newWidget.delegate.estimatedChildCount != previous) {
      renderObject.markNeedsLayout();
    }
  }
}
