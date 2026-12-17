import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('decode timing counts graphemes and retains whitespace', () {
    const text = MinimalismText(
      '👨‍👩‍👧‍👦 e\u0301',
      delay: Duration(milliseconds: 50),
    );
    final letters = text.letters;
    expect(letters.map((l) => l.text), ['👨‍👩‍👧‍👦', ' ', 'e\u0301']);
    expect(letters.map((l) => l.start.inMilliseconds), [50, 380, 710]);
    expect(
      letters.last.start + letters.last.duration,
      const Duration(milliseconds: 950),
    );
    expect(letters.first.glyph(0), '+');
    expect(letters.first.glyph(1), '=');
    expect(letters[1].glyph(2), ' ');
    expect(const MinimalismText('').animated, isFalse);
    expect(
      const MinimalismText('A', motion: MinimalismTextMotion.none).animated,
      isFalse,
    );
  });
  test('typewriter clamps negative delay and handles a single character', () {
    const text = MinimalismText(
      '🌱',
      motion: MinimalismTextMotion.typewriter,
      delay: Duration(seconds: -1),
    );
    expect(text.letters.single.start, Duration.zero);
    expect(text.letters.single.duration, const Duration(milliseconds: 1));
    expect(
      const MinimalismText('A', duration: Duration.zero).animated,
      isFalse,
    );
  });
  test('empty orbit uses four decorative points and three speeds', () {
    const orbit = MinimalismOrbit();
    expect(orbit.count, 4);
    expect(orbit.phase(1), 125);
    expect(List.generate(4, orbit.inset), [18, 29, 40, 18]);
    expect(List.generate(4, (i) => orbit.period(i).inSeconds), [
      120,
      144,
      168,
      120,
    ]);
    const reveal = MinimalismReveal(
      child: Text('Hi'),
      delay: Duration(seconds: -1),
      duration: Duration(minutes: 3),
    );
    expect(reveal.start, Duration.zero);
    expect(reveal.span, const Duration(minutes: 1));
  });
}
