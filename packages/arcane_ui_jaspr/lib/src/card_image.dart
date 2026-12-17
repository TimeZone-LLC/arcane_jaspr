part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

class _CardImage extends h.StatefulComponent {
  final a.CardImage image;
  // A late event from a replaced source must not clear its successor's preview.
  _CardImage(this.image)
    : super(key: h.ValueKey((image.imageUrl, image.srcset, image.thumbHash)));

  @override
  h.State<_CardImage> createState() => _CardImageState();
}

class _CardImageState extends h.State<_CardImage> {
  String? background;
  late final int previewWidth, previewHeight;

  void finish() {
    if (mounted && background != null) setState(() => background = null);
  }

  @override
  void initState() {
    super.initState();
    final bytes = component.image.decodePreview();
    if (bytes == null) return;
    // Top-down BMPs store a negative height.
    final header = ByteData.sublistView(bytes);
    previewWidth = header.getInt32(18, Endian.little);
    previewHeight = header.getInt32(22, Endian.little).abs();
    background = 'url("data:image/bmp;base64,${base64Encode(bytes)}")';
    // Hydration can attach listeners after the image has already settled.
    context.binding.addPostFrameCallback(() {
      if (mounted && browser.imageComplete(context)) finish();
    });
  }

  @override
  h.Component build(h.BuildContext context) {
    final image = component.image;
    final candidates = image.srcset;
    final fitWidth = image.fit == a.BoxFit.fitWidth;
    final fitHeight = image.fit == a.BoxFit.fitHeight;
    final byAxis = fitWidth || fitHeight;
    final preview = <String, String>{
      if (background != null) ...{
        'background-image': background!,
        'background-size': switch (image.fit) {
          a.BoxFit.fill => '100% 100%',
          a.BoxFit.fitWidth => '100% auto',
          a.BoxFit.fitHeight => 'auto 100%',
          a.BoxFit.none => 'auto',
          a.BoxFit.scaleDown =>
            'min(100%, ${previewWidth}px, ${_px(image.height * previewWidth / previewHeight)}) auto',
          a.BoxFit.contain || a.BoxFit.cover => image.fit.css,
        },
        'background-position': 'center',
        'background-repeat': 'no-repeat',
      },
    };
    final photo = _el(
      'img',
      attrs: {
        'alt': image.alt,
        if (image.lazy) 'loading': 'lazy',
        if (candidates != null &&
            image.lazy &&
            RegExp(r'\d+w(?:\s*,|\s*$)').hasMatch(candidates))
          'sizes': 'auto',
        'srcset': ?candidates,
        if (image.imageUrl.isNotEmpty) 'src': image.imageUrl,
        'data-thumbhash': ?image.thumbHash,
      },
      css: {
        'display': 'block',
        if (byAxis) ...{
          'position': 'absolute',
          'top': '50%',
          'left': '50%',
          'transform': 'translate(-50%, -50%)',
          'width': fitWidth ? '100%' : 'auto',
          'height': fitHeight ? '100%' : 'auto',
          'max-width': 'none',
          'max-height': 'none',
        } else ...{
          'width': '100%',
          'height': _px(image.height),
          'object-fit': image.fit.css,
          ...preview,
        },
      },
      events: {
        if (background != null) ...{
          'load': (_) => finish(),
          'error': (_) => finish(),
        },
      },
    );
    if (!byAxis) return photo;
    // object-fit has no single-axis mode. Reserve the slot before loading
    // and let the intrinsic aspect ratio determine the unconstrained side.
    return _el(
      'div',
      css: {
        'position': 'relative',
        'overflow': 'hidden',
        'width': '100%',
        'height': _px(image.height),
        ...preview,
      },
      children: [photo],
    );
  }
}
