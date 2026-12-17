import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('reading time counts words in link labels and emphasis', () {
    const sample =
        '[two words](https://example.org) **third fourth** _more words_';
    final estimate = sample.readingTimeWithSpeed(3);
    expect(estimate.wordCount, 6);
    expect(estimate.minutes, 2);
    expect(estimate.toString(), '2 min read');
  });
  test('metadata, images, code and tags are excluded while text is kept', () {
    const content =
        '---\r\ntitle: Draft notes\r\n---\r\n'
        '# Release notes\n- Good `sample code` news\n'
        '![hidden description](image.png)\n```dart\nignored\n```\n'
        '~~~md\nhidden\n~~~\n<b>Ready</b> to go\n';
    expect(content.readingTime.wordCount, 7);
    expect('--- draft ---'.readingTime.wordCount, 3);
    expect('two\twords\n\nこんにちは 世界'.readingTime.wordCount, 4);
  });
  test('minute boundaries, minimum and invalid speed', () {
    expect(''.readingTime.wordCount, 0);
    expect(''.readingTime.text, '1 min read');
    expect(('word ' * 200).readingTime.minutes, 1);
    expect(('word ' * 201).readingTime.minutes, 2);
    for (final speed in [-1, 0]) {
      expect(() => 'Hello'.readingTimeWithSpeed(speed), throwsArgumentError);
    }
  });
  test('integer extensions keep the original duration units', () {
    expect(150.ms, const Duration(milliseconds: 150));
    expect(2.seconds, const Duration(seconds: 2));
    expect((-3).ms.inMicroseconds, -3000);
  });
}
