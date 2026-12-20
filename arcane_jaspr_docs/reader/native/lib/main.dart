import 'dart:async';

import 'package:arcane_docs/app.dart';
import 'package:arcane_docs_native/reader_fonts.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';

final readerSlots = nativeSlots()
  ..registerLayout(
    readerFrame,
    (frame, render) => CallbackShortcuts(
      bindings: {
        if (frame.picker != null)
          const SingleActivator(LogicalKeyboardKey.escape): frame.dismissPicker,
      },
      // Pointer activation can leave the reader without a focused control.
      // Keep the same stack mounted when the picker opens and closes.
      child: Focus(
        autofocus: frame.picker != null,
        skipTraversal: true,
        includeSemantics: false,
        child: Stack(
          children: [render(frame.body), ...frame.layers.map(render)],
        ),
      ),
    ),
  )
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
