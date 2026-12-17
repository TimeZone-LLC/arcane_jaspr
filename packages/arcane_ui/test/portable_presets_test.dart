import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('password validation preserves rule order, bounds and descriptions', () {
    const policy = PasswordPolicy.strong;
    expect(
      policy.description,
      'At least 8 characters, one uppercase letter, one lowercase letter, one number, one special character',
    );
    expect(PasswordPolicy.weak.description, 'At least 6 characters');
    expect(
      PasswordPolicy.medium.description,
      'At least 8 characters, one uppercase letter, one number',
    );
    expect(policy.validate('a'), contains('at least 8 characters'));
    expect(policy.validate('a' * 129), contains('no more than 128'));
    expect(policy.validate('abcdefgh'), contains('uppercase'));
    expect(policy.validate('ABCDEFGH'), contains('lowercase'));
    expect(policy.validate('Aaabcdef'), contains('number'));
    expect(policy.validate('Aa12345_'), contains('special'));
    expect(policy.isValid('Aa12345!'), isTrue);
    expect(PasswordPolicy.medium.isValid('A1234567'), isTrue);
    expect(PasswordPolicy.weak.isValid('👍👍👍'), isTrue);
    const short = PasswordPolicy(
      minLength: 1,
      maxLength: 2,
      requireNumber: true,
    );
    expect(short.validate('12'), isNull);
    expect(short.validate('123'), contains('no more than 2'));
  });

  test(
    'all named palettes preserve family controls and pass the theme contract',
    () {
      final themes = [
        for (final value in ShadcnTheme.values) value.resolve(),
        for (final value in NeonTheme.values) value.resolve(),
        for (final value in Win95Theme.values) value.resolve(),
        for (final value in NeubrutalismTheme.values)
          for (final variant in NeubrutalismVariant.values)
            value.resolve(variant: variant),
      ];
      expect(validateThemes(themes), isEmpty);
      for (final value in ShadcnTheme.values) {
        final theme = value.resolve();
        expect(theme.colors.accent, value.lightPrimary);
        expect(theme.preferences(dark: true).colors.accent, value.darkPrimary);
      }
      expect(
        Win95Theme.rainyDay.resolve().colors.accent,
        Win95Theme.rainyDay.accent,
      );
      final comic = NeubrutalismTheme.red.resolve(
        variant: NeubrutalismVariant.neuComic,
      );
      expect(comic.surfaceStyle, ArcaneTheme.neuComic.surfaceStyle);
      expect(comic.colors.accent, 0xffd42d38);
      expect(comic.darkColors.accent, 0xffb85c50);
      for (final theme in themes) {
        for (final active in [theme, theme.preferences(dark: true)]) {
          for (final color in ArcaneColor.values) {
            expect(
              color.resolve(active).alpha,
              color == ArcaneColor.transparent ? 0 : 255,
            );
          }
          expect(
            ArcaneColor.foreground.resolve(active).value,
            active.colors.ink,
          );
          expect(
            ArcaneColor.accent.resolve(active).value,
            active.colors.roles!.accent,
          );
          expect(
            ArcaneColor.primary.resolve(active).value,
            active.colors.accent,
          );
          expect(
            BorderColor.subtle.resolve(active).value,
            active.colors.roles!.input,
          );
          expect(
            ArcaneColor.error.resolve(active),
            ArcaneColor.destructive.resolve(active),
          );
        }
      }
    },
  );

  test('color channels, opacity, palette roles and contrast are portable', () {
    expect(Colors.cyan500.hex, '#06b6d4');
    expect(Colors.red.withAlpha(10).hex, '#ef44440a');
    expect(Opacity.half.apply(Colors.white.withAlpha(128)).alpha, 64);
    expect(ArcaneColor.brandGithub.resolve(ArcaneTheme.shadcn).hex, '#24292e');
    expect(Colors.black.computeLuminance(), 0);
    expect(Colors.white.computeLuminance(), closeTo(1, 1e-12));
    expect(const Color(0xffff0000).spin(120).hex, '#00ff00');
    expect(Colors.emerald.lighten(100), Colors.white);
    expect(Colors.blue.darken(100), Colors.black);
    const IconData factory = ArcaneIcon.check;
    const icon = Icon.catalogue(factory, size: IconSize.lg);
    expect(icon.size, 24);
    expect(icon.glyph, ArcaneIcon.check().character);
  });

  test('decorations resolve theme depth, dimensions, borders and motion', () {
    const theme = ArcaneTheme.shadcn;
    expect(Spacing.values.map((s) => s.value), [
      0,
      4,
      8,
      16,
      24,
      32,
      48,
      64,
      96,
      120,
    ]);
    expect(Spacing.none.css, '0');
    expect(Spacing.xxl.css, '48px');
    expect(BorderWidth.none.resolve(theme), isNull);
    final decoration = ArcaneDecoration(
      color: Colors.gray100,
      padding: Spacing.md.insets,
      borderRadius: Radius.sm,
      border: BorderWidth.medium.resolve(
        theme,
        color: BorderColor.ring,
        dashed: true,
      ),
      elevation: Elevation.md,
    );
    final box = decoration.wrap(theme, child: const Text('Title'));
    expect(box.padding!.left, 16);
    expect(box.decoration!.border!.width, 2);
    expect(box.decoration!.border!.dashed, isTrue);
    expect(box.decoration!.border!.color.value, theme.colors.focusRing);
    expect(box.decoration!.boxShadow!.single.blurRadius, greaterThan(0));
    expect(
      decoration.resolve(ArcaneTheme.neubrutalism).boxShadow!.single.blurRadius,
      0,
    );
    expect(
      decoration.copyWith(elevation: Elevation.none).resolve(theme).boxShadow,
      isNull,
    );
    expect(MaxWidth.full.resolve(360), 360);
    expect(MinWidth.touchTarget.pixels, 44);
    expect(MaxHeight.modal.resolve(500), 400);
    expect(Transition.bounce.resolve(theme).easing, Easing.bounce);
    for (final token in Transition.values) {
      expect(
        token.resolve(theme.preferences(reduceMotion: true)).duration,
        Duration.zero,
      );
    }
  });
}
