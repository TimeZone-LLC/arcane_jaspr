import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:arcane_docs/app.dart';
import 'package:arcane_docs/layers.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Paint real glyphs instead of the square placeholders in Flutter's test font.
Future<void> loadFonts() async {
  final sdk = Platform.environment['FLUTTER_ROOT'];
  final fixtures = '$sdk/bin/cache/artifacts/material_fonts';
  for (final (family, face) in [
    ('.AppleSystemUIFont', 'SFNS'),
    ('Roboto', 'SFNS'),
    ('sans-serif', 'SFNS'),
    ('monospace', 'SFNSMono'),
    ('serif', 'NewYork'),
  ]) {
    final loader = FontLoader(family);
    final native = File('/System/Library/Fonts/$face.ttf');
    if (native.existsSync()) {
      loader.addFont(native.readAsBytes().then(ByteData.sublistView));
    } else {
      for (final weight in ['Regular', 'Medium', 'Bold']) {
        loader.addFont(
          File('$fixtures/Roboto-$weight.ttf')
              .readAsBytes()
              .then(ByteData.sublistView),
        );
      }
    }
    await loader.load();
  }
  for (final (family, asset) in [
    ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
    (
      'packages/arcane_ui_flutter/ArcaneLucide',
      'packages/arcane_ui_flutter/lib/fonts/lucide.ttf',
    ),
  ]) {
    final loader = FontLoader(family)..addFont(rootBundle.load(asset));
    await loader.load();
  }
}

const _screen = Key('reader');
const _scale = 2;

Future<ByteData> capture(WidgetTester tester, [String? name]) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_screen),
  );
  return (await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _scale.toDouble());
    try {
      if (name != null) {
        final png = await image.toByteData(format: ImageByteFormat.png);
        final file = File('build/reader-themes/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(Uint8List.sublistView(png!));
      }
      return await image.toByteData(format: ImageByteFormat.rawRgba);
    } finally {
      image.dispose();
    }
  }))!;
}

void checkRow(
  WidgetTester tester,
  ByteData pixels,
  String label, {
  required bool selected,
  required ColorScheme scheme,
}) {
  final text = find.text(label).first;
  final glyphs = tester.getRect(text);
  final row = tester.getRect(
    find.ancestor(of: text, matching: find.byType(InkWell)).first,
  );
  final stride = tester.getSize(find.byKey(_screen)).width.round() * _scale;
  int rgb(int x, int y) => pixels.getUint32(4 * (y * stride + x)) >> 8;
  int sample(double x) =>
      rgb((x * _scale).round(), (row.center.dy * _scale).round());
  final background = sample(row.left + 7);
  final fg = selected
      ? scheme.onPrimary
      : tester.widget<Text>(text).style!.color!;
  if (selected) {
    expect(
      background,
      scheme.primary.toARGB32() & 0xffffff,
      reason: '$label selection',
    );
  } else {
    final base = label == 'Lexicon'
        ? sample(row.left - 6)
        : scheme.surface.toARGB32() & 0xffffff;
    expect(background, base, reason: '$label background');
    // A transparent row with elevation can paint shadow through its center
    // or beyond either edge, even when its configured color is correct.
    for (final x in [row.left - 2, row.right - 7, row.right + 2]) {
      expect(sample(x), background, reason: '$label shadow at $x');
    }
  }
  // Count fully covered glyph pixels, ignoring antialiased edges.
  final ink = fg.toARGB32() & 0xffffff;
  var solid = 0;
  for (int y = (glyphs.top * _scale).ceil(); y < glyphs.bottom * _scale; y++) {
    for (
      int x = (glyphs.left * _scale).ceil();
      x < glyphs.right * _scale;
      x++
    ) {
      if (rgb(x, y) == ink) solid++;
    }
  }
  expect(solid, greaterThan(8), reason: '$label text');
  expect(
    a.contrastRatio(0xff000000 | ink, 0xff000000 | background),
    greaterThanOrEqualTo(4.5),
    reason: '$label contrast',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  for (final name in [
    'Arcane Docs',
    for (final t in a.ArcaneTheme.presets) t.name,
  ]) {
    testWidgets('$name sidebar and tabs stay legible in both modes', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 820);
      addTearDown(tester.view.reset);
      if (name == 'Arcane Docs') {
        // Decode the bundled illustration before advancing the fake frame clock.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(
          () => precacheImage(
            MemoryImage(layers),
            tester.element(find.byType(SizedBox)),
          ),
        );
      }
      final services = a.PlatformServices()
        ..register(a.Operation.read, (_) => const a.Result.success(null))
        ..register(
          a.Operation.write,
          (_) => const a.Result<void>.success(null),
        );
      await tester.pumpWidget(
        RepaintBoundary(
          key: _screen,
          child: ArcaneApp(services: services, child: const DocsApp()),
        ),
      );
      await tester.pumpAndSettle();
      final picker = find.byType(DropdownButton<String>);
      if (name != 'Arcane Docs') {
        await tester.tap(picker);
        await tester.pumpAndSettle();
        final item = find.text(name).last;
        await tester.ensureVisible(item);
        await tester.pumpAndSettle();
        await tester.tap(item);
        await tester.pumpAndSettle();
      }
      expect(tester.widget<DropdownButton<String>>(picker).value, name);
      for (final mode in ['light', 'dark']) {
        if (mode == 'dark') {
          await tester.tap(find.bySemanticsLabel('Dark mode'));
          await tester.pumpAndSettle();
          expect(find.bySemanticsLabel('Light mode'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
        final scheme = Theme.of(tester.element(picker)).colorScheme;
        final slug = name.toLowerCase().replaceAll(' ', '-');
        final pixels = await capture(tester, '$slug-$mode');
        for (final label in [
          'Introduction',
          'Jaspr',
          'Lexicon',
          'Installation',
          'Saved',
        ]) {
          checkRow(
            tester,
            pixels,
            label,
            selected: label == 'Introduction' || label == 'Jaspr',
            scheme: scheme,
          );
        }
        if (name == 'Win95' || name == 'Neubrutalism') {
          await tester.tap(find.text('Saved'));
          await tester.pumpAndSettle();
          checkRow(
            tester,
            await capture(tester),
            'Saved',
            selected: true,
            scheme: scheme,
          );
          await tester.tap(find.text('Saved'));
          await tester.pumpAndSettle();
        }
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }
}
