import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/card_image.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter_test/flutter_test.dart';

const small = 'https://example.org/compact.png';
const big = 'https://example.org/full.png';
const pixel =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';
const hash = 'X0gSOohoh4d/h5eHaH+Z93g=';
a.CardImage photo(String? set, {String url = small, String? preview = hash}) =>
    a.CardImage(
      imageUrl: url,
      alt: 'Lake',
      fit: a.BoxFit.cover,
      height: 90,
      srcset: set,
      thumbHash: preview,
    );

void main() {
  testWidgets(
    'changing the fit keeps the image and fits its preview identically',
    (tester) async {
      f.ImageProvider? original;
      for (final fit in a.BoxFit.values) {
        await tester.pumpWidget(
          f.MaterialApp(
            home: f.Center(
              child: f.SizedBox(
                width: 180,
                child: NativeCardImage(
                  a.CardImage(
                    imageUrl: pixel,
                    alt: 'Lake',
                    height: 90,
                    fit: fit,
                    thumbHash: hash,
                  ),
                ),
              ),
            ),
          ),
        );
        final finder = find.byType(f.Image).first;
        final photo = tester.widget<f.Image>(finder);
        original ??= photo.image;
        expect(photo.image, same(original));
        expect(photo.fit, f.BoxFit.values.byName(fit.name));
        expect(photo.semanticLabel, 'Lake');
        expect(tester.getSize(finder), const f.Size(180, 90));
        const ready = f.SizedBox();
        final context = tester.element(finder);
        final preview =
            photo.frameBuilder!(context, ready, null, false) as f.Image;
        expect(preview.fit, photo.fit);
        expect(photo.frameBuilder!(context, ready, 0, false), same(ready));
      }
    },
  );

  testWidgets('linked text in a card or item dispatches the local route', (
    tester,
  ) async {
    final routes = <Uri>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Screen(
          child: a.Collection(
            children: [
              a.Card.interactive(
                href: '/report',
                onNavigate: routes.add,
                child: const a.RichText(children: [a.TextSpan('Report')]),
              ),
              a.ArcaneItem(
                href: '/notes',
                onNavigate: routes.add,
                child: const a.Text('Notes'),
              ),
              const a.Text('Selectable'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(f.SelectionArea), findsOneWidget);
    await tester.tap(find.text('Report', findRichText: true));
    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();
    expect(routes.map((u) => u.path), ['/report', '/notes']);
  });

  testWidgets('network images retain a decoded source and handle replacement', (
    tester,
  ) async {
    Future<void> show(String url, {double? width}) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Center(
            child: a.Container(
              constraints: const a.BoxConstraints.tight(200, 80),
              child: a.Center(
                child: a.Image.network(
                  url,
                  alt: 'Lake',
                  width: width,
                  height: 60,
                  fillWidth: true,
                  cover: true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(pixel);
    final finder = find.byType(f.Image);
    final photo = tester.widget<f.Image>(finder);
    expect(photo.fit, f.BoxFit.cover);
    expect(photo.semanticLabel, 'Lake');
    expect(tester.getSize(finder), const f.Size(200, 60));
    await show(pixel, width: 130);
    expect(tester.widget<f.Image>(finder).image, same(photo.image));
    expect(tester.getSize(finder), const f.Size(130, 60));
    await show('/relative-only.png');
    expect(find.text('Cannot display Lake'), findsOneWidget);
    await show(pixel);
    expect(finder, findsOneWidget);
  });
  testWidgets(
    'interactive cards expand within bounded parents and dispatch once',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        ArcaneApp(
          services: a.PlatformServices(),
          child: a.Center(
            child: a.SizedBox(
              width: 280,
              height: 120,
              child: a.Container(
                constraints: const a.BoxConstraints.expand(),
                child: a.Card.interactive(
                  fillWidth: true,
                  backgroundColor: const a.Color(0xff123456),
                  onTap: () => taps++,
                  child: const a.Text('Review item'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final card = find.byWidgetPredicate(
        (w) => w is f.Material && w.color == const f.Color(0xff123456),
      );
      expect(tester.getSize(card), const f.Size(280, 120));
      await tester.tap(find.text('Review item'));
      expect(taps, 1);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('a gallery clips media and announces the visible caption once', (
    tester,
  ) async {
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: const a.Screen(
          child: a.ArcaneGallery(
            captionPlacement: a.ArcaneGalleryCaptionPlacement.belowMedia,
            ariaLabel: 'Artwork',
            tiles: [
              a.ArcaneGalleryTile(
                title: 'Mountain lake',
                meta: 'Cover photo',
                media: a.ArcaneGalleryMedia(
                  aspectRatio: 3,
                  src: pixel,
                  alt: 'Sunset over water',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final caption = find.text('Mountain lake');
    final material = tester.widget<f.Material>(
      find.ancestor(of: caption, matching: find.byType(f.Material)).first,
    );
    expect(material.clipBehavior, f.Clip.antiAlias);
    final label = tester.getSemantics(caption).label;
    expect('Mountain lake'.allMatches(label), hasLength(1));
    expect(find.bySemanticsLabel(RegExp('Cover photo')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Sunset over water')), findsOneWidget);
  });

  test(
    'image candidates use layout pixels times density, independent of order',
    () {
      final widths = photo('$big 1080w, $small 360w');
      expect(nativeImageSource(widths, 180, 2), small);
      expect(nativeImageSource(widths, 181, 2), big);
      expect(nativeImageSource(widths, 2000, 2), big);
      final density = photo('$big 2x');
      expect(nativeImageSource(density, 800, 1), small);
      expect(nativeImageSource(density, 100, 1.5), big);
      expect(nativeImageSource(photo('$big 1.5x, $pixel 2x'), 100, 2), pixel);
      expect(nativeImageSource(photo('$pixel, $big 2x'), 100, 1), pixel);
      expect(
        nativeImageSource(photo('$small 1x,\n  $big 2x', url: ''), 100, 2),
        big,
      );
    },
  );
  test(
    'invalid and site-relative candidates do not displace a usable fallback',
    () {
      for (final set in [
        null,
        '',
        '/site.jpg 2x',
        'file:///tmp/local 1x',
        '$big 0w',
        '$big 1.5w',
        '$big NaNx',
        '$big Infinityx',
        '$big 2x 3x',
        '$big 360w, $small 2x',
      ]) {
        expect(nativeImageSource(photo(set), 200, 3), small);
      }
      expect(nativeImageSource(photo('/site.jpg 2x', url: ''), 100, 2), isNull);
    },
  );
  testWidgets(
    'gallery preview gives way to an embedded image and reuses its provider on rebuild',
    (tester) async {
      final services = a.PlatformServices();
      Future<void> show(String src, String? thumb) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.Screen(
              child: a.ArcaneGallery(
                ariaLabel: 'Art',
                tiles: [
                  a.ArcaneGalleryTile(
                    media: a.ArcaneGalleryMedia(
                      aspectRatio: 3,
                      srcset: src,
                      thumbHash: thumb,
                      alt: 'Lake',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
      }

      await show('$pixel 1x', hash);
      final images = find.byType(f.Image);
      final image = tester.widget<f.Image>(images.first);
      expect(image.semanticLabel, 'Lake');
      final context = tester.element(images.first);
      const ready = f.SizedBox();
      final placeholder =
          image.frameBuilder!(context, ready, null, false) as f.Image;
      final preview = placeholder.image as f.MemoryImage;
      expect(preview.bytes.take(2), [66, 77]);
      expect(placeholder.height, image.height);
      expect(image.frameBuilder!(context, ready, 0, false), same(ready));
      final original = image.image as f.MemoryImage;
      expect(original.bytes.take(4), [137, 80, 78, 71]);
      await show('$pixel 1x', 'not-valid');
      final changed = tester.widget<f.Image>(images.first);
      expect(changed.image, same(original));
      expect(
        changed.frameBuilder!(tester.element(images.first), ready, null, false),
        same(ready),
      );
      await show('/relative.jpg 1x', hash);
      expect(find.text('Lake'), findsOneWidget);
      expect(images, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
