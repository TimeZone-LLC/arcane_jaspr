/// An estimate based on whitespace-separated words in plain text or Markdown.
class ReadingTimeResult {
  final int minutes;
  final int wordCount;

  const ReadingTimeResult({required this.minutes, required this.wordCount});

  String get text => '$minutes min read';

  @override
  String toString() => text;
}

/// Excludes metadata, code, images and HTML tags. Counts visible link labels.
/// As in Jaspr, an empty document has a one-minute minimum.
ReadingTimeResult calculateReadingTime(
  String content, {
  int wordsPerMinute = 200,
}) {
  if (wordsPerMinute <= 0) {
    throw ArgumentError.value(
      wordsPerMinute,
      'wordsPerMinute',
      'Expected a positive reading speed',
    );
  }
  final lines = content.replaceAll('\r\n', '\n').split('\n');
  final frontmatterEnd = lines.first.trim() == '---'
      ? lines.indexWhere((s) => s.trim() == '---', 1)
      : -1;
  String? fence;
  var count = 0;
  for (final line in lines.skip(frontmatterEnd + 1)) {
    final start = line.trimLeft();
    if (fence != null) {
      if (start.startsWith(fence) &&
          start.substring(fence.length).trim().isEmpty) {
        fence = null;
      }
      continue;
    }
    final marker = _fence.firstMatch(start);
    if (marker != null && !start.substring(marker.end).contains(marker[0]!)) {
      fence = marker[0]!;
      continue;
    }
    final words = start
        .replaceFirst(_blockPrefix, '')
        .replaceAll(_code, ' ')
        .replaceAll(_image, ' ')
        .replaceAllMapped(_link, (match) => match[1]!)
        .replaceAll(_tag, ' ')
        .replaceAll(_emphasis, '');
    count += _word.allMatches(words).length;
  }
  return ReadingTimeResult(
    minutes: count == 0 ? 1 : 1 + (count - 1) ~/ wordsPerMinute,
    wordCount: count,
  );
}

final _fence = RegExp(r'^(?:`{3,}|~{3,})');
final _blockPrefix = RegExp(r'^(?:#{1,6}|>|[-+*]|\d+\.)\s+');
final _code = RegExp(r'`+[^`]*`+');
final _image = RegExp(r'!\[[^\]]*\]\([^)]*\)');
final _link = RegExp(r'\[([^\]]+)\]\([^)]*\)');
final _tag = RegExp(r'</?[a-zA-Z][^>]*>');
final _emphasis = RegExp(r'[*_~]+');
final _word = RegExp(r'\S+');

extension ReadingTimeExtension on String {
  ReadingTimeResult get readingTime => calculateReadingTime(this);
  ReadingTimeResult readingTimeWithSpeed(int wordsPerMinute) =>
      calculateReadingTime(this, wordsPerMinute: wordsPerMinute);
}
