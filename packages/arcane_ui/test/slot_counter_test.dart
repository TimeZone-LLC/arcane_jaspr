import 'dart:math';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test(
    'presets have deterministic initial values, units and signed padding',
    () {
      const latency = ArcaneSlotCounter.latency(
        label: 'Request',
        autoStart: false,
      );
      expect(latency.description(latency.initial), 'Request 5ms');
      expect(latency.spinDurationMs, 1200);
      expect(latency.playing, isFalse);
      const price = ArcaneSlotCounter.currency(currencySymbol: '€');
      expect(price.description(12), '€12');
      expect(price.maxValue, 10000);
      const percent = ArcaneSlotCounter.percentage();
      expect(percent.description(100), '100%');
      const fixed = ArcaneSlotCounter(fixedValue: -4, minDigits: 3);
      expect(fixed.format(fixed.initial), '-004');
      final model = SlotCounterMotion(fixed);
      expect(model.advance(fixed, const Duration(days: 1)), isFalse);
      expect(model.settled, -4);
    },
  );

  test('the clock emits one settled value per spin and bounds catch-up', () {
    final changes = <int>[];
    final counter = ArcaneSlotCounter(
      minValue: 40,
      maxValue: 60,
      basePauseSeconds: 1,
      randomPauseSeconds: 0,
      spinDurationMs: 150,
      spinIntervalMs: 50,
      onValueChange: changes.add,
    );
    final model = SlotCounterMotion(counter, random: Random(42));
    expect(model.delay.inMilliseconds, 1050);
    expect(model.advance(counter, const Duration(seconds: 1)), isFalse);
    expect(model.delay.inMilliseconds, 50);
    for (var i = 0; i < 2; i++) {
      model.advance(counter, const Duration(milliseconds: 50));
      expect(model.value, inInclusiveRange(40, 60));
      expect(changes, isEmpty);
      expect(model.settled, 40);
    }
    model.advance(counter, const Duration(milliseconds: 50));
    expect(changes, [model.settled]);
    model.advance(counter, const Duration(hours: 1));
    expect(changes, hasLength(2));
    expect(model.delay.inMilliseconds, 1050);
  });

  test('invalid timing and inverted ranges are rejected', () {
    expect(
      () => ArcaneSlotCounter(spinIntervalMs: 0),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => ArcaneSlotCounter(minValue: 20, maxValue: 5),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => ArcaneSlotCounter(randomPauseSeconds: -1),
      throwsA(isA<AssertionError>()),
    );
  });
}
