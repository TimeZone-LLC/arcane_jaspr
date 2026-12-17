import 'package:arcane_ui_flutter/src/gallery.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'gallery captions keep one accessible title across theme changes',
    (tester) async {
      for (final theme in [
        a.ArcaneTheme.shadcn,
        a.ArcaneTheme.ascii,
        a.ArcaneTheme.win95,
        a.ArcaneTheme.neuComic,
      ]) {
        await tester.pumpWidget(
          ArcaneApp(
            child: a.Theme(
              data: theme,
              child: a.Screen(
                child: a.ArcaneGallery(
                  ariaLabel: 'Portfolio',
                  tiles: [
                    a.ArcaneGalleryTile(
                      media: const a.ArcaneGalleryMedia(aspectRatio: 4),
                      mediaChild: const a.Text('Artwork'),
                      title: 'Snow peaks',
                      meta: 'Winter',
                      onTap: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final label = find.bySemanticsLabel(RegExp('Snow peaks'));
        expect(label, findsOneWidget, reason: theme.name);
        expect(
          'Snow peaks'.allMatches(tester.getSemantics(label).label),
          hasLength(1),
        );
        final title = find.text('Snow peaks');
        if (theme == a.ArcaneTheme.shadcn) {
          expect(title, findsNothing);
          expect(find.text('Winter'), findsNothing);
        } else {
          expect(title, findsOneWidget);
          final photo = tester.getTopLeft(find.text('Artwork')).dy;
          final above = theme != a.ArcaneTheme.neuComic;
          expect(
            tester.getTopLeft(title).dy,
            above ? lessThan(photo) : greaterThan(photo),
          );
          expect(
            tester.getTopLeft(find.text('Winter')).dy,
            above ? lessThan(photo) : greaterThan(photo),
          );
        }
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('free placement, cancellation, keyboard, remount and reset', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const f.Size(600, 860);
    addTearDown(tester.view.reset);
    final services = a.PlatformServices();
    Future<void> mount({bool visible = true}) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.Screen(
            child: visible
                ? a.ArcaneGallery(
                    id: 'desk',
                    ariaLabel: 'Photos',
                    draggableTiles: true,
                    minColumnWidth: 220,
                    tiles: [
                      for (final id in ['Lake', 'Falls', 'Beach', 'Rock'])
                        a.ArcaneGalleryTile(
                          dragId: id,
                          media: a.ArcaneGalleryMedia(alt: id, aspectRatio: 4),
                          mediaChild: a.Text('Item $id'),
                        ),
                    ],
                  )
                : const a.Text('Hidden'),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await mount();
    final handle = find.text('Lake');
    f.Offset point() => tester.getTopLeft(find.text('Item Lake'));
    final origin = point();
    await tester.drag(handle, const f.Offset(65, 45));
    await tester.pumpAndSettle();
    expect(point() - origin, const f.Offset(65, 45));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(point() - origin, const f.Offset(65, 61));
    final drag = await tester.startGesture(tester.getCenter(handle));
    await drag.moveBy(const f.Offset(55, 30));
    await tester.pump();
    expect(point().dx, greaterThan(origin.dx + 65));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await drag.up();
    await tester.pumpAndSettle();
    expect(point() - origin, const f.Offset(65, 61));
    final interrupted = await tester.startGesture(tester.getCenter(handle));
    await interrupted.moveBy(const f.Offset(18, 12));
    await tester.pump();
    expect(point() - origin, const f.Offset(83, 73));
    await interrupted.cancel();
    await tester.pumpAndSettle();
    expect(point() - origin, const f.Offset(65, 61));
    await mount(visible: false);
    await mount();
    expect(point() - origin, const f.Offset(65, 61));
    await tester.tap(handle);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Move Lake up'));
    await tester.pumpAndSettle();
    expect(point() - origin, const f.Offset(65, 45));
    tester.view.physicalSize = const f.Size(320, 860);
    await tester.pumpAndSettle();
    expect(point().dx, lessThan(65));
    tester.view.physicalSize = const f.Size(600, 860);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset positions'));
    await tester.pumpAndSettle();
    expect(point(), origin);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a slow vertical drag on the handle wins inside a scroll view', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const f.Size(320, 500);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ArcaneApp(
        child: a.Screen(
          child: a.ArcaneGallery(
            ariaLabel: 'Long board',
            draggableTiles: true,
            tiles: [
              for (var i = 0; i < 8; i++)
                a.ArcaneGalleryTile(
                  dragId: '$i',
                  media: a.ArcaneGalleryMedia(aspectRatio: 3, alt: 'Tile $i'),
                  mediaChild: a.Text('Photo $i'),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final handle = find.text('Tile 1');
    final origin = tester.getTopLeft(handle);
    final drag = await tester.startGesture(tester.getCenter(handle));
    for (var i = 0; i < 12; i++) {
      await drag.moveBy(const f.Offset(0, -4));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await drag.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(handle), origin - const f.Offset(0, 48));
    expect(tester.getTopLeft(find.text('Tile 0')).dy, greaterThanOrEqualTo(0));
  });

  testWidgets(
    'drag and keyboard alternatives keep the tile identity after a new data set',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const f.Size(320, 720);
      addTearDown(tester.view.reset);
      final services = a.PlatformServices();
      final order = <String>[];
      Future<void> pump(List<String> names) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.Screen(
              child: a.ArcaneGallery(
                ariaLabel: 'Tiles',
                draggableTiles: true,
                packing: true,
                onReorder: (tiles) =>
                    order.add(tiles.map((tile) => tile.dragId).join()),
                tiles: [
                  for (final name in names)
                    a.ArcaneGalleryTile(
                      dragId: name,
                      title: name,
                      media: const a.ArcaneGalleryMedia(aspectRatio: 3),
                      mediaChild: a.Text('Photo $name'),
                    ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pump(['A', 'B', 'C']);
      await tester.drag(
        find.byType(NativeGalleryGrip).first,
        const f.Offset(80, 0),
      );
      await tester.pumpAndSettle();
      expect(order, ['BAC']);
      await pump(['A', 'B', 'D']);
      expect(
        tester.getTopLeft(find.text('Photo B')).dy,
        lessThan(tester.getTopLeft(find.text('Photo A')).dy),
      );
      await tester.tap(find.byTooltip('Move A earlier'));
      await tester.pumpAndSettle();
      expect(order, ['BAC', 'ABD']);
      tester.view.physicalSize = const f.Size(1024, 640);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Photo A')).dx,
        lessThan(tester.getTopLeft(find.text('Photo B')).dx),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
