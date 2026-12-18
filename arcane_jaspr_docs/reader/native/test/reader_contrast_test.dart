import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:arcane_docs/app.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_docs_native/reader_fonts.dart';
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
    ('Courier New', 'Supplemental/Courier New'),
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
    ('ArcaneMono', 'fonts/ArcaneMono-400.ttf'),
    ('ArcaneCells', 'fonts/ArcaneCells-400.ttf'),
    ('Hack', 'fonts/Hack-Regular.ttf'),
    ('Bangers', 'fonts/Bangers-400.ttf'),
    ('Syne', 'fonts/Syne-800.ttf'),
    ('Space Grotesk', 'fonts/SpaceGrotesk-700.ttf'),
    ('Pixelated MS Sans Serif', 'fonts/PixelatedMSSansSerif-400.ttf'),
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
const _scale = 1;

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
  String label,
  int ink,
  int fill,
) {
  final text = find.text(label).first;
  final row = tester.getRect(
    find.ancestor(of: text, matching: find.byType(InkWell)).first,
  );
  final stride = tester.getSize(find.byKey(_screen)).width.round() * _scale;
  final x = (row.right - 12).toInt(), y = row.center.dy.toInt();
  final background = pixels.getUint32(4 * (y * stride + x)) >> 8;
  expect(background, fill & 0xffffff, reason: label);
  expect(tester.widget<Text>(text).style!.color, Color(ink), reason: label);
  expect(
    a.contrastRatio(ink, 0xff000000 | background),
    greaterThanOrEqualTo(4.5),
    reason: label,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadFonts();
    await loadReaderFonts();
  });
  final families = <String, OriginalStyle>{};
  for (final s in originalStyles) {
    families.putIfAbsent(s.id, () => s);
  }
  for (final s in families.values) {
    testWidgets(
      '${s.name} renders the source navigation palette and geometry',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1160, 760);
        addTearDown(tester.view.reset);
        final services = a.PlatformServices()
          ..register(
            a.Operation.read,
            (_) => a.Result.success('{"Jaspr":"${s.theme.name}","dark":false}'),
          )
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
        for (final dark in [false, true]) {
          final css = dark ? s.dark : s.light;
          if (dark) {
            await tester.tap(
              find
                  .byWidgetPredicate(
                    (w) => w is Semantics && w.properties.label == 'Dark mode',
                  )
                  .first,
            );
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull);
          final pixels = await capture(
            tester,
            '${s.id}-${dark ? "dark" : "light"}',
          );
          checkRow(
            tester,
            pixels,
            'Overview',
            css.activeInk,
            Color.alphaBlend(Color(css.active), Color(css.sidebar)).toARGB32(),
          );
          checkRow(tester, pixels, 'Installation', css.navInk, css.sidebar);
          // The sidebar and the breadcrumb now both link to Home.
          expect(find.text('Home'), findsNWidgets(2));
          final origin = tester.getTopLeft(find.text('Home').last);
          final target = s.id == 'win95'
              ? const Offset(273, 73)
              : s.id == 'ascii'
              ? const Offset(306, 88)
              : s.id.startsWith('neu')
              ? const Offset(326, 128)
              : const Offset(326, 92);
          expect(origin.dx, closeTo(target.dx, 3));
          expect(origin.dy, closeTo(target.dy, 3));
        }
      },
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    );
  }
}
