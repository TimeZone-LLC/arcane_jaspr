part of 'package:arcane_ui/src/gallery.dart';

// Scope named boards to their application. Disposing its service container
// releases the saved positions, even when multiple apps share a document.
final _savedPositions = Expando<Map<String, GalleryPositions>>();

typedef GalleryPoint = ({double x, double y});
const _zero = (x: 0.0, y: 0.0);

class GalleryPositions {
  final _offsets = <Object, GalleryPoint>{};
  final _order = <Object>[];
  void reset() {
    _offsets.clear();
    _order.clear();
  }
}

class GalleryInteraction {
  GalleryGeometry? geometry;
  Object? active;
  GalleryPoint origin = _zero;
  GalleryPoint? preview;
  String message = '';

  void clear() {
    active = null;
    preview = null;
    message = '';
  }
}

class GalleryGeometry {
  final double height;
  final List<GalleryPoint> origins;
  final List<double> heights;
  const GalleryGeometry(this.height, this.origins, this.heights);
}

/// The adapters measure each tile once, including its caption and controls.
/// These coordinates are physical logical pixels relative to the gallery.
class GalleryBoard extends Widget {
  final ArcaneGallery config;
  final GalleryPositions positions;
  final GalleryInteraction interaction;
  final double width;
  final bool outline;
  final VoidCallback changed;
  final ValueChanged<Object> select;
  final Object? selected;
  final Widget Function(int, double) tile;
  final List<Object> keys;
  static const gap = 12.0;

  GalleryBoard({
    required this.config,
    required this.positions,
    required this.interaction,
    required this.width,
    required this.outline,
    required this.changed,
    required this.select,
    required this.selected,
    required this.tile,
    super.key,
  }) : keys = [for (final (i, item) in config.tiles.indexed) item.dragId ?? i] {
    final ids = keys.toSet();
    if (ids.length != keys.length) {
      throw ArgumentError(
        'Draggable gallery tiles need distinct dragId values.',
      );
    }

    positions._offsets.removeWhere((key, _) => !ids.contains(key));
    positions._order.removeWhere((key) => !ids.contains(key));
  }

  double get inset => math.min(config.dragInset, width / 4);
  int get columns => ((width - 2 * inset + gap) / (config.columnWidth + gap))
      .floor()
      .clamp(1, keys.length);
  double get extent => (width - 2 * inset - gap * (columns - 1)) / columns;
  String label(int i) => config.tiles[i]._label(i);

  Widget handle(int i) => Button.ghost(
    label: label(i),
    fullWidth: true,
    icon: ArcaneIcon.grip(),
    semanticLabel: 'Move ${label(i)}',
    pressed: selected == keys[i],
    onPressed: () => select(keys[i]),
  );

  GalleryGeometry arrange(List<double> heights, {required bool rtl}) {
    final bottoms = List<double>.filled(columns, inset);
    final origins = <GalleryPoint>[];
    final grid = config.layout == ArcaneGalleryLayout.grid;
    for (final (i, height) in heights.indexed) {
      var column = i % columns;
      if (grid && i > 0 && column == 0) {
        bottoms.fillRange(0, columns, bottoms.reduce(math.max));
      } else if (!grid && config.packing) {
        column = bottoms.indexOf(bottoms.reduce(math.min));
      }
      final x = inset + (rtl ? columns - 1 - column : column) * (extent + gap);
      origins.add((x: x, y: bottoms[column]));
      bottoms[column] += height + gap;
    }
    return GalleryGeometry(
      bottoms.reduce(math.max) - gap + inset,
      origins,
      heights,
    );
  }

  GalleryPoint constrain(GalleryGeometry geometry, int i, GalleryPoint offset) {
    final base = geometry.origins[i];
    return (
      x: (base.x + offset.x).clamp(
        inset,
        math.max(inset, width - inset - extent),
      ),
      y: (base.y + offset.y).clamp(
        inset,
        math.max(inset, geometry.height - inset - geometry.heights[i]),
      ),
    );
  }

  GalleryPoint location(GalleryGeometry geometry, int i) =>
      constrain(geometry, i, positions._offsets[keys[i]] ?? _zero);

  int layer(int i) => positions._order.indexOf(keys[i]) + 1;
  void raise(int i) {
    positions._order
      ..remove(keys[i])
      ..add(keys[i]);
  }

  GalleryPoint preview(GalleryGeometry geometry, int i) {
    final base = geometry.origins[i], point = interaction.preview!;
    return constrain(geometry, i, (x: point.x - base.x, y: point.y - base.y));
  }

  GalleryPoint painted(GalleryGeometry geometry, int i) =>
      !outline && interaction.active == keys[i] && interaction.preview != null
      ? preview(geometry, i)
      : location(geometry, i);

  void begin(int i) {
    final geometry = interaction.geometry;
    if (geometry == null || geometry.origins.length != keys.length) return;
    interaction.active = keys[i];
    interaction.origin = location(geometry, i);
    interaction.preview = null;
  }

  bool drag(int i, double dx, double dy) {
    final g = interaction.geometry;
    if (g == null ||
        interaction.active != keys[i] ||
        !dx.isFinite ||
        !dy.isFinite) {
      return false;
    }
    if (interaction.preview == null &&
        (outline ? math.max(dx.abs(), dy.abs()) < 4 : dx * dx + dy * dy < 36)) {
      return false;
    }
    final start = interaction.origin, base = g.origins[i];
    interaction.preview = constrain(g, i, (
      x: start.x + dx - base.x,
      y: start.y + dy - base.y,
    ));
    changed();
    return true;
  }

  void end(int i, {bool cancel = false}) {
    if (interaction.active != keys[i]) return;
    final g = interaction.geometry;
    final next = g == null || interaction.preview == null
        ? null
        : preview(g, i);
    interaction.active = null;
    interaction.preview = null;
    if (next == null || g == null) return;
    if (cancel) {
      changed();
    } else {
      commit(g, i, next);
    }
  }

  bool keyPress(int i, String key, {required bool shift}) {
    if (key == 'Escape' && interaction.active == keys[i]) {
      end(i, cancel: true);
      return true;
    }
    final g = interaction.geometry;
    if (!shift || g == null || interaction.active != null) return false;
    final step = config.dragKeyboardStep;
    final delta = switch (key) {
      'ArrowLeft' => (x: -step, y: 0.0),
      'ArrowRight' => (x: step, y: 0.0),
      'ArrowUp' => (x: 0.0, y: -step),
      'ArrowDown' => (x: 0.0, y: step),
      _ => null,
    };
    if (delta == null) return false;
    final start = location(g, i), base = g.origins[i];
    final next = constrain(g, i, (
      x: start.x + delta.x - base.x,
      y: start.y + delta.y - base.y,
    ));
    commit(g, i, next);
    return true;
  }

  void commit(GalleryGeometry geometry, int i, GalleryPoint location) {
    interaction.message = painted(geometry, i) == location
        ? '${label(i)} is at the edge.'
        : '${label(i)} moved to ${location.x.round()}, ${location.y.round()}.';
    final base = geometry.origins[i];
    positions._offsets[keys[i]] = (
      x: location.x - base.x,
      y: location.y - base.y,
    );
    raise(i);
    changed();
  }
}
