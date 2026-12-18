import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:test/test.dart';

Iterable<Text> runs(
  String source,
  String language,
  OriginalChrome style, {
  bool lexicon = true,
}) => highlightArticleCode(
  source,
  language,
  style,
  lexicon: lexicon,
).children.cast<Text>();

void main() {
  test('installation YAML follows all Lexicon palettes in both modes', () {
    const yaml = 'dependencies:\n  jaspr: ^0.23.5\n  path: ../arcane_lexicon';
    for (final preset in lexiconStyles) {
      for (final style in [preset.light, preset.dark]) {
        final lines = runs(yaml, 'yaml', style);
        expect(lines.map((t) => t.data).join(), yaml);
        expect(
          lines.first.style!.color!.value,
          style.id == 'neon' ? style.string : style.codeInk,
        );
        for (final scalar in ['^0.23.5', '../arcane_lexicon']) {
          final text = lines.singleWhere((t) => t.data == scalar);
          expect(text.style!.color!.value, style.string);
          expect(
            text.style!.fontWeight,
            style.id == 'neubrutalism' ? FontWeight.w600 : null,
          );
        }
      }
    }
  });

  test(
    'Jaspr YAML keys retain their own palette and comments do not eat URLs',
    () {
      final style = originalStyles.firstWhere((s) => s.id == 'ascii').light;
      const source = 'url: https://example.org/a#anchor # comment';
      final tokens = runs(source, 'yml', style, lexicon: false);
      expect(tokens.first.data, 'url:');
      expect(tokens.first.style!.color!.value, 0xff0a3069);
      expect(tokens.elementAt(2).data, 'https://example.org/a#anchor');
      expect(tokens.elementAt(2).style!.color!.value, style.string);
      expect(tokens.last.style!.color!.value, style.comment);
    },
  );

  test('JSON5, shell, JavaScript, CSS and markup retain language boundaries', () {
    final style = lexiconStyles.firstWhere((s) => s.id == 'shadcn').light;
    TextStyle token(String lang, String source, String value) {
      final parts = runs(source, lang, style);
      expect(parts.map((t) => t.data).join(), source);
      return parts.singleWhere((t) => t.data == value).style!;
    }

    const json =
        '{"url":"https://example.org", "order": 42, // fallback\n"hidden":false}';
    expect(
      token('json5', json, '"https://example.org"').color!.value,
      style.string,
    );
    expect(token('json5', json, '42').color!.value, style.number);
    expect(token('json5', json, 'false').color!.value, style.keyword);
    expect(token('json5', json, '// fallback').fontStyle, FontStyle.italic);
    expect(
      token('bash', 'cd docs && jaspr serve', 'cd').color!.value,
      0xff22863a,
    );
    expect(
      token(
        'javascript',
        r'console.log(`Hello, ${name}!`);',
        r'`Hello, ${name}!`',
      ).color!.value,
      style.string,
    );
    expect(
      token('css', '.demo { color: var(--primary); }', 'var').color!.value,
      0xff22863a,
    );
    expect(
      token('markdown', '<Card title="Example" />', '"Example"').color!.value,
      style.string,
    );
    expect(
      token('dart', '@override Widget build()', 'build').color!.value,
      0xff6f42c1,
    );
  });

  test(
    'all generated article fences preserve literal text and indentation',
    () {
      final languages = <String>{};
      for (final page in book.pages) {
        final lexicon = page.id.startsWith('lexicon');
        final style = (lexicon ? lexiconStyles : originalStyles).first.dark;
        for (final node in articleNodes(
          page,
        ).whereType<md.Element>().where((n) => n.tag == 'pre')) {
          final code = node.children!.whereType<md.Element>().first;
          final language =
              code.attributes['class']?.replaceFirst('language-', '') ?? '';
          languages.add(language);
          final parts = runs(
            node.textContent,
            language,
            style,
            lexicon: lexicon,
          );
          expect(
            parts.map((t) => t.data).join(),
            node.textContent,
            reason: page.id,
          );
          expect(
            parts.every(
              (t) =>
                  t.role == TextRole.code && t.whiteSpace == WhiteSpace.preWrap,
            ),
            isTrue,
          );
          if (language == 'text' || language.isEmpty) {
            expect(parts, hasLength(1));
          }
        }
      }
      expect(
        languages,
        containsAll([
          'dart',
          'yaml',
          'json5',
          'html',
          'javascript',
          'bash',
          'css',
          'markdown',
        ]),
      );
    },
  );
}
