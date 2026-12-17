import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('field colors follow each book, palette and appearance', () {
    for (final style in [...originalStyles, ...lexiconStyles]) {
      for (final dark in [false, true]) {
        final theme = style.themeFor(dark).preferences(dark: dark);
        final p = (dark ? style.dark : style.light).tokens;
        final input = theme.fieldFace(ButtonSize.md)!;
        final area = theme.fieldFace(ButtonSize.md, multiline: true)!;
        final menu = theme.fieldFace(ButtonSize.md, select: true)!;
        for (final field in [input, area, menu]) {
          expect(field.style.name, style.id);
          expect(field.palette, same(p));
          expect(field.ink, p.foreground);
          expect(field.ring >>> 24, 255, reason: theme.name);
          expect(field.labelGap, greaterThan(0));
          expect(field.lineHeight, greaterThanOrEqualTo(field.fontSize));
        }
        expect(area.height, 0, reason: 'Text areas size from rows');
        expect(menu.height, greaterThanOrEqualTo(36));
        expect(input.height, greaterThanOrEqualTo(input.lineHeight));
        expect(
          theme.preferences(highContrast: true).fieldFace(ButtonSize.md),
          isNull,
        );
      }
    }
  });

  test('the original control dimensions are independent of button targets', () {
    const heights = {
      'ascii': 51.2,
      'minimalism': 36.0,
      'win95': 27.6,
      'shadcn': 36.0,
      'neon': 40.0,
      'neucomic': 46.0,
      'neubrutalism': 46.0,
    };
    for (final entry in heights.entries) {
      final theme = originalStyles.firstWhere((s) => s.id == entry.key).theme;
      final input = theme.fieldFace(ButtonSize.md)!;
      expect(input.height, closeTo(entry.value, .001), reason: theme.name);
      expect(theme.fieldFace(ButtonSize.sm)!.height, lessThan(input.height));
      expect(theme.fieldFace(ButtonSize.lg)!.height, greaterThan(input.height));
    }
  });
}
