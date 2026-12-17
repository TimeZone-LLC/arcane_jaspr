import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/meter_face.dart';
import 'package:test/test.dart';

void main() {
  test(
    'ASCII progress preserves all sixteen cells, including partial blocks',
    () {
      expect(MeterFace.blocks(0), '[░░░░░░░░░░░░░░░░]');
      expect(MeterFace.blocks(.4), '[██████▍░░░░░░░░░]');
      expect(MeterFace.blocks(1), '[████████████████]');
    },
  );
  test('meter dimensions and motion follow both books and appearances', () {
    const expected = {
      'ascii': (44, 16, 40, 1000),
      'minimalism': (24, 6, 16, 800),
      'shadcn': (24, 6, 16, 750),
      'win95': (36, 4, 21, 4650),
      'neon': (36, 10, 20, 750),
      'neucomic': (40, 4, 26, 750),
      'neubrutalism': (36, 10, 20, 750),
    };
    double volume = 42;
    final control = ArcaneSlider(
      label: 'Volume',
      value: volume,
      onChanged: (next) => volume = next,
    );
    for (final style in [...originalStyles, ...lexiconStyles]) {
      for (final dark in [false, true]) {
        final theme = style.themeFor(dark).preferences(dark: dark);
        final face = MeterFace.slider(theme, control)!;
        expect((
          face.sliderHeight,
          face.trackHeight,
          face.thumbHeight,
          face.interval,
        ), expected[style.id]);
        expect(face.p, same((dark ? style.dark : style.light).tokens));
        final layout = face.sliderLayout(control) as Collection;
        final track = layout.children.last as SliderTrack;
        track.slider.change(73);
        expect(volume, 73);
        volume = 42;
        expect(
          MeterFace.resolve(theme.preferences(highContrast: true)),
          isNull,
        );
        expect(
          MeterFace.slider(
            theme,
            const ArcaneSlider.range(minValue: 20, maxValue: 60),
          ),
          isNull,
        );
        expect(
          MeterFace.slider(
            theme,
            const ArcaneSlider(value: 20, showSteps: true),
          ),
          isNull,
        );
      }
    }
  });
}
