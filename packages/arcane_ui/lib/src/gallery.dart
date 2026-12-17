import 'dart:math' as math;

import 'package:arcane_ui/src/cards.dart';
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/layout.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

part 'gallery_board.dart';

enum ArcaneGalleryLayout { masonry, grid }

enum GalleryDragMode { free, reorder }

class ArcaneGalleryMedia {
  final double aspectRatio;
  final String? src;

  /// HTML image candidates with width (320w) or density (2x) descriptors.
  final String? srcset;

  /// Base64-encoded ThumbHash, used only until the image finishes loading.
  final String? thumbHash;
  final String alt;
  const ArcaneGalleryMedia({
    required this.aspectRatio,
    this.src,
    this.srcset,
    this.thumbHash,
    this.alt = '',
  }) : assert(aspectRatio > 0 && aspectRatio < double.infinity);
}

class ArcaneGalleryTile {
  final ArcaneGalleryMedia media;
  final Widget? mediaChild, footer;
  final String? title, meta, href, dragId;
  final VoidCallback? onTap;
  final List<Widget> overlay;
  String _label(int index) {
    if (title?.trim().isNotEmpty == true) return title!;
    return media.alt.trim().isEmpty ? 'Item ${index + 1}' : media.alt;
  }

  const ArcaneGalleryTile({
    required this.media,
    this.mediaChild,
    this.title,
    this.meta,
    this.href,
    this.onTap,
    this.dragId,
    this.overlay = const [],
    this.footer,
  });
}

class ArcaneGallery extends StatefulWidget {
  final String? id;
  final List<ArcaneGalleryTile> tiles;
  final String ariaLabel;
  final ArcaneGalleryLayout layout;

  /// Defaults to the current theme. Hidden titles still name the tile.
  final ArcaneGalleryCaptionPlacement? captionPlacement;
  final bool packing, draggableTiles;
  final double minColumnWidth, dragKeyboardStep, dragInset;
  final GalleryDragMode dragMode;
  bool get freePlacement => draggableTiles && dragMode == GalleryDragMode.free;
  final int? minimumTileArea, targetTileArea;
  final ValueChanged<List<ArcaneGalleryTile>>? onReorder;
  final ValueChanged<Uri>? onNavigate;
  const ArcaneGallery({
    this.id,
    required this.tiles,
    required this.ariaLabel,
    this.layout = ArcaneGalleryLayout.masonry,
    this.captionPlacement,
    this.packing = false,
    this.draggableTiles = false,
    GalleryDragMode? dragMode,
    this.dragKeyboardStep = 16,
    this.dragInset = 4,
    this.minColumnWidth = 220,
    this.minimumTileArea,
    this.targetTileArea,
    this.onReorder,
    this.onNavigate,
    super.key,
  }) : dragMode =
           dragMode ??
           (onReorder == null ? GalleryDragMode.free : GalleryDragMode.reorder),
       assert(dragKeyboardStep > 0 && dragKeyboardStep < double.infinity),
       assert(dragInset >= 0 && dragInset < double.infinity),
       assert(minColumnWidth > 0 && minColumnWidth < double.infinity),
       assert(minimumTileArea == null || minimumTileArea > 0),
       assert(targetTileArea == null || targetTileArea > 0),
       assert(
         minimumTileArea == null ||
             targetTileArea == null ||
             minimumTileArea <= targetTileArea,
       );

  double get columnWidth {
    final area = targetTileArea ?? minimumTileArea;
    return area == null
        ? minColumnWidth
        : math.max(minColumnWidth, math.sqrt(area));
  }

  @override
  State<ArcaneGallery> createState() => _GalleryState();
}

class _GalleryState extends State<ArcaneGallery> {
  late List<ArcaneGalleryTile> tiles;
  late GalleryPositions positions;
  Object? selected;
  final interaction = GalleryInteraction();

  GalleryPositions _positions() {
    final id = widget.id;
    if (!widget.freePlacement || id == null || context.isServer) {
      return GalleryPositions();
    }
    final store = _savedPositions[context.services] ??= {};
    return store.putIfAbsent(id, GalleryPositions.new);
  }

  @override
  void initState() {
    super.initState();
    positions = _positions();
    tiles = List.of(widget.tiles);
  }

  @override
  void didUpdateWidget(ArcaneGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.id != oldWidget.id ||
        widget.freePlacement != oldWidget.freePlacement) {
      positions = _positions();
      interaction.clear();
      selected = null;
    }
    if (widget.freePlacement) {
      if (tiles.length != widget.tiles.length ||
          tiles.indexed.any((e) => e.$2.dragId != widget.tiles[e.$1].dragId)) {
        interaction.clear();
        interaction.geometry = null;
        if (!widget.tiles.indexed.any(
          (e) => (e.$2.dragId ?? e.$1) == selected,
        )) {
          selected = null;
        }
      }
      tiles = List.of(widget.tiles);
      return;
    }
    if (oldWidget.id == widget.id &&
        identical(oldWidget.tiles, widget.tiles) &&
        oldWidget.draggableTiles == widget.draggableTiles) {
      return;
    }
    final ids = widget.tiles.map((tile) => tile.dragId).toSet();
    if (!widget.draggableTiles ||
        ids.contains(null) ||
        ids.length != widget.tiles.length ||
        widget.id != oldWidget.id) {
      tiles = List.of(widget.tiles);
      return;
    }
    final fresh = {for (final tile in widget.tiles) tile.dragId: tile};
    tiles = [
      for (final tile in tiles) ?fresh.remove(tile.dragId),
      ...fresh.values,
    ];
  }

  void move(int index, int delta) {
    if (!mounted || !widget.draggableTiles || index >= tiles.length) return;
    final target = (index + delta).clamp(0, tiles.length - 1);
    if (target == index) return;
    setState(() => tiles.insert(target, tiles.removeAt(index)));
    widget.onReorder?.call(List.unmodifiable(tiles));
  }

  Widget tile(BuildContext context, int index, double width) {
    final item = tiles[index];
    final media = item.media;
    final label = item._label(index);
    final placement =
        widget.captionPlacement ?? context.theme.galleryCaptionPlacement;
    final visible = placement != ArcaneGalleryCaptionPlacement.hidden;
    final showTitle = visible && item.title?.trim().isNotEmpty == true;
    final showMeta = visible && item.meta?.trim().isNotEmpty == true;
    final caption = showTitle || showMeta
        ? Padding(
            padding: const EdgeInsets.all(8),
            child: Collection(
              gap: 4,
              children: [
                if (showTitle) Text(item.title!, weight: FontWeight.bold),
                if (showMeta) Text.bodySmall(item.meta!),
              ],
            ),
          )
        : null;
    final height =
        width /
        (widget.layout == ArcaneGalleryLayout.grid ? 1 : media.aspectRatio);
    final image =
        item.mediaChild ??
        (media.src == null && media.srcset == null
            ? Center(child: Text(media.alt))
            : CardImage(
                imageUrl: media.src ?? '',
                srcset: media.srcset,
                thumbHash: media.thumbHash,
                lazy: true,
                alt: showTitle && media.alt == label ? '' : media.alt,
                height: height,
                fit: BoxFit.cover,
              ));
    return Collection(
      key: ValueKey<Object>(item.dragId ?? index),
      gap: 8,
      children: [
        Card(
          padding: const EdgeInsets.all(0),
          ariaLabel: label,
          clipContent: true,
          labelInContent:
              showTitle || (item.mediaChild == null && media.alt == label),
          href: item.onTap == null ? item.href : null,
          onTap: item.onTap,
          onNavigate: widget.onNavigate,
          child: Collection(
            gap: 8,
            children: [
              if (placement == ArcaneGalleryCaptionPlacement.aboveMedia)
                ?caption,
              SizedBox(height: height, child: image),
              if (placement == ArcaneGalleryCaptionPlacement.belowMedia)
                ?caption,
            ],
          ),
        ),
        if (item.overlay.isNotEmpty)
          Wrap(spacing: 4, runSpacing: 4, children: item.overlay),
        ?item.footer,
        if (widget.draggableTiles && !widget.freePlacement && tiles.length > 1)
          Wrap(
            spacing: 4,
            children: [
              IconButton(
                icon: ArcaneIcon.arrowLeft(),
                tooltip: 'Move $label earlier',
                onPressed: index == 0 ? null : () => move(index, -1),
              ),
              GalleryGrip(onMove: (delta) => move(index, delta)),
              IconButton(
                icon: ArcaneIcon.arrowRight(),
                tooltip: 'Move $label later',
                onPressed: index == tiles.length - 1
                    ? null
                    : () => move(index, 1),
              ),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      const gap = 12.0;
      final width = bounds.maxWidth.isFinite
          ? bounds.maxWidth
          : widget.columnWidth;
      if (widget.freePlacement && tiles.isNotEmpty) {
        final board = GalleryBoard(
          config: widget,
          positions: positions,
          interaction: interaction,
          width: width,
          outline: context.theme.surfaceStyle == SurfaceStyle.classic,
          changed: () {
            if (mounted) setState(() {});
          },
          select: (key) =>
              setState(() => selected = selected == key ? null : key),
          selected: selected,
          tile: (index, extent) => tile(context, index, extent),
        );
        final active = selected == null ? -1 : board.keys.indexOf(selected!);
        return GalleryRegion(
          id: widget.id,
          label: widget.ariaLabel,
          child: Collection(
            gap: 8,
            children: [
              board,
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  if (active >= 0)
                    for (final (direction, icon) in [
                      ('Left', ArcaneIcon.arrowLeft()),
                      ('Right', ArcaneIcon.arrowRight()),
                      ('Up', ArcaneIcon.arrowUp()),
                      ('Down', ArcaneIcon.arrowDown()),
                    ])
                      IconButton(
                        tooltip:
                            'Move ${board.label(active)} ${direction.toLowerCase()}',
                        icon: icon,
                        onPressed: () => board.keyPress(
                          active,
                          'Arrow$direction',
                          shift: true,
                        ),
                      ),
                  Button.outline(
                    label: 'Reset positions',
                    onPressed: () => setState(() {
                      positions.reset();
                      interaction.clear();
                      selected = null;
                    }),
                  ),
                ],
              ),
            ],
          ),
        );
      }
      final count = ((width + gap) / (widget.columnWidth + gap))
          .floor()
          .clamp(1, math.max(1, tiles.length))
          .toInt();
      final extent = math.max(0.0, (width - (count - 1) * gap) / count);
      final columns = List.generate(count, (_) => <Widget>[]);
      final heights = List<double>.filled(count, 0);
      final grid = widget.layout == ArcaneGalleryLayout.grid;
      for (var i = 0; i < tiles.length; i++) {
        var column = i % count;
        if (!grid && widget.packing) {
          column = heights.indexOf(heights.reduce(math.min));
          heights[column] += extent / tiles[i].media.aspectRatio + gap;
        }
        columns[column].add(tile(context, i, extent));
      }
      return GalleryRegion(
        id: widget.id,
        label: widget.ariaLabel,
        child: grid
            ? Carpet(
                gap: gap,
                minItemWidth: widget.columnWidth,
                children: [
                  for (var i = 0; i < tiles.length; i++)
                    columns[i % count][i ~/ count],
                ],
              )
            : Row(
                spacing: gap,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final column in columns)
                    Expanded(
                      child: Collection(gap: gap, children: column),
                    ),
                ],
              ),
      );
    },
  );
}

class GalleryRegion extends Widget {
  final String? id;
  final String label;
  final Widget child;
  const GalleryRegion({
    this.id,
    required this.label,
    required this.child,
    super.key,
  });
}

/// A discrete drag handle. The adjacent move buttons offer the same action
/// for keyboard users and people who cannot perform a dragging gesture.
class GalleryGrip extends Widget {
  final ValueChanged<int> onMove;
  const GalleryGrip({required this.onMove, super.key});
  void release(double x, double y, {required bool rtl}) {
    final distance = x.abs() > y.abs() ? (rtl ? -x : x) : y;
    if (distance.abs() >= 16) onMove(distance.sign.toInt());
  }
}
