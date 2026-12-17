import 'package:arcane_docs_web/screen.dart';
import 'package:jaspr_test/server_test.dart';

void main() {
  testServer('server renders the article before hydration', (tester) async {
    tester.pumpComponent(const Screen());
    final html = (await tester.request('/')).body;
    expect(html, contains('Introduction'));
    expect(html, contains('Primary Import'));
    expect(html, contains('package:arcane_jaspr/arcane_jaspr.dart'));
    expect(html, contains('Browse docs'));
  });
}
