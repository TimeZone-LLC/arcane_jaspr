import 'dart:convert';

import 'package:arcane_docs/app.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_docs_native/main.dart' show readerSlots;
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show RenderParagraph, debugOnProfilePaint;
import 'package:flutter_test/flutter_test.dart';

import 'reader_test_fonts.dart';

Finder _label(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
  description: label,
);

ScrollPosition _article(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(of: _label('Article'), matching: find.byType(Scrollable))
          .first,
    )
    .position;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadReaderTestFonts);
  testWidgets('Lexicon Docs reopens at the top and keeps its own bookmark', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 760);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue = '/lexicon/docs';
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    String preferences = jsonEncode({
      'Lexicon': 'shadcn',
      'saved': ['lexicon'],
    });
    final services = a.PlatformServices()
      ..register(a.Operation.read, (_) => a.Result.success(preferences))
      ..register(a.Operation.write, (data) {
        preferences = data.value;
        return const a.Result<void>.success(null);
      });
    Future<void> load() async {
      await tester.pumpWidget(
        ArcaneApp(services: services, child: const DocsApp()),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    final demo = find.text('83 live examples');
    await load();
    expect(demo, findsNothing);
    _article(tester).jumpTo(_article(tester).maxScrollExtent);
    await tester.pumpAndSettle();
    expect(_article(tester).pixels, greaterThan(0));
    await tap(
      find.descendant(of: _label('Article'), matching: _label('Docs')).last,
    );
    expect(_article(tester).pixels, 0);
    await tap(_label('Save this article'));
    expect(jsonDecode(preferences)['saved'], ['lexicon', 'lexicon/docs']);
    await tester.pumpWidget(const SizedBox.shrink());
    await load();
    await tap(_label('Saved pages'));
    await tap(_label('Arcane Lexicon Home'));
    expect(demo, findsWidgets);
    await tap(_label('Saved pages'));
    await tap(_label('Arcane Lexicon'));
    expect(demo, findsNothing);
    await tap(_label('Unsave this article'));
    expect(jsonDecode(preferences)['saved'], ['lexicon']);
    await tap(_label('Home'));
    expect(demo, findsWidgets);
    final search = find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.hintText == 'Search docs...',
    );
    await tester.enterText(search, 'Arcane Lexicon');
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(demo, findsNothing);
    expect(_label('Save this article'), findsOneWidget);
  });
  testWidgets('wrapped Lexicon links keep their NeuBrutalism padding', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue =
        '/lexicon/guide/advanced/keyboard-shortcuts';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final style = lexiconStyles.firstWhere((s) => s.id == 'neubrutalism');
    final services = a.PlatformServices()
      ..register(
        a.Operation.read,
        (_) => a.Result.success(
          jsonEncode({'Lexicon': style.theme.name, 'dark': false}),
        ),
      );
    await tester.pumpWidget(
      ArcaneApp(services: services, child: const DocsApp()),
    );
    await tester.pumpAndSettle();

    const title = 'Keyboard and Interaction Shortcuts';
    final link = find.descendant(
      of: _label('Documentation navigation'),
      matching: _label(title),
    );
    final target = tester.getRect(link);
    final label = tester.getRect(
      find.descendant(of: link, matching: find.text(title)),
    );
    final ink = Color(style.light.controlBorder);
    final frame = find.descendant(
      of: link,
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).border ==
                Border.all(color: ink, width: 2),
      ),
    );
    final rail = tester.getRect(
      find.descendant(
        of: link,
        matching: find.byWidgetPredicate(
          (w) => w is Container && w.color == ink,
        ),
      ),
    );

    // The active link replaces the divider with a full frame. Its face
    // moves inside the stationary target and the rail sits inside the frame.
    final row = target.shift(const Offset(2, 2));
    expect(tester.getRect(frame), row);
    final inside = row.deflate(2);
    expect(rail.width, closeTo(6, .1));
    expect(rail.right, closeTo(inside.right, .1));
    expect(rail.top, closeTo(inside.top, .1));
    expect(rail.bottom, closeTo(inside.bottom, .1));
    expect(
      label.height,
      greaterThan(style.light.navSize * 1.5),
      reason: 'The title must wrap to exercise a tall row',
    );
    expect(label.top - inside.top, closeTo(12, .1));
    expect(inside.bottom - label.bottom, closeTo(12, .1));
  });

  for (final id in lexiconStyles.map((s) => s.id).toSet()) {
    testWidgets('Lexicon paging links align at 680px in $id', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(680, 900);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.defaultRouteNameTestValue =
          '/lexicon/guide/advanced/github-integration';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      final style = lexiconStyles.firstWhere((s) => s.id == id);
      final services = a.PlatformServices()
        ..register(
          a.Operation.read,
          (_) => a.Result.success(jsonEncode({'Lexicon': style.theme.name})),
        );
      await tester.pumpWidget(
        ArcaneApp(
          slots: readerSlots,
          services: services,
          child: const DocsApp(),
        ),
      );
      await tester.pumpAndSettle();

      final previous = _label('Previous, Keyboard and Interaction Shortcuts');
      final next = _label('Next, Sitemap Utility');
      await tester.ensureVisible(previous);
      await tester.pumpAndSettle();
      final left = tester.getRect(previous.hitTestable());
      final right = tester.getRect(next.hitTestable());
      expect(left.right, lessThan(right.left));
      expect(left.top, closeTo(right.top, .01));
      expect(left.bottom, closeTo(right.bottom, .01));
    });
  }

  for (final id in ['neubrutalism', 'neucomic']) {
    testWidgets('$id desktop sidebar has no extra frame inset', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final style = originalStyles.firstWhere((s) => s.id == id);
      final services = a.PlatformServices()
        ..register(
          a.Operation.read,
          (_) => a.Result.success(jsonEncode({'Jaspr': style.theme.name})),
        );
      final nav = _label('Documentation navigation');
      Rect row(String label) =>
          tester.getRect(find.descendant(of: nav, matching: _label(label)));
      for (final width in [1160.0, 1440.0]) {
        tester.view.physicalSize = Size(width, 900);
        await tester.pumpWidget(
          ArcaneApp(services: services, child: const DocsApp()),
        );
        await tester.pumpAndSettle();
        final pane = tester.getRect(nav);
        // Only the Pages heading precedes Home. The standalone scroll area's
        // decorative border and padding would also indent every sidebar link.
        expect(row('Home').top - pane.top, closeTo(48, .1));
        final overview = row('Overview');
        expect(overview.left, pane.left);
        expect(overview.right, pane.right);
      }
    });
  }
  final styles = {
    for (final s in [...originalStyles, ...lexiconStyles]) (s.site, s.id): s,
  };
  for (final style in styles.values) {
    testWidgets(
      '${style.site} ${style.id} compact home scroll and article links',
      (tester) async {
        final lexicon = style.site == 'Lexicon';
        final home = lexicon ? 'lexicon' : 'jaspr';
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 700);
        addTearDown(tester.view.reset);
        tester.platformDispatcher.defaultRouteNameTestValue = '/$home';
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        final opened = <Uri>[];
        final services = a.PlatformServices()
          ..register(
            a.Operation.read,
            (_) => a.Result.success(jsonEncode({style.site: style.theme.name})),
          )
          ..register(a.Operation.open, (uri) {
            opened.add(uri);
            return const a.Result<void>.success(null);
          });
        await tester.pumpWidget(
          ArcaneApp(services: services, child: const DocsApp()),
        );
        await tester.pumpAndSettle();
        final scroller = _article(tester);
        expect(scroller.maxScrollExtent, greaterThan(120));
        // The article can move on every frame without repainting static prose.
        final paragraphs = <RenderParagraph>{};
        final old = debugOnProfilePaint;
        debugOnProfilePaint = (node) {
          if (node is RenderParagraph && !paragraphs.add(node)) {
            fail(
              'Repeatedly painted ${node.text.toPlainText()} while scrolling',
            );
          }
        };
        try {
          for (final offset in [30, 60, 90, 120, 90, 60, 30, 0]) {
            scroller.jumpTo(offset.toDouble());
            await tester.pump(const Duration(milliseconds: 17));
          }
        } finally {
          debugOnProfilePaint = old;
        }
        final path = lexicon ? 'guide/basics/configuration' : 'docs';
        await tester.binding.handlePushRoute('/$home/$path');
        await tester.pumpAndSettle();
        Future<void> end() async {
          final position = _article(tester);
          expect(position.pixels, 0);
          position.jumpTo(position.maxScrollExtent);
          await tester.pumpAndSettle();
        }

        await end();
        if (lexicon) {
          expect(find.text('getting-started').hitTestable(), findsOneWidget);
        }
        final edit = find
            .text('Edit this page', findRichText: true)
            .hitTestable();
        final paragraph = tester.renderObject<RenderParagraph>(edit);
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(paragraph.text.style!.letterSpacing ?? 0, 0);
        await tester.tap(edit);
        await tester.pumpAndSettle();
        final file = lexicon
            ? 'example/content/$path.md'
            : 'arcane_jaspr_docs/arcane_jaspr_docs_web/content/docs/index.md';
        expect(
          opened.single.path,
          '/TimeZone-LLC/arcane_$home/edit/arcane-ui/preview/$file',
        );
        final next = _label(lexicon ? 'Next, Running' : 'Next, Quick Start');
        final prev = _label(
          lexicon ? 'Previous, Configuration' : 'Previous, Introduction',
        );
        expect(_label('Previous, Installation').hitTestable(), findsOneWidget);
        final hold = await tester.startGesture(tester.getCenter(next));
        await tester.pump(const Duration(milliseconds: 800));
        expect(next.hitTestable(), findsOneWidget);
        await hold.up();
        await tester.pumpAndSettle();
        await end();
        await tester.tap(prev.hitTestable());
        await tester.pumpAndSettle();
        expect(_article(tester).pixels, 0);
        expect(next, findsOneWidget);
        expect(opened, hasLength(1));
      },
    );
  }
}
