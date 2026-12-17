import 'package:arcane_docs/app.dart';
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr/jaspr.dart';

@client
class Screen extends StatelessComponent {
  const Screen({super.key});
  @override
  Component build(BuildContext context) =>
      ArcaneApp(services: webServices(), child: const DocsApp());
}
