import 'package:arcane_jaspr/core/props/gallery_props.dart';
import 'package:arcane_jaspr/core/rendering/base/gallery_render_base.dart';
import 'package:arcane_jaspr_neubrutalism/src/neubrutalism_variant.dart';

/// Classic framed tiles or individually mounted NeuComic prints.
class NeubrutalismGallery extends GalleryRenderBase {
  final NeubrutalismVariant variant;

  const NeubrutalismGallery(
    super.props, {
    this.variant = NeubrutalismVariant.classic,
    super.key,
  });

  @override
  String get surfaceClass => 'neubrutalism-gallery';

  @override
  String get tileClass => 'neubrutalism-gallery-tile';

  @override
  ArcaneGalleryCaptionPlacement get captionPlacement =>
      variant == NeubrutalismVariant.neuComic
      ? ArcaneGalleryCaptionPlacement.belowMedia
      : ArcaneGalleryCaptionPlacement.hidden;

  @override
  bool get preservesMediaAspectRatio => variant == NeubrutalismVariant.neuComic;

  @override
  bool get usesJustifiedRows => variant == NeubrutalismVariant.neuComic;

  @override
  Map<String, String> surfaceStyles(GalleryProps props) =>
      variant == NeubrutalismVariant.neuComic
      ? const <String, String>{
          'column-gap': '42px',
          'row-gap': '68px',
          'padding': '52px 22px 34px',
          'box-sizing': 'border-box',
        }
      : const <String, String>{};

  @override
  Map<String, String> tileStyles(ArcaneGalleryTile tile) =>
      variant == NeubrutalismVariant.neuComic
      ? _mountStyles(tile)
      : const <String, String>{
          'background': 'var(--nb-paper, var(--card))',
          'color': 'var(--card-foreground)',
          'border': 'var(--nb-border-base, 3px) solid var(--nb-line, #000)',
          'border-radius': 'var(--nb-radius-soft, 0)',
          'box-shadow':
              'var(--nb-shadow-md, 5px 5px 0 0 var(--nb-shadow-color, #000))',
        };

  // Keep multiplication exact on both the VM and JavaScript. Only the low
  // 32 bits of the hash are used to select the fastener and paper angles.
  static int _multiply(int a, int b) =>
      ((a & 0xffff) * b + ((a >>> 16) * (b & 0xffff) << 16)).toUnsigned(32);

  static int _printHash(String id) {
    int hash = 0x811c9dc5;
    for (final int unit in id.codeUnits) {
      hash = _multiply(hash ^ unit, 0x01000193);
    }
    hash = _multiply(hash ^ (hash >>> 16), 0x7feb352d);
    hash = _multiply(hash ^ (hash >>> 15), 0x846ca68b);
    return (hash ^ (hash >>> 16)).toUnsigned(32);
  }

  static Map<String, String> _mountStyles(ArcaneGalleryTile tile) {
    final int hash = _printHash(
      tile.decorationId ??
          tile.dragId ??
          tile.href ??
          tile.title ??
          tile.media.src ??
          tile.media.alt,
    );
    final int tilt = (hash >>> 8) % 381 - 190;
    final double angle = (tilt < 0 ? -1 : 1) * (.65 + tilt.abs() * .0073);
    final int kind = hash % 8;
    final (String asset, int position, int rotation) = switch (kind) {
      0 => tilt > 0 ? ('clip', 69, 16) : ('gum', 21, -8),
      1 => ('tape', 55, -7),
      2 => ('clip', 42, 0),
      3 => ('gum', 79, 8),
      4 || 5 => ('corners', 10, -26),
      6 => ('pin', 55, 39),
      _ => ('pin', 49, 0),
    };
    return <String, String>{
      'overflow': 'visible',
      '--neucomic-mount': 'var(--neucomic-$asset)',
      '--neucomic-position': '$position%',
      '--neucomic-twist': '${rotation + (hash >>> 20) % 19 - 9}deg',
      if (asset == 'corners') '--neucomic-pair': 'block',
      if (asset == 'corners') '--neucomic-mount-width': 'min(24%, 76px)',
      if (kind == 5) '--neucomic-hue': '133deg',
      '--neucomic-tilt': '${angle.toStringAsFixed(3)}deg',
      '--neucomic-phone-tilt':
          '${angle.clamp(-1.24, 1.24).toStringAsFixed(3)}deg',
    };
  }
}
