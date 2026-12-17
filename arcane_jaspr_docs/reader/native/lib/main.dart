import 'dart:async';

import 'package:arcane_docs/app.dart';
import 'package:arcane_docs_native/reader_fonts.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(loadReaderFonts());
  runApp(
    ArcaneApp(
      restorationScopeId: 'docs',
      services: nativeServices(),
      child: const DocsApp(),
    ),
  );
}
