import 'dart:js_interop';
import 'dart:math' as math;
import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart';
import 'package:web/web.dart' as web;

/// Read a local image. The detached canvas only samples pixels, never renders UI.
Future<AsciiRaster?> readLocalImage(Object event) async {
  final input = (event as web.Event).target as web.HTMLInputElement;
  final file = input.files?.item(0);
  if (file == null) return null;
  input.value = '';
  final url = web.URL.createObjectURL(file);
  try {
    final image = web.HTMLImageElement()..src = url;
    await image.decode().toDart;
    final scale = math.min(
      1.0,
      640 / math.max(image.naturalWidth, image.naturalHeight),
    );
    final w = math.max(1, (image.naturalWidth * scale).round());
    final h = math.max(1, (image.naturalHeight * scale).round());
    final canvas = web.HTMLCanvasElement()
      ..width = w
      ..height = h;
    final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
    ctx.drawImage(image, 0, 0, w, h);
    return AsciiRaster(
      w,
      h,
      ctx.getImageData(0, 0, w, h).data.toDart.buffer.asUint8List(),
    );
  } finally {
    web.URL.revokeObjectURL(url);
  }
}
