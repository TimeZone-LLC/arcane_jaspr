import 'dart:async';

import 'package:arcane_docs/app.dart';
import 'package:arcane_docs_native/reader_fonts.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/widgets.dart';

final readerSlots = nativeSlots()
  ..registerLayout(
    readerPaging,
    (links, render) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [for (final link in links) Expanded(child: render(link))],
      ),
    ),
  );

void main() {
  // Let preferences and layout start while the bundled font aliases load.
  // A restored stylesheet may already need those faces on its first frame.
  final binding = WidgetsFlutterBinding.ensureInitialized()..deferFirstFrame();
  unawaited(loadReaderFonts().whenComplete(binding.allowFirstFrame));
  runApp(
    ArcaneApp(
      restorationScopeId: 'docs',
      services: nativeServices(),
      slots: readerSlots,
      child: const DocsApp(),
    ),
  );
}
