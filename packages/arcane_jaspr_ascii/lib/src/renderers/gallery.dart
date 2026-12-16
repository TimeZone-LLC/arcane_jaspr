import 'package:arcane_jaspr/core/rendering/base/gallery_render_base.dart';
import 'package:arcane_jaspr/core/props/gallery_props.dart';

class AsciiGallery extends GalleryRenderBase {
  const AsciiGallery(super.props, {super.key});

  @override
  String get surfaceClass => 'ascii-gallery';

  @override
  String get tileClass => 'ascii-gallery-tile';

  @override
  ArcaneGalleryCaptionPlacement get captionPlacement =>
      ArcaneGalleryCaptionPlacement.aboveMedia;
}
