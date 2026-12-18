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
        if (menu.comic || menu.brutal) {
          expect(menu.labelSize, menu.comic ? 12 : 14);
          expect(menu.labelFont, menu.font);
          expect(
            (menu.labelLineHeight + menu.labelGap + menu.height).round(),
            menu.comic ? 69 : 72,
          );
        }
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

  test(
    'grouped fields and six code positions fit the original stylesheets',
    () {
      for (final dark in [false, true]) {
        // Input width, total OTP row width and digit height measured at 1x.
        final rows = {
          'ascii': (246.5625, 173, 44),
          'minimalism': (200, 256, 36),
          'win95': (dark ? 150 : 167, 187, 32),
          'neon': (154, 264, 40),
          'shadcn': (154, 256, 36),
          'neucomic': (204, 362, 52),
          'neubrutalism': (175, 362, 52),
        };
        for (final style in [...originalStyles, ...lexiconStyles]) {
          final face = style
              .themeFor(dark)
              .preferences(dark: dark)
              .fieldFace(ButtonSize.md)!;
          final (width, row, height) = rows[style.id]!;
          expect(face.groupedWidth, width);
          expect(6 * face.digitWidth + 5 * face.digitGap, closeTo(row, .5));
          expect(face.digitHeight, height);
          if (face.comic) expect(face.digitFill(true), face.palette.muted);
          if (face.brutal) {
            expect(face.digitFill(true), face.palette.primary);
            expect(face.digitFont, 'Hack');
            expect(face.digitOffset(true), 2);
            expect(face.digitOffset(false), 0);
            expect(face.hintWeight, 500);
          }
          if (face.ascii) expect(face.digitInk(true), face.palette.primary);
        }
      }
    },
  );
}
