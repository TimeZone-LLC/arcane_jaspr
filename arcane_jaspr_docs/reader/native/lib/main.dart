import 'dart:async';

import 'package:arcane_docs/app.dart';
import 'package:arcane_docs_native/reader_fonts.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/widgets.dart';

void main() {
  // Let preferences and layout start while the bundled font aliases load.
  // A restored stylesheet may already need those faces on its first frame.
  final binding = WidgetsFlutterBinding.ensureInitialized()..deferFirstFrame();
  unawaited(loadReaderFonts().whenComplete(binding.allowFirstFrame));
  runApp(
    ArcaneApp(
      restorationScopeId: 'docs',
      services: nativeServices(),
      child: const DocsApp(),
    ),
  );
}
