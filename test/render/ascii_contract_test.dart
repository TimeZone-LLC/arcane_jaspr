import 'package:arcane_jaspr/arcane_jaspr.dart';
import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart';
import 'package:jaspr_test/server_test.dart';

import 'component_cases.dart';

void main() {
  for (final (name, widget) in [...componentCases(), ...formFieldCases()]) {
    testServer('Ascii renders $name', (tester) async {
      tester.pumpComponent(
        ArcaneThemeProvider(stylesheet: const AsciiStylesheet(), child: widget),
      );
      final response = await tester.request('/');
      expect(response.statusCode, 200, reason: response.body);
      expect(response.body, isNotEmpty);
      expect(
        response.body,
        isNot(contains(RegExp('<svg|<canvas|font-family: .lucide'))),
      );
    });
  }

  testServer('Slider thumbs expose displayed units for both limits', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneThemeProvider(
        stylesheet: AsciiStylesheet(),
        child: ArcaneSlider.range(
          label: 'Delay',
          minValue: 2.5,
          maxValue: 10,
          valuePrefix: '+',
          valueSuffix: ' ms',
          valueDecimals: 1,
        ),
      ),
    );
    final body = (await tester.request('/')).body;
    expect(body, contains('aria-valuetext="+2.5 ms"'));
    expect(body, contains('aria-valuetext="+10.0 ms"'));
  });

  testServer('Ascii substitutes font and inline SVG icons together', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneThemeProvider(
        stylesheet: const AsciiStylesheet(),
        child: Column(
          children: [
            ArcaneIcon.house(),
            ArcaneIcon.customSvg(viewBox: '0 0 10 10', paths: const ['M0 0h1']),
          ],
        ),
      ),
    );
    final body = (await tester.request('/')).body;
    expect(body, isNot(contains('<svg')));
    expect('arcane-icon-text'.allMatches(body), hasLength(2));
  });
}
