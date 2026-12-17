import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';

/// Flutter cannot resolve a site-relative path. Skip such candidates when
/// the same set also contains a native URL or an embedded image.
bool _supported(String source) {
  final uri = Uri.tryParse(source);
  if (uri == null) return false;
  if (uri.isScheme('data')) {
    return uri.data?.mimeType.startsWith('image/') ?? false;
  }
  return (uri.isScheme('https') || uri.isScheme('http')) && uri.host.isNotEmpty;
}

// A URL token may contain commas, including the comma in a data URI.
// Only a trailing comma or the end of a descriptor separates candidates.
Iterable<(String, String)> _candidates(String text) sync* {
  final whitespace = RegExp(r'[\t\n\f\r ]');
  var index = 0;
  while (index < text.length) {
    if (whitespace.hasMatch(text[index]) || text[index] == ',') {
      index++;
      continue;
    }
    final start = index;
    while (index < text.length && !whitespace.hasMatch(text[index])) {
      index++;
    }
    final source = text.substring(start, index);
    if (source.endsWith(',')) {
      yield (source.replaceFirst(RegExp(r',+$'), ''), '1x');
      continue;
    }
    final comma = text.indexOf(',', index);
    final descriptor = text
        .substring(index, comma < 0 ? text.length : comma)
        .trim();
    yield (source, descriptor.isEmpty ? '1x' : descriptor);
    index = comma < 0 ? text.length : comma + 1;
  }
}

/// Pick the smallest adequate candidate, or the sharpest available one.
String? nativeImageSource(a.CardImage image, double width, double pixelRatio) {
  final fallback = image.imageUrl.trim();
  final base = _supported(fallback) ? fallback : null;
  final choices = <double, String>{};
  bool? widths;
  for (final (source, descriptor) in _candidates(image.srcset ?? '')) {
    if (!_supported(source)) continue;
    final byWidth = descriptor.endsWith('w');
    final number = descriptor.substring(0, descriptor.length - 1);
    final value = byWidth && RegExp(r'^[0-9]+$').hasMatch(number)
        ? int.tryParse(number)?.toDouble()
        : descriptor.endsWith('x')
        ? double.tryParse(number)
        : null;
    if (value == null || !value.isFinite || value <= 0) continue;
    if (widths != null && widths != byWidth) return base;
    widths = byWidth;
    choices.putIfAbsent(value, () => source);
  }
  if (choices.isEmpty) return base;
  if (widths == false && base != null) choices.putIfAbsent(1, () => base);
  final target = widths == true ? width * pixelRatio : pixelRatio;
  final sizes = choices.keys.toList()..sort();
  return choices[sizes.firstWhere(
    (size) => size >= target,
    orElse: () => sizes.last,
  )];
}

ImageProvider? _providerFor(String? source) {
  if (source == null || !_supported(source)) return null;
  if (!source.toLowerCase().startsWith('data:')) return NetworkImage(source);
  try {
    return MemoryImage(Uri.parse(source).data!.contentAsBytes());
  } on FormatException {
    return null;
  }
}

class NativeImage extends StatefulWidget {
  final a.Image image;
  const NativeImage(this.image, {super.key});
  @override
  State<NativeImage> createState() => _NativeImageState();
}

class _NativeImageState extends State<NativeImage> {
  ImageProvider? resolve() {
    final image = widget.image;
    return image.bytes == null
        ? _providerFor(image.src?.trim())
        : MemoryImage(image.bytes!);
  }

  late ImageProvider? provider = resolve();

  @override
  void didUpdateWidget(NativeImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.image.src != oldWidget.image.src ||
        widget.image.bytes != oldWidget.image.bytes) {
      provider = resolve();
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = widget.image;
    Widget fallback() => image.alt.isEmpty
        ? const SizedBox.shrink()
        : Text('Cannot display ${image.alt}');
    Widget content(double? width) {
      if (provider == null) {
        return SizedBox(width: width, height: image.height, child: fallback());
      }
      return Image(
        image: provider!,
        width: width,
        height: image.height,
        semanticLabel: image.alt,
        excludeFromSemantics: image.alt.isEmpty,
        fit: image.cover
            ? BoxFit.cover
            : image.bytes == null && width != null && image.height != null
            ? BoxFit.fill
            : BoxFit.contain,
        errorBuilder: (_, error, stack) => fallback(),
      );
    }

    final width = image.effectiveWidth;
    if (width != double.infinity) return content(width);
    return LayoutBuilder(
      builder: (_, bounds) =>
          content(bounds.hasBoundedWidth ? bounds.maxWidth : null),
    );
  }
}

class NativeCardImage extends StatefulWidget {
  final a.CardImage image;
  const NativeCardImage(this.image, {super.key});
  @override
  State<NativeCardImage> createState() => _ImageState();
}

class _ImageState extends State<NativeCardImage> {
  late var preview = widget.image.decodePreview();
  (String, String?, double, double)? _request;
  ImageProvider? _provider;
  String? _source;

  // MemoryImage keys its cache by byte identity. Keep the decoded data URI
  // when the gallery moves a tile or rebuilds with the same candidate.
  ImageProvider? resolve(double width, double ratio) {
    final image = widget.image;
    final request = (image.imageUrl, image.srcset, width, ratio);
    if (request == _request) return _provider;
    _request = request;
    final source = nativeImageSource(image, width, ratio);
    if (source == _source) return _provider;
    _source = source;
    return _provider = _providerFor(source);
  }

  @override
  void didUpdateWidget(NativeCardImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.image.thumbHash != oldWidget.image.thumbHash) {
      preview = widget.image.decodePreview();
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = widget.image;
    final fit = switch (image.fit) {
      a.BoxFit.contain => BoxFit.contain,
      a.BoxFit.cover => BoxFit.cover,
      a.BoxFit.fill => BoxFit.fill,
      a.BoxFit.fitHeight => BoxFit.fitHeight,
      a.BoxFit.fitWidth => BoxFit.fitWidth,
      a.BoxFit.none => BoxFit.none,
      a.BoxFit.scaleDown => BoxFit.scaleDown,
    };
    final ratio = MediaQuery.devicePixelRatioOf(context);
    Widget fallback() => Center(
      child: Text(image.alt.isEmpty ? 'Image unavailable' : image.alt),
    );
    return SizedBox(
      height: image.height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, bounds) {
          final provider = resolve(bounds.maxWidth, ratio);
          if (provider == null) return fallback();
          return Image(
            image: provider,
            fit: fit,
            width: double.infinity,
            height: image.height,
            semanticLabel: image.alt,
            excludeFromSemantics: image.alt.isEmpty,
            frameBuilder: (_, child, frame, _) {
              if (frame != null || preview == null) return child;
              return Image.memory(
                preview!,
                fit: fit,
                width: double.infinity,
                height: image.height,
                semanticLabel: image.alt,
                excludeFromSemantics: image.alt.isEmpty,
                errorBuilder: (_, _, _) => child,
              );
            },
            errorBuilder: (_, _, _) => fallback(),
          );
        },
      ),
    );
  }
}
