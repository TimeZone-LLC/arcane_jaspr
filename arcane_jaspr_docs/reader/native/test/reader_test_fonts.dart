import 'dart:convert';
import 'dart:io';

import 'package:arcane_docs_native/reader_fonts.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

final _courier = File('/System/Library/Fonts/Supplemental/Courier New.ttf');
bool get hasCourierNew => !kIsWeb && _courier.existsSync();

/// Widget tests use square placeholders unless the real font faces are loaded.
/// Keep weights and package-qualified icon families in sync with the app.
Future<void> loadReaderTestFonts() async {
  // The Flutter Chrome widget-test server does not serve the app's font
  // manifest. Browser tests use the engine's test fonts for control layout.
  if (kIsWeb) return;
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final entry in manifest) {
    final loader = FontLoader(entry['family'] as String);
    for (final face in entry['fonts'] as List) {
      loader.addFont(rootBundle.load(face['asset'] as String));
    }
    await loader.load();
  }
  // Ahem otherwise supplies some characters in Win95 code, mixing
  // baselines within one line. Exercise the same fallback as the app.
  final code = FontLoader('Courier New')
    ..addFont(
      hasCourierNew
          ? _courier.readAsBytes().then(ByteData.sublistView)
          : rootBundle.load('fonts/Hack-Regular.ttf'),
    );
  await code.load();
  await loadReaderFonts();
}
