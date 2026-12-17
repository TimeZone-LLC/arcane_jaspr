import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('specification updates keep the original styling and key', () {
    const spec = ArcaneSpecRow(
      label: 'Storage',
      value: '8 GB',
      labelColor: Color(0xff112233),
      fontSize: 15,
      key: ValueKey('size'),
    );
    final copy = spec.copyWith(
      value: '16 GB',
      highlight: true,
      valueColor: const Color(0xff334455),
    );
    expect(copy.key, spec.key);
    expect(copy.label, spec.label);
    expect(copy.labelColor, spec.labelColor);
    expect(copy.fontSize, spec.fontSize);
    expect(copy.value, '16 GB');
    expect(copy.highlight, isTrue);
    expect(copy.valueColor, const Color(0xff334455));
    expect(spec.highlight, isFalse);
    expect(spec.value, '8 GB');
    expect(
      () => ArcaneSpecRow(label: 'Size', value: '1', fontSize: 0),
      throwsA(isA<AssertionError>()),
    );
  });

  test('rows preserve measurements and reject invalid dimensions', () {
    const counter = ArcaneSlotCounter(fixedValue: 12);
    const card = ArcaneSlotCounterCard(counter: counter);
    const row = ArcaneSlotCounterRow(counters: [counter, counter]);
    expect(row.counters, [counter, counter]);
    expect(row.wrap, isTrue);
    expect(row.gap, 32);
    expect(row.justifyContent, WrapAlignment.center);
    expect(card.padding, 16);
    expect(card.showBorder || card.showBackground, isFalse);
    for (final size in [-1.0, double.infinity, double.nan]) {
      expect(
        () => ArcaneSlotCounterRow(counters: const [], gap: size),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => ArcaneSlotCounterCard(counter: counter, padding: size),
        throwsA(isA<AssertionError>()),
      );
    }
  });
}
