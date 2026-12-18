import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (styles, route, token) in [
    (originalStyles, 'jaspr/docs', 'html.dart'),
    (lexiconStyles, 'lexicon/guide/basics/installation', 'arcane_lexicon'),
  ]) {
    for (final style in {for (final s in styles) s.id: s}.values) {
      for (final dark in [false, true]) {
        testWidgets(
          '${style.site}/${style.id} inline code at phone width, dark=$dark',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = const Size(320, 700);
            addTearDown(tester.view.reset);
            final page = book.pages.singleWhere((p) => p.id == route);
            await tester.pumpWidget(
              ArcaneApp(
                child: a.ArcaneThemeProvider(
                  theme: style.themeFor(dark),
                  brightness: dark ? a.Brightness.dark : a.Brightness.light,
                  child: a.ArcaneScrollArea(
                    height: 700,
                    child: Article(
                      page: page,
                      open: (_) {},
                      viewportWidth: 320,
                    ),
                  ),
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 100));
            expect(tester.takeException(), isNull);
            if (route.startsWith('lexicon/')) {
              for (final value in ['Arcane Arts', '2025-01-11']) {
                final field = find.text(value);
                expect(field, findsOneWidget);
                final text = tester
                    .widget<RichText>(
                      find.descendant(
                        of: field,
                        matching: find.byType(RichText),
                      ),
                    )
                    .text;
                expect(
                  text.style?.fontFeatures?.contains(
                        const FontFeature.tabularFigures(),
                      ) ??
                      false,
                  style.id == 'minimalism',
                );
                final bounds = tester.getRect(field);
                expect(bounds.left, greaterThanOrEqualTo(0));
                expect(bounds.right, lessThanOrEqualTo(320));
              }
            }
            if (style.id == 'ascii') {
              final spans = tester
                  .widgetList<Text>(find.byType(Text))
                  .expand(
                    (text) =>
                        (text.textSpan as TextSpan?)?.children
                            ?.whereType<TextSpan>() ??
                        const <TextSpan>[],
                  );
              expect(spans.map((span) => span.text), contains(token));
              return;
            }
            final run = find.text(token).first;
            expect(run, findsOneWidget);
            final box = tester
                .widgetList<Container>(
                  find.ancestor(of: run, matching: find.byType(Container)),
                )
                .firstWhere(
                  (c) =>
                      c.padding ==
                          const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ) ||
                      c.padding ==
                          const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                );
            final shape = box.decoration! as BoxDecoration;
            final outline = switch (style.id) {
              'neubrutalism' => 2.0,
              'neucomic' => 1.0,
              _ => 0.0,
            };
            expect(shape.border?.dimensions.horizontal ?? 0, outline * 2);
            expect(
              shape.color,
              Color((dark ? style.dark : style.light).inlineBackground),
            );
            expect(tester.widget<Text>(run).style?.backgroundColor, isNull);
          },
        );
      }
    }
  }
}
