import 'package:arcane_docs/app.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ArcaneApp(
      restorationScopeId: 'docs',
      services: nativeServices(),
      child: const DocsApp(),
    ),
  );
}
