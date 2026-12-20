import 'dart:convert';

import 'package:arcane_docs/app.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:flutter_test/flutter_test.dart';

import 'reader_test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late bool hasAkzidenz;
  setUpAll(() async {
    await loadReaderTestFonts();
    final assets = await AssetManifest.loadFromAssetBundle(rootBundle);
    hasAkzidenz = assets.listAssets().contains(
      'fonts/local/Akzidenz-GroteskPro-500.ttf',
    );
  });

  Future<void> mount(WidgetTester tester, String slug, String family) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 900);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue =
        '/jaspr/docs/components/$slug';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final style = originalStyles.firstWhere((s) => s.id == family);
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
  }

  // The checkbox sample has five rows. Even a small default tile inset
  // accumulates into a visible shift of the heading below the example.
  for (final (family, captionX, descriptionGap, phoneTop, desktopTop) in [
    ('ascii', 72.88, 3.2, 579.17, 576.81),
    ('minimalism', 94.0, 4.0, 808.02, 766.81),
    ('shadcn', 94.0, 4.0, 772.8, 743.2),
    ('neon', 73.0, 4.0, 749.58, 713.19),
    ('neucomic', 116.0, 4.0, 862.13, 959.56),
    ('neubrutalism', 120.0, 4.0, 892.09, 982.73),
    // The original Win95 sidebar leaves an 84px column on compact screens.
    ('win95', 657.5, 3.2, null, 726.38),
  ]) {
    testWidgets('$family checkbox labels and heading', (tester) async {
      await mount(tester, 'checkbox', family);
      for (final (width, top) in [(375.0, phoneTop), (1440.0, desktopTop)]) {
        tester.view.physicalSize = Size(width, 900);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        final tile = tester.widget<CheckboxListTile>(
          find.ancestor(
            of: find.text('Enable notifications'),
            matching: find.byType(CheckboxListTile),
          ),
        );
        // Measure the actual line boxes. The Text widget inside each box
        // still has Flutter's integer height for every line it paints.
        final label = tester.getRect(find.byWidget(tile.title!));
        final description = tester.getRect(
          find.byWidget((tile.subtitle! as Padding).child!),
        );
        expect(
          find.text('Receive updates when a background task completes.'),
          findsOneWidget,
        );
        expect(description.left, closeTo(label.left, .1));
        expect(description.top - label.bottom, closeTo(descriptionGap, .1));
        if (width == (phoneTop == null ? 1440 : 375)) {
          expect(label.left, closeTo(captionX, .2));
        }
        if (top != null && hasAkzidenz) {
          final heading = find.byWidgetPredicate(
            (w) =>
                w is RichText &&
                w.text.toPlainText().toLowerCase() == 'arcanecheckbox' &&
                (w.text.style?.fontSize ?? 0) > 19,
          );
          expect(
            tester.getTopLeft(heading).dy,
            closeTo(top, 3),
            reason: '$width px',
          );
        }
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }

  // The sample includes three interactive rows and two disabled rows.
  // Requiring five additional 48px rows would push some phone headings
  // more than 100px below the original.
  for (final (family, expectedTop) in [
    ('ascii', 579.17),
    ('minimalism', 808.02),
    ('shadcn', 772.80),
    ('neon', 749.58),
    ('neucomic', 862.13),
    ('neubrutalism', 892.09),
  ]) {
    testWidgets(
      '$family phone checkbox group preserves usable tap areas',
      (tester) async {
        await mount(tester, 'checkbox', family);
        final rows = find.byType(CheckboxListTile);
        expect(rows, findsNWidgets(5));
        for (var index = 0; index < 3; index++) {
          final row = rows.at(index);
          final bounds = tester.getRect(row);
          expect(bounds.height, greaterThanOrEqualTo(48));
          final initial = tester.widget<CheckboxListTile>(row).value;
          await tester.tapAt(bounds.topCenter + const Offset(0, 1));
          await tester.pump();
          expect(tester.widget<CheckboxListTile>(row).value, !initial!);
          await tester.tapAt(bounds.bottomCenter - const Offset(0, 1));
          await tester.pump();
          expect(tester.widget<CheckboxListTile>(row).value, initial);
        }
        for (final i in [3, 4]) {
          expect(tester.widget<CheckboxListTile>(rows.at(i)).onChanged, isNull);
        }
        final heading = find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().toLowerCase() == 'arcanecheckbox' &&
              (w.text.style?.fontSize ?? 0) > 19,
        );
        // In these narrower panels Inter wraps the notification description
        // to three lines. Akzidenz fits it in two at the same 14px size.
        final extraLine =
            !hasAkzidenz && (family == 'neucomic' || family == 'neubrutalism');
        expect(
          tester.getTopLeft(heading).dy,
          closeTo(
            expectedTop + (extraLine ? 14 * 1.4 : 0),
            family == 'shadcn' ? 6 : 1,
          ),
        );
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );
  }

  // Measure below the entire example. These samples expose extra tap
  // padding around actions and rounding errors in long code listings.
  for (final (slug, family, width, title, top) in [
    // Chart labels and the ASCII waveform have fractional line heights.
    ('chart', 'neon', 375.0, 'ArcaneChart', 827.23),
    ('chart', 'neon', 1440.0, 'ArcaneChart', 828.03),
    ('chart', 'ascii', 375.0, 'ArcaneChart', 511.67),
    ('chart', 'ascii', 1440.0, 'ArcaneChart', 530.39),
    ('button', 'neucomic', 375.0, 'Button', 932.77),
    ('progress', 'win95', 1440.0, 'ArcaneProgressBar', 789.80),
    ('scroll-area', 'win95', 1440.0, 'ArcaneScrollArea', 950.88),
    ('data-table', 'win95', 1440.0, 'DataTable', 782.81),
  ]) {
    testWidgets('$family $slug heading below the demo and code at ${width}px', (
      tester,
    ) async {
      await mount(tester, slug, family);
      tester.view.physicalSize = Size(width, 900);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      final heading = find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText().toLowerCase() == title.toLowerCase() &&
            (w.text.style?.fontSize ?? 0) > 19,
      );
      expect(tester.getTopLeft(heading).dy, closeTo(top, 1));
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }

  // First heading positions in the original Jaspr articles at 375px,
  // measured below the live demo, toolbar and complete source listing.
  for (final (slug, family, title, top) in [
    ('dropdown-menu', 'neubrutalism', 'ArcaneDropdownMenu', 859.0),
    ('dropdown-menu', 'minimalism', 'ArcaneDropdownMenu', 778.89),
    ('dropdown-menu', 'neon', 'ArcaneDropdownMenu', 728.89),
    ('radio-group', 'shadcn', 'ArcaneRadioGroup', 826.55),
    ('radio-group', 'neon', 'ArcaneRadioGroup', 785.55),
    ('radio-group', 'neubrutalism', 'ArcaneRadioGroup', 990.3),
    ('input-group', 'neubrutalism', 'ArcaneInputGroup', 944.75),
    ('switch', 'neubrutalism', 'ArcaneToggleSwitch', 996.91),
    ('switch', 'minimalism', 'ArcaneToggleSwitch', 762.02),
    ('switch', 'shadcn', 'ArcaneToggleSwitch', 736.02),
    ('switch', 'neon', 'ArcaneToggleSwitch', 714.77),
    ('navigation-menu', 'neubrutalism', 'ArcaneNavDropdown', 944.75),
    ('breadcrumb', 'neon', 'ArcaneBreadcrumbs', 707.45),
    ('carousel', 'minimalism', 'CardCarousel', 757.45),
  ]) {
    testWidgets('$family $slug heading and source path', (tester) async {
      await mount(tester, slug, family);
      for (final width in [375.0, 390.0, 320.0, 1440.0]) {
        tester.view.physicalSize = Size(width, 900);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        final article = find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'Article',
        );
        final content = find.descendant(
          of: article,
          matching: find.byType(RichText),
        );
        final paragraphs = content.evaluate().map(
          (e) => e.renderObject! as RenderParagraph,
        );
        final heading = paragraphs.singleWhere(
          (p) =>
              p.text.toPlainText() == title &&
              (p.text.style?.fontSize ?? 0) > 20,
        );
        final source = paragraphs.singleWhere(
          (p) => p.text.toPlainText().startsWith('Source: '),
        );
        final path = paragraphs.singleWhere(
          (p) => p.text.toPlainText().startsWith('lib/component/'),
        );
        final brutal = family == 'neubrutalism';
        final desktop = width == 1440;
        final reason = '$title at ${width}px';
        // Copy and the selectors must share the Code row. A wrapped action
        // pushes all subsequent text down even when the sample itself fits.
        final bar = paragraphs.singleWhere(
          (p) => p.text.toPlainText() == 'Code',
        );
        final copy = paragraphs.singleWhere(
          (p) => p.text.toPlainText() == 'Copy',
        );
        expect(
          copy.localToGlobal(Offset.zero).dy,
          closeTo(bar.localToGlobal(Offset.zero).dy, 1),
          reason: reason,
        );
        if (width == 375 && hasAkzidenz) {
          expect(
            heading.localToGlobal(Offset.zero).dy,
            closeTo(top, 2),
            reason: reason,
          );
        }
        for (final p in [heading, path]) {
          expect(p.didExceedMaxLines, isFalse, reason: reason);
          final boxes = p.getBoxesForSelection(
            TextSelection(
              baseOffset: 0,
              extentOffset: p.text.toPlainText().length,
            ),
          );
          expect(boxes, isNotEmpty);
          for (final box in boxes) {
            expect(box.left, greaterThanOrEqualTo(-1), reason: reason);
            expect(
              box.right,
              lessThanOrEqualTo(p.size.width + 1),
              reason: reason,
            );
          }
        }

        // The original uses one line, even when its title escapes the column.
        // A 320px phone and the wider Inter fallback can need a second line.
        final leading = brutal ? (desktop ? 67.68 : 37.6) : 45.0;
        final canWrap =
            width == 320 ||
            (!desktop &&
                family == 'minimalism' &&
                !hasAkzidenz &&
                slug == 'dropdown-menu');
        expect(
          heading.size.height,
          canWrap
              ? anyOf(closeTo(leading, 1), closeTo(2 * leading, 1))
              : closeTo(leading, 1),
          reason: reason,
        );
        // At 320px the compact Hack face fits 36 characters, or 37 in
        // the wider NeuBrutalism column. Longer paths wrap at full size.
        final wrapsPath =
            width == 320 && path.text.toPlainText().length > (brutal ? 37 : 36);
        if (width == 320) {
          expect(
            path.text.style?.fontSize,
            wrapsPath ? 14 : 13,
            reason: reason,
          );
        }
        expect(
          path.size.height,
          closeTo(wrapsPath ? 47.6 : 23.8, 1),
          reason: reason,
        );

        // On a phone the source chip starts immediately below its label.
        // On desktop both share a line.
        final offset =
            path.localToGlobal(Offset.zero) - source.localToGlobal(Offset.zero);
        final inset = brutal ? 8 : 6;
        if (desktop) {
          expect(offset.dx, greaterThan(inset));
          expect(offset.dy, lessThan(6));
        } else {
          expect(offset.dx, closeTo(inset, 1), reason: reason);
          expect(
            offset.dy,
            closeTo(
              brutal
                  ? 31
                  : family == 'neon'
                  ? 28
                  : 30,
              1,
            ),
            reason: reason,
          );
        }
      }
    });
  }
}
