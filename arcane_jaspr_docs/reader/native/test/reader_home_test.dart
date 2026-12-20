import 'dart:convert';

import 'package:arcane_docs/app.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

import 'reader_test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadReaderTestFonts);

  testWidgets('Ascii background stays readable at double text size', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.defaultRouteNameTestValue = '/jaspr/ascii';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final services = a.PlatformServices()
      ..register(a.Operation.read, (_) => const a.Result.success(null));
    await tester.pumpWidget(
      ArcaneApp(services: services, child: const DocsApp()),
    );
    await tester.pump(const Duration(milliseconds: 360));
    final selected = find.descendant(
      of: find.text('Nebula'),
      matching: find.byType(RichText),
    );
    expect(
      tester.renderObject<RenderParagraph>(selected).didExceedMaxLines,
      isFalse,
    );
    expect(find.semantics.byLabel(RegExp('01  Nebula')), findsOne);
  });

  for (final (id, title, action) in [
    ('win95', 'Windows 95', 'Preview'),
    ('neon', 'Neon', 'Pulse'),
    ('shadcn', 'Shadcn', 'Clear all'),
    ('neucomic', 'NeuComic', 'Zap!'),
    ('neubrutalism', 'NeuBrutalism', 'Shift'),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('$id Home fits at 320px with ${scale}x text', (tester) async {
        final style = originalStyles.firstWhere((s) => s.id == id);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 800);
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.platformDispatcher.defaultRouteNameTestValue = '/jaspr';
        addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
        final services = a.PlatformServices()
          ..register(
            a.Operation.read,
            (_) => a.Result.success(jsonEncode({'Jaspr': style.theme.name})),
          );
        await tester.pumpWidget(
          ArcaneApp(services: services, child: const DocsApp()),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        final article = find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'Article',
        );
        final viewport = tester.getRect(
          find.descendant(of: article, matching: find.byType(Scrollable)).first,
        );
        Finder caption(String label) => find
            .descendant(
              of: article,
              matching: find.textContaining(
                RegExp('^${RegExp.escape(label)}\$', caseSensitive: false),
                findRichText: true,
              ),
            )
            .first;
        void fits(Finder text) {
          final bounds = tester.getRect(text);
          expect(bounds.isEmpty, isFalse);
          expect(bounds.intersect(viewport), bounds);
          expect(
            tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
            isFalse,
          );
        }

        fits(caption(title));
        final button = caption(action);
        await Scrollable.ensureVisible(tester.element(button), alignment: .5);
        await tester.pump();
        fits(button);
        expect(button.hitTestable(), findsOneWidget);
      });
    }
  }

  for (final id in ['minimalism', 'ascii']) {
    final ascii = id == 'ascii';
    final style = originalStyles.firstWhere((s) => s.id == id);
    for (final (width, dark) in [
      (320, false),
      (375, false),
      if (ascii) (320, true),
    ]) {
      testWidgets(
        '$id Home opens with visible title and actions at ${width}px, dark=$dark',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(width.toDouble(), 800);
          addTearDown(tester.view.reset);
          tester.platformDispatcher.defaultRouteNameTestValue = '/jaspr';
          addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
          final services = a.PlatformServices()
            ..register(
              a.Operation.read,
              (_) => a.Result.success(
                jsonEncode({'Jaspr': style.theme.name, 'dark': dark}),
              ),
            );
          await tester.pumpWidget(
            ArcaneApp(services: services, child: const DocsApp()),
          );
          // Let the entrance and ASCII decode finish. The orbit and stars keep
          // animating, so the entire page will never settle.
          for (var frame = 0; frame < 8; frame++) {
            await tester.pump(const Duration(milliseconds: 360));
          }

          final article = find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.label == 'Article',
          );
          final scroll = find
              .descendant(of: article, matching: find.byType(Scrollable))
              .first;
          expect(tester.state<ScrollableState>(scroll).position.pixels, 0);
          final viewport = tester.getRect(scroll);
          Rect visible(Finder finder) {
            final item = find.descendant(of: article, matching: finder).first;
            final bounds = tester.getRect(item);
            expect(bounds.isEmpty, isFalse, reason: finder.toString());
            expect(
              bounds.intersect(viewport),
              bounds,
              reason: finder.toString(),
            );
            final render = tester.renderObject(item);
            if (render is RenderParagraph) {
              expect(
                render.didExceedMaxLines,
                isFalse,
                reason: finder.toString(),
              );
            }
            return bounds;
          }

          final title = visible(
            ascii
                ? find.byWidgetPredicate(
                    (w) =>
                        w is Semantics &&
                        w.properties.header == true &&
                        w.properties.label == 'ASCII',
                  )
                : find.text('Minimalism.', findRichText: true),
          );
          final tagline = visible(
            find.text(
              ascii
                  ? 'A universe made of characters.'
                  : 'A lighter kind of interface.',
              findRichText: true,
            ),
          );
          expect(title.bottom, lessThanOrEqualTo(tagline.top));
          for (final label
              in ascii
                  ? ['Components', 'Source ↗']
                  : ['Explore components', 'Use this theme']) {
            final action = find.text(label, findRichText: true);
            expect(visible(action).top, greaterThanOrEqualTo(tagline.bottom));
            expect(action.hitTestable(), findsOneWidget);
          }
          if (ascii && dark) {
            expect(find.text('Background'), findsNothing);
            expect(find.bySemanticsLabel(RegExp('Background')), findsWidgets);
            final scene = visible(find.text('01  Nebula'));
            final arrows = [
              find.text('←').hitTestable(),
              // The Components button above the picker also ends in an arrow.
              find.text('→').hitTestable().last,
            ];
            for (final arrow in arrows) {
              expect(tester.getCenter(arrow).dy, closeTo(scene.center.dy, .5));
            }
            final banner = find.byType(TextField).first;
            await tester.enterText(banner, '');
            await tester.pump(const Duration(milliseconds: 250));
            final hint = find.text('Max 10 characters', findRichText: true);
            expect(
              tester.renderObject<RenderParagraph>(hint).didExceedMaxLines,
              isFalse,
            );
          }
        },
      );
    }
  }
}
