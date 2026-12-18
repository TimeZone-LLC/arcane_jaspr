import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (link, expected) in [
    ('/docs/guide?view=compact#example', '/docs/guide?view=compact#example'),
    ('https://example.org/guide', '/'),
  ]) {
    testWidgets('Arcane handles the launch link $link once', (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = link;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      late a.RouteHistory history;
      await tester.pumpWidget(
        ArcaneApp(
          restorationScopeId: 'reader',
          child: a.Builder(
            builder: (context) {
              history = a.Routes.of(context)!;
              return a.Text(history.location.toString());
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final route = find.text(expected);
      expect(route, findsOneWidget);
      final host = tester.element(route);
      expect(ModalRoute.of(host)!.settings.name, Navigator.defaultRouteName);
      expect(Navigator.of(host).canPop(), isFalse);
      if (expected != '/') {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(history.location.toString(), '/');
      }
    });
  }
}
