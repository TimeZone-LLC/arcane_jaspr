import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/server_test.dart';

void main() {
  testServer('input and select labels opt into per-field metrics', (
    tester,
  ) async {
    const metrics = (size: 15.0, lineHeight: 24.0, gap: 7.5);
    final theme = a.ArcaneTheme(
      'shadcn',
      columns: a.ArcaneTheme.grid,
      colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
      controls: const a.ControlConfig(buttonStyle: a.ButtonStyleId.shadcn),
    );
    tester.pumpComponent(
      ArcaneApp(
        child: a.Theme(
          data: theme,
          child: const a.Collection(
            children: [
              a.TextInput(label: 'Email', labelMetrics: metrics),
              a.ArcaneSelect(
                label: 'Plan',
                labelMetrics: metrics,
                options: [a.ArcaneSelectOption(label: 'Basic', value: 'Basic')],
              ),
              a.TextInput(label: 'Name'),
            ],
          ),
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    final labels = RegExp(r'<label\b[^>]*>')
        .allMatches(html)
        .map((match) => match[0]!.replaceAll(' ', ''))
        .toList();
    expect(labels, hasLength(3));
    for (final label in labels.take(2)) {
      expect(label, contains('font-size:0.9375rem'));
      expect(label, contains('line-height:1.6'));
    }
    expect(labels.last, contains('font-size:0.875rem'));
    expect(RegExp(r'gap:\s*7\.5px').allMatches(html), hasLength(2));
  });
}
