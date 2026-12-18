import 'dart:typed_data';

import 'package:arcane_docs/theme_demos.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:image/image.dart' as image;
import 'package:test/test.dart';

void main() {
  test(
    'PNG transparency and source colors survive the text conversion',
    () async {
      final pixels = image.Image(width: 2, height: 1, numChannels: 4)
        ..setPixelRgba(0, 0, 255, 255, 255, 0)
        ..setPixelRgba(1, 0, 55, 200, 180, 255);
      final file = SharedFile.memory('sample', image.encodePng(pixels));
      final raster = await readStudyImage(file);
      final picture = raster.convert(
        columns: 2,
        color: AsciiImageColor.original,
      );
      expect(picture.text[0], ' ');
      expect(picture.text[1], isNot(' '));
      expect(picture.runs.last.$1, 'rgb(55 200 180)');
    },
  );

  test('JPEG and WebP are reduced to the same bounded RGBA preview', () async {
    final pixels = image.Image(width: 800, height: 200);
    for (final data in [image.encodeJpg(pixels), image.encodeWebP(pixels)]) {
      final raster = await readStudyImage(SharedFile.memory('sample', data));
      expect((raster.width, raster.height), (640, 160));
      expect(raster.pixels.length, 640 * 160 * 4);
      expect(raster.pixels[3], 255);
    }
  });

  test(
    'a misleading filename or oversized stream cannot replace the picture',
    () async {
      final wrong = SharedFile.memory(
        'photo.png',
        Uint8List.fromList([1, 2, 3]),
      );
      await expectLater(readStudyImage(wrong), throwsFormatException);
      final large = SharedFile('huge.png', 17 * 1024 * 1024, () {
        fail('The stream should not be opened past the limit');
      });
      await expectLater(readStudyImage(large), throwsStateError);
    },
  );
}
