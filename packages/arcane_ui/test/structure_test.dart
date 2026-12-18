import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('loading cycles preserve the stylesheet opacity range and timing', () {
    const placeholder = ArcaneSkeleton();
    for (final (id, low, high, ms, steps) in [
      (ButtonStyleId.ascii, .4, 1.0, 950, 4),
      (ButtonStyleId.shadcn, 1.0, .5, 1000, 0),
      (ButtonStyleId.minimalism, .45, .9, 900, 0),
      (ButtonStyleId.neubrutalism, .55, .85, 700, 0),
    ]) {
      final theme = ArcaneTheme(
        id.name,
        columns: ArcaneTheme.grid,
        controls: ControlConfig(buttonStyle: id),
      );
      expect(placeholder.pulse(theme), (
        start: low,
        end: high,
        milliseconds: ms,
        steps: steps,
      ));
      expect(placeholder.pulse(theme.preferences(reduceMotion: true)), isNull);
      expect(const ArcaneSkeleton(animate: false).pulse(theme), isNull);
    }
    for (final id in [
      ButtonStyleId.neon,
      ButtonStyleId.win95,
      ButtonStyleId.neucomic,
    ]) {
      final theme = ArcaneTheme(
        id.name,
        columns: ArcaneTheme.grid,
        controls: ControlConfig(buttonStyle: id),
      );
      expect(placeholder.pulse(theme), isNull);
      expect(placeholder.restingOpacity(theme), 1);
    }
  });

  test('Minimalism and Shadcn skeletons use the palette accent', () {
    const seed = ThemeSeed(primary: 0xff101014, accent: 0xffe3e1dc);
    for (final id in [ButtonStyleId.minimalism, ButtonStyleId.shadcn]) {
      final theme = ArcaneTheme(
        id.name,
        columns: ArcaneTheme.grid,
        colors: Palette.fromSeed(seed),
        controls: ControlConfig(buttonStyle: id),
      );
      expect(const ArcaneSkeleton().surface(theme), seed.accent);
    }
  });

  test(
    'loading placeholders have bounded geometry and allow fractional lines',
    () {
      const portrait = ArcaneSkeleton.circle(height: 48);
      expect(portrait.fixedWidth, 48);
      expect(portrait.radius(ArcaneTheme.shadcn), 24);
      expect(
        const ArcaneSkeleton(shape: SkeletonShape.circle, width: 24).extent,
        24,
      );
      expect(const ArcaneSkeleton().extent, 20);
      expect(const ArcaneSkeleton.line().extent, 16);
      expect(const ArcaneSkeleton.line(widthFactor: .75).fixedWidth, isNull);
      expect(
        () => ArcaneSkeleton(width: 12, widthFactor: .7),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => ArcaneSkeleton.line(widthFactor: 1.1),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () =>
            ArcaneSkeleton(shape: SkeletonShape.circle, width: 20, height: 24),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => ArcaneSkeletonText(lineHeight: 0),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => ArcaneSkeletonCard(lines: -1),
        throwsA(isA<AssertionError>()),
      );
    },
  );
  test('separator variants preserve labels and orientation', () {
    expect(const ArcaneSeparator.dashed().dashed, isTrue);
    expect(const ArcaneSeparator.subtle().semantics, isNull);
    expect(const ArcaneSeparator.bold().thickness, 2);
    expect(
      const ArcaneSeparator.withLabel(label: '  Reviews ').semantics,
      'Reviews',
    );
    expect(
      ArcaneSeparator.withIcon(icon: ArcaneIcon.calendarDays()).semantics,
      'calendar days',
    );
    expect(
      const ArcaneSeparator.vertical(decorative: false).semantics,
      'Vertical separator',
    );
    expect(
      const ArcaneSeparator.subtle(color: Color(0xff345678))
          .stroke(Palette.dark),
      0xff345678,
    );
    expect(
      () => ArcaneSeparator.vertical(height: -1),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => ArcaneSeparator.dashed(margin: -1),
      throwsA(isA<AssertionError>()),
    );
  });
}
