import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

GalleryBoard board({
  bool outline = false,
  bool grid = false,
  bool packed = false,
  List<String> ids = const ['a', 'b', 'c', 'd'],
  GalleryPositions? positions,
  double width = 420,
}) => GalleryBoard(
  config: ArcaneGallery(
    ariaLabel: 'Desk',
    draggableTiles: true,
    dragKeyboardStep: 12,
    minColumnWidth: 180,
    packing: packed,
    layout: grid ? ArcaneGalleryLayout.grid : ArcaneGalleryLayout.masonry,
    tiles: [
      for (final id in ids)
        ArcaneGalleryTile(
          dragId: id,
          title: id,
          media: const ArcaneGalleryMedia(aspectRatio: 2),
        ),
    ],
  ),
  positions: positions ?? GalleryPositions(),
  interaction: GalleryInteraction(),
  width: width,
  outline: outline,
  changed: () {},
  select: (_) {},
  selected: null,
  tile: (_, _) => const Text(''),
);

void main() {
  test(
    'gallery captions follow renderer presets and appearance preferences',
    () {
      expect(ArcaneGalleryCaptionPlacement.values.map((e) => e.name), [
        'hidden',
        'aboveMedia',
        'belowMedia',
      ]);
      for (final theme in [
        ...ArcaneTheme.presets,
        for (final scheme in AsciiScheme.values) scheme.theme,
      ]) {
        final expected = switch (theme.name) {
          'Win95' || 'Ascii' => ArcaneGalleryCaptionPlacement.aboveMedia,
          'NeuComic' => ArcaneGalleryCaptionPlacement.belowMedia,
          _ when theme.name.startsWith('Ascii /') =>
            ArcaneGalleryCaptionPlacement.aboveMedia,
          _ => ArcaneGalleryCaptionPlacement.hidden,
        };
        expect(theme.galleryCaptionPlacement, expected, reason: theme.name);
        expect(
          theme
              .preferences(dark: true, highContrast: true, reduceMotion: true)
              .galleryCaptionPlacement,
          expected,
        );
      }
    },
  );

  test('card fits retain Jaspr names, CSS fallbacks and default crop', () {
    expect(BoxFit.values.map((fit) => fit.name), [
      'contain',
      'cover',
      'fill',
      'fitHeight',
      'fitWidth',
      'none',
      'scaleDown',
    ]);
    expect(BoxFit.values.map((fit) => fit.css), [
      'contain',
      'cover',
      'fill',
      'contain',
      'contain',
      'none',
      'scale-down',
    ]);
    expect(const ArcaneImageCard(imageUrl: 'lake.png').fit, BoxFit.cover);
  });

  test('valid previews decode as compact bitmaps and malformed hashes are optional', () {
    CardImage image(String? value) => CardImage(
      imageUrl: 'lake.png',
      alt: 'Lake',
      fit: BoxFit.cover,
      height: 100,
      thumbHash: value,
    );
    final bytes = image('X0gSOohoh4d/h5eHaH+Z93g=').decodePreview()!;
    expect(bytes.take(2), [66, 77]);
    expect(bytes[18], 32);
    expect(bytes.length, lessThanOrEqualTo(54 + 32 * 32 * 4));
    expect(
      image('X0gSOohoh4d_h5eHaH-Z93g').decodePreview(),
      orderedEquals(bytes),
    );
    for (final invalid in [
      null,
      '',
      '***',
      'X0gSOoho',
      'AAAAAAAA',
      'a' * 2000,
    ]) {
      expect(image(invalid).decodePreview(), isNull);
    }
  });

  test('grid, masonry and packing use measured heights in both directions', () {
    const sizes = [120.0, 60.0, 20.0, 30.0];
    final regular = board();
    expect(regular.columns, 2);
    expect(regular.extent, 200);
    final layout = regular.arrange(sizes, rtl: false);
    expect(layout.origins, [
      (x: 4.0, y: 4.0),
      (x: 216.0, y: 4.0),
      (x: 4.0, y: 136.0),
      (x: 216.0, y: 76.0),
    ]);
    expect(layout.height, 160);
    expect(board(grid: true).arrange(sizes, rtl: true).origins.last, (
      x: 4.0,
      y: 136.0,
    ));
    expect(board(packed: true).arrange(sizes, rtl: false).origins[2], (
      x: 216.0,
      y: 76.0,
    ));
    expect(() => board(ids: ['a', 'a']), throwsArgumentError);
  });
  test(
    'live placement clamps to the perimeter and Escape restores the origin',
    () {
      final b = board();
      final g = b.interaction.geometry = b.arrange([
        100,
        100,
        100,
        100,
      ], rtl: false);
      b.begin(0);
      expect(b.drag(0, 4, 4), isFalse);
      expect(b.drag(0, 6, 0), isTrue);
      expect(b.drag(0, double.nan, 10), isFalse);
      b.drag(0, 900, 900);
      expect(b.painted(g, 0), (x: 216.0, y: 116.0));
      expect(b.location(g, 0), g.origins.first);
      expect(b.keyPress(0, 'Escape', shift: false), isTrue);
      b.end(0);
      expect(b.painted(g, 0), g.origins.first);
      expect(b.layer(0), 0);
    },
  );
  test('classic outline defers the change and respects resized bounds', () {
    final b = board(outline: true);
    final g = b.interaction.geometry = b.arrange([
      100,
      100,
      100,
      100,
    ], rtl: false);
    b.begin(0);
    expect(b.drag(0, 3, 3), isFalse);
    expect(b.drag(0, 4, 3), isTrue);
    b.drag(0, 50, 100);
    expect(b.preview(g, 0), (x: 54.0, y: 104.0));
    expect(b.painted(g, 0), g.origins.first);
    final smaller = b.interaction.geometry = b.arrange([
      40,
      40,
      40,
      40,
    ], rtl: false);
    b.end(0);
    expect(b.location(smaller, 0), (x: 54.0, y: 56.0));
    expect(b.layer(0), greaterThan(b.layer(1)));
  });
  test('keyboard movement follows tile identity and clamps after reflow', () {
    final b = board();
    final g = b.interaction.geometry = b.arrange([
      100,
      100,
      100,
      100,
    ], rtl: false);
    expect(b.keyPress(0, 'ArrowDown', shift: false), isFalse);
    expect(b.keyPress(0, 'ArrowDown', shift: true), isTrue);
    expect(b.interaction.message, 'a moved to 4, 16.');
    b.keyPress(0, 'ArrowRight', shift: true);
    expect(b.location(g, 0), (x: 16.0, y: 16.0));
    final narrow = board(positions: b.positions, ids: ['b', 'a'], width: 280);
    final n = narrow.interaction.geometry = narrow.arrange([10, 30], rtl: true);
    expect(narrow.location(n, 1), n.origins[1]);
    narrow.keyPress(1, 'ArrowUp', shift: true);
    expect(narrow.location(n, 1).y, n.origins[1].y - 12);
    narrow.positions.reset();
    expect(narrow.location(n, 1), n.origins[1]);
  });
}
