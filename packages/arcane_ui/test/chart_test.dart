import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  final context = BuildContext(
    (_) => null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );

  List<ProgressBar> bars(List<num> data, {Color? color}) {
    final chart = ArcaneChart(
      color: color,
      points: [
        for (final (i, value) in data.indexed)
          ArcaneChartPoint(label: 'Day $i', value: value),
      ],
    );
    final view = chart.build(context) as Collection;
    return view.children.whereType<ProgressBar>().toList();
  }

  test('positive chart values scale to the peak and honor explicit colors', () {
    final result = bars([
      -.4,
      0,
      .1,
      .4,
      double.nan,
      double.infinity,
    ], color: const Color(0x80123456));
    expect(result.map((b) => b.value), [0, 0, .25, 1, 0, 0]);
    expect(result.map((b) => b.indicatorColor), everyElement(0x80123456));
    expect(result[2].label, 'Day 2');
    expect(bars([-3, 0]).map((b) => b.value), [0, 0]);
    expect(bars([1]).single.indicatorColor, isNull);
    expect(bars([]), isEmpty);
  });

  test('text area bounds are finite, nonnegative and ordered', () {
    expect(() => TextArea(minWidth: -1), throwsA(isA<AssertionError>()));
    expect(() => TextArea(maxWidth: 0), throwsA(isA<AssertionError>()));
    expect(
      () => TextArea(minHeight: 120, maxHeight: 80),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => TextArea(maxHeight: double.infinity),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => TextArea(minHeight: double.nan),
      throwsA(isA<AssertionError>()),
    );
    expect(const TextArea(minWidth: 0, maxWidth: 180).maxWidth, 180);
  });

  test(
    'explicit control identifiers also drive the enclosing field labels',
    () {
      for (final (input, id) in const <(Widget, String)>[
        (TextInput(id: 'name'), 'name'),
        (TextArea(id: 'memo'), 'memo'),
        (ArcaneSelect(id: 'menu', options: []), 'menu'),
      ]) {
        final scope = ArcaneFormField(
          controlId: 'fallback',
          children: [
            const ArcaneFieldLabel('Field'),
            ArcaneFieldContent(children: [input]),
            const ArcaneFieldDescription('Help'),
          ],
        ).scope('generated');
        expect(scope.controlId, id);
        expect(scope.describedByIds, ['$id-description']);
      }
    },
  );
}
