import 'dart:convert';

import 'package:arcane_docs_native/reader_fonts.dart';
import 'package:flutter/services.dart';

/// Widget tests use square placeholders unless the real font faces are loaded.
/// Keep weights and package-qualified icon families in sync with the app.
Future<void> loadReaderTestFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final entry in manifest) {
    final loader = FontLoader(entry['family'] as String);
    for (final face in entry['fonts'] as List) {
      loader.addFont(rootBundle.load(face['asset'] as String));
    }
    await loader.load();
  }
  await loadReaderFonts();
}
