import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/alert_face.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  const info = ArcaneAlert.info(title: 'Heads up', message: 'Preview');
  const success = ArcaneAlert.success(
    title: 'Published',
    message: 'Preview',
    variant: AlertStyle.accent,
  );
  test('original alert geometry follows each stylesheet in both books', () {
    const heights = {
      'ascii': (102.4, 102.4),
      'shadcn': (68.0, 70.0),
      'minimalism': (68.0, 70.0),
      'neon': (87.2, 87.2),
      'neucomic': (81.86, 81.86),
      'neubrutalism': (82.6, 82.6),
      'win95': (80.0, 80.0),
    };
    double height(AlertFace f) =>
        2 * (f.y + f.stroke) +
        f.titleSize * f.titleHeight +
        f.titleGap +
        f.bodySize * f.bodyHeight;
    for (final style in [...originalStyles, ...lexiconStyles]) {
      for (final dark in [false, true]) {
        final theme = style.themeFor(dark).preferences(dark: dark);
        final plain = AlertFace.resolve(theme, info)!;
        final accent = AlertFace.resolve(theme, success)!;
        final (normalHeight, accentHeight) = heights[style.id]!;
        expect(height(plain), closeTo(normalHeight, .001), reason: style.id);
        expect(height(accent), closeTo(accentHeight, .001), reason: style.id);
        expect(plain.p, same((dark ? style.dark : style.light).tokens));
        expect(accent.tone, plain.p.success);
        if (plain.simple) {
          expect(plain.border, plain.p.border);
          expect(accent.border, plain.p.success);
          expect(accent.stroke, 2);
        }
        if (plain.ascii) expect(accent.titleInk, plain.p.success);
        if (plain.classic) expect(plain.glyph, isA<SizedBox>());
        if (plain.neon) expect(accent.symbol, 'ok');
        expect(
          AlertFace.resolve(theme.preferences(highContrast: true), info),
          isNull,
        );
      }
    }
  });
}
