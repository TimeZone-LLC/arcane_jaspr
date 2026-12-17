import 'package:jaspr/client.dart';
import 'package:arcane_docs_web/main.client.options.dart';

void main() {
  Jaspr.initializeApp(options: defaultClientOptions);
  runApp(const ClientApp());
}
