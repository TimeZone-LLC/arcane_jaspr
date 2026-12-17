import 'dart:math' as math;

import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/label_face.dart';
import 'package:test/test.dart';

void main() {
  const online = ArcaneStatusBadge.success('Online');
  const keys = ArcaneKbd.combo(['Cmd', 'K']);

  test(
    'stylesheet badges and shortcuts match the original logical heights',
    () {
      const heights = {
        'ascii': (22.4, 22.4),
        'minimalism': (22.0, 20.0),
        'shadcn': (22.0, 20.0),
        'win95': (28.8, 33.92),
        'neon': (27.6, 25.68),
        'neucomic': (24.8, 21.0),
        'neubrutalism': (32.4, 23.0),
      };
      double height(LabelFace f) =>
          math.max(f.minHeight, f.size * f.lineHeight + 2 * (f.y + f.stroke));
      for (final style in [...originalStyles, ...lexiconStyles]) {
        for (final dark in [false, true]) {
          final t = style.themeFor(dark).preferences(dark: dark);
          final badge = LabelFace.badge(t, online)!;
          final key = LabelFace.keycap(t, keys)!;
          final expected = heights[style.id]!;
          expect(height(badge), closeTo(expected.$1, .001), reason: t.name);
          expect(height(key), closeTo(expected.$2, .001), reason: t.name);
          expect(key.palette, same((dark ? style.dark : style.light).tokens));
          expect(badge.palette, same(key.palette));
          if (style.id == 'ascii') {
            expect(badge.symbol, '[+]');
            expect(badge.ink, badge.palette.success);
            expect(
              LabelFace.badge(
                t,
                const ArcaneStatusBadge.warning('Review'),
              )!.symbol,
              '[!]',
            );
            expect(key.bracketed, isTrue);
            expect(key.mark, badge.palette.secondaryForeground);
          }
          if (style.id == 'neubrutalism') {
            expect(badge.dotStroke, 2);
            expect(badge.shadow, dark ? 2 : 3);
            expect(key.shadow, dark ? 3 : 5);
          }
          final contrast = t.preferences(highContrast: true);
          expect(LabelFace.keycap(contrast, keys), isNull);
          expect(LabelFace.badge(contrast, online), isNull);
        }
      }
    },
  );
}
