import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/gestures.dart'
    show
        DragStartBehavior,
        PanGestureRecognizer,
        PointerDeviceKind,
        PointerEvent,
        PointerCancelEvent;
import 'package:flutter/material.dart';

class NativeGalleryGrip extends StatefulWidget {
  final a.GalleryGrip grip;
  final Widget child;
  const NativeGalleryGrip(this.grip, this.child, {super.key});
  @override
  State<NativeGalleryGrip> createState() => _GripState();
}

class _GripState extends State<NativeGalleryGrip> {
  Offset delta = Offset.zero;
  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.grab,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      dragStartBehavior: DragStartBehavior.down,
      onPanDown: (_) => delta = Offset.zero,
      onPanUpdate: (event) => delta += event.delta,
      onPanEnd: (_) => widget.grip.release(
        delta.dx,
        delta.dy,
        rtl: Directionality.of(context) == TextDirection.rtl,
      ),
      child: SizedBox.square(dimension: 44, child: Center(child: widget.child)),
    ),
  );
}

class NativeGalleryBoard extends StatelessWidget {
  final a.GalleryBoard board;
  final Widget Function(a.Widget) render;
  const NativeGalleryBoard(this.board, this.render, {super.key});

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _Tiles(
        board,
        Directionality.of(context),
        Theme.of(context).colorScheme.onSurface,
        [
          for (final (index, id) in board.keys.indexed)
            Column(
              key: ValueKey(id),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Handle(board, index, render(board.handle(index))),
                render(board.tile(index, board.extent)),
              ],
            ),
        ],
      ),
      Semantics(
        liveRegion: true,
        label: board.interaction.message,
        child: const SizedBox.shrink(),
      ),
    ],
  );
}

// Claim a handle before the parent viewport interprets a slow vertical
// gesture as scrolling. Leave the media and the rest of the page scrollable.
class _HandlePan extends PanGestureRecognizer {
  bool outline = false;

  // Flutter reports onEnd even for an accepted pan that the OS cancelled.
  // Discard the preview before the recognizer can commit it.
  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerCancelEvent) onCancel?.call();
    super.handleEvent(event);
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind kind,
    double? slop,
  ) => globalDistanceMoved >= (outline ? 4 : 6);
}

class _Handle extends StatefulWidget {
  final a.GalleryBoard board;
  final int index;
  final Widget child;
  const _Handle(this.board, this.index, this.child);

  @override
  State<_Handle> createState() => _HandleState();
}

class _HandleState extends State<_Handle> {
  final focus = FocusNode(skipTraversal: true);
  Offset start = Offset.zero;

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final board = widget.board;
    final index = widget.index;
    return Focus(
      focusNode: focus,
      onKeyEvent: (_, event) {
        if (event is KeyUpEvent) return KeyEventResult.ignored;
        final name = switch (event.logicalKey) {
          LogicalKeyboardKey.arrowLeft => 'ArrowLeft',
          LogicalKeyboardKey.arrowRight => 'ArrowRight',
          LogicalKeyboardKey.arrowUp => 'ArrowUp',
          LogicalKeyboardKey.arrowDown => 'ArrowDown',
          LogicalKeyboardKey.escape => 'Escape',
          _ => '',
        };
        return board.keyPress(
              index,
              name,
              shift: HardwareKeyboard.instance.isShiftPressed,
            )
            ? KeyEventResult.handled
            : KeyEventResult.ignored;
      },
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        gestures: {
          _HandlePan: GestureRecognizerFactoryWithHandlers<_HandlePan>(
            _HandlePan.new,
            (pan) {
              pan
                ..outline = board.outline
                ..dragStartBehavior = DragStartBehavior.down
                ..onDown = (event) {
                  start = event.globalPosition;
                  board.begin(index);
                }
                ..onStart = (_) {
                  if (!focus.hasFocus) focus.requestFocus();
                }
                ..onUpdate = (event) {
                  final delta = event.globalPosition - start;
                  board.drag(index, delta.dx, delta.dy);
                }
                ..onCancel = () {
                  board.end(index, cancel: true);
                }
                ..onEnd = (_) => board.end(index);
            },
          ),
        },
        child: widget.child,
      ),
    );
  }
}

// Natural child heights include the handle, wrapped captions and footer.
// Keep the element order stable while painting raised tiles last.
class _Tiles extends MultiChildRenderObjectWidget {
  final a.GalleryBoard board;
  final TextDirection direction;
  final Color ink;
  _Tiles(this.board, this.direction, this.ink, List<Widget> tiles)
    : super(children: tiles);
  @override
  _BoardBox createRenderObject(BuildContext context) =>
      _BoardBox(board, direction, ink);
  @override
  void updateRenderObject(BuildContext context, _BoardBox box) {
    box
      ..board = board
      ..direction = direction
      ..ink = ink
      ..markNeedsLayout();
  }
}

class _TileData extends ContainerBoxParentData<RenderBox> {}

class _BoardBox extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _TileData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _TileData> {
  a.GalleryBoard board;
  TextDirection direction;
  Color ink;
  _BoardBox(this.board, this.direction, this.ink);
  final layers = <RenderBox>[];
  Rect? outline;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _TileData) child.parentData = _TileData();
  }

  @override
  void performLayout() {
    final tiles = getChildrenAsList();
    final limits = BoxConstraints.tightFor(width: board.extent);
    for (final tile in tiles) {
      tile.layout(limits, parentUsesSize: true);
    }
    final geometry = board.arrange([
      for (final tile in tiles) tile.size.height,
    ], rtl: direction == TextDirection.rtl);
    board.interaction.geometry = geometry;
    size = constraints.constrain(Size(board.width, geometry.height));
    outline = null;
    final order = <int>[];
    for (final (index, tile) in tiles.indexed) {
      final point = board.painted(geometry, index);
      (tile.parentData! as _TileData).offset = Offset(point.x, point.y);
      order.add(index);
      if (board.outline &&
          board.interaction.preview != null &&
          board.interaction.active == board.keys[index]) {
        final preview = board.preview(geometry, index);
        outline = Offset(preview.x, preview.y) & tile.size;
      }
    }
    int layer(int i) =>
        board.interaction.active == board.keys[i] && !board.outline
        ? tiles.length + 1
        : board.layer(i);
    order.sort(
      (i, j) =>
          layer(i) == layer(j) ? i.compareTo(j) : layer(i).compareTo(layer(j)),
    );
    layers
      ..clear()
      ..addAll(order.map((i) => tiles[i]));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final tile in layers) {
      context.paintChild(tile, offset + (tile.parentData! as _TileData).offset);
    }
    if (outline case final rect?) {
      context.canvas.drawRect(
        rect.shift(offset).deflate(1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = ink,
      );
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final tile in layers.reversed) {
      if (result.addWithPaintOffset(
        offset: (tile.parentData! as _TileData).offset,
        position: position,
        hitTest: (result, local) => tile.hitTest(result, position: local),
      )) {
        return true;
      }
    }
    return false;
  }
}
