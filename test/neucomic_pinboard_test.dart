import 'package:arcane_jaspr/core/props/gallery_props.dart';
import 'package:arcane_jaspr_neubrutalism/src/neubrutalism_variant.dart';
import 'package:arcane_jaspr_neubrutalism/src/renderers/gallery.dart';
import 'package:jaspr_test/jaspr_test.dart';

void main() {
  const NeubrutalismGallery board = NeubrutalismGallery(
    GalleryProps(tiles: <ArcaneGalleryTile>[], ariaLabel: 'Prints'),
    variant: NeubrutalismVariant.neuComic,
  );

  ArcaneGalleryTile printTile(String id, String title) => ArcaneGalleryTile(
    decorationId: id,
    title: title,
    href: '/art/$title',
    media: const ArcaneGalleryMedia(aspectRatio: 1),
  );

  test('mounts survive new posts, sorting, and caption changes', () {
    final List<String> ids = <String>['00031', '00068', '00042', '00045'];
    Map<String, String> styles(String id, String title) =>
        board.tileStyles(printTile('dummy-p-$id', title));
    final Map<String, Map<String, String>> initial =
        <String, Map<String, String>>{
          for (final String id in ids) id: styles(id, 'Original'),
        };
    expect(
      initial.values.map((s) => s['--neucomic-mount']).toSet(),
      hasLength(4),
    );
    for (final String id in <String>['new-post', ...ids.reversed]) {
      final Map<String, String> updated = styles(id, 'Revised');
      if (initial.containsKey(id)) expect(updated, initial[id]);
    }
  });
  test('classic galleries retain their undecorated frame', () {
    final NeubrutalismGallery classic = NeubrutalismGallery(board.props);
    expect(
      classic.tileStyles(printTile('sample', 'Test')),
      isNot(contains('--neucomic-mount')),
    );
  });
}
