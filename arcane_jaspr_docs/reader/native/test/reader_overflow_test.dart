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

  for (final (route, family) in [
    ('jaspr/docs/styles/typography', 'neubrutalism'),
    ('jaspr/docs/styles/typography', 'ascii'),
    ('lexicon/reference/components', 'shadcn'),
    ('lexicon/features/rich-markdown', 'neubrutalism'),
    ('lexicon/reference/theming', 'ascii'),
  ]) {
    testWidgets('320px $family article stays within its width on $route', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 700);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.defaultRouteNameTestValue = '/$route';
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final styles = route.startsWith('jaspr/')
          ? originalStyles
          : lexiconStyles;
      final style = styles.firstWhere((s) => s.id == family);
      final services = a.PlatformServices()
        ..register(
          a.Operation.read,
          (_) => a.Result.success(jsonEncode({style.site: style.theme.name})),
        );
      await tester.pumpWidget(
        ArcaneApp(services: services, child: const DocsApp()),
      );
      // Live examples can keep animating. Resolve preferences and lay out the page.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final article = find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Article',
      );
      final content = find.descendant(
        of: article,
        matching: find.byType(RichText),
      );
      final paragraphs = content.evaluate().toList();
      expect(paragraphs, isNotEmpty);
      final failures = <String>[];
      final words = RegExp(r'\S+');
      // asciiRule draws a decorative stroke longer than the available
      // width and clips it to the frame. Keep checking its visible prefix.
      final stroke = RegExp(r'[┄─]{10,}$');
      for (final element in paragraphs) {
        final p = element.renderObject! as RenderParagraph;
        final text = p.text
            .toPlainText(includeSemanticsLabels: false)
            .replaceFirst(stroke, '');
        if (text.trim().isEmpty) continue;
        final bounds = p.localToGlobal(Offset.zero) & p.size;
        final sample = text.length > 80 ? text.substring(0, 80) : text;
        if (p.didExceedMaxLines) failures.add('truncated $bounds $sample');
        // A code listing or wide table may extend past the screen when it
        // has its own scroll view. The paragraph must still fit its box.
        // A whole-line selection includes trailing spaces after wrapping.
        // Only visible words need to fit the horizontal layout.
        for (final word in words.allMatches(text)) {
          final boxes = p.getBoxesForSelection(
            TextSelection(baseOffset: word.start, extentOffset: word.end),
          );
          if (boxes.any(
            (box) => box.left < -1 || box.right > p.size.width + 1,
          )) {
            failures.add('clipped word in $bounds $sample');
            break;
          }
        }
        if ((bounds.left < -1 || bounds.right > 321) &&
            Scrollable.maybeOf(element, axis: Axis.horizontal) == null) {
          failures.add('outside viewport $bounds $sample');
        }
      }
      expect(failures, isEmpty);
    }, semanticsEnabled: false);
  }
}
