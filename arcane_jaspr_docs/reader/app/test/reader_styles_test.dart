import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('each book resolves its own fonts, prose width and foreground', () {
    const sample = Text.body('Loading workspace');
    expect(originalStyles, hasLength(33));
    expect(lexiconStyles, hasLength(21));
    for (final style in [...originalStyles, ...lexiconStyles]) {
      for (final dark in [false, true]) {
        final theme = style.themeFor(dark).preferences(dark: dark);
        final chrome = dark ? style.dark : style.light;
        final name = '${theme.name} dark=$dark';
        expect(originalChrome(theme), same(chrome), reason: name);
        expect(theme.font, chrome.bodyFont, reason: name);
        expect(theme.fonts?.heading, chrome.headingFont, reason: name);
        expect(theme.fonts?.mono, chrome.codeFont, reason: name);
        if (style.id == 'win95') {
          expect(sample.resolve(theme).color?.value, chrome.tokens.foreground);
          expect(chrome.proseWidth, closeTo(dark ? 909.48 : 850.84, .01));
        } else if (style.site == 'Jaspr' && style.id != 'ascii') {
          expect(chrome.proseWidth, closeTo(606.32, .01));
        }
      }
    }
  });

  test('navigation icons come from page metadata', () {
    String? icon(String id) => book.pages.firstWhere((p) => p.id == id).icon;
    expect(icon('lexicon/guide/basics/installation'), 'download');
    expect(icon('lexicon/features/typography'), 'type');
    expect(icon('lexicon/reference/theming'), 'sliders');
    expect(icon('lexicon'), isNull);
    expect(icon('jaspr'), isNull);
  });
}
