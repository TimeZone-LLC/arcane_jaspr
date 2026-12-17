import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('progress stays distinct on the track, card and page', () {
    const yellow = ThemeSeed(primary: 0xffffcc00);
    for (final p in [
      for (final theme in ArcaneTheme.presets)
        for (final dark in [false, true])
          for (final high in [false, true])
            theme.preferences(dark: dark, highContrast: high).colors,
      Palette.fromSeed(yellow),
      Palette.fromSeed(yellow.toDark()),
      Palette.fromSeed(const ThemeSeed(primary: 0xffffffff)),
    ]) {
      for (final variant in ProgressVariant.values) {
        final color = ArcaneProgressBar(
          value: .5,
          variant: variant,
        ).indicator(p);
        for (final bg in [p.surface, p.background, p.progressTrack]) {
          expect(
            contrastRatio(color, bg),
            greaterThanOrEqualTo(3),
            reason: variant.name,
          );
        }
      }
      if (p.progressContrast(p.accent) >= 3) {
        expect(p.progressInk(p.accent), p.accent);
      }
      expect(
        const ArcaneProgressBar(
          value: 0,
          indicatorColor: Color(0xffeeeeee),
        ).indicator(p),
        0xffeeeeee,
      );
    }
  });
  const seed = ThemeSeed(primary: 0xff2563eb);
  const columns = Adaptive(compact: 1);
  test(
    'seed colors reproduce the original Jaspr light, dark and tinted palettes',
    () {
      // Recorded with arcane_jaspr 6.1.0 PaletteGenerator.generate.
      for (final (input, expected) in [
        (
          seed,
          [
            0xff000000,
            0xffeff2f9,
            0xff666666,
            0xffd8dfef,
            0xffc0c6d4,
            0xffffffff,
            0xff2563eb,
          ],
        ),
        (
          seed.toDark(),
          [
            0xffffffff,
            0xff0a0a0a,
            0xff999999,
            0xff0f0f0f,
            0xff2e2e2e,
            0xffffffff,
            0xff5182ef,
          ],
        ),
        (
          seed.copyWith(primary: 0xffeab308, background: 0xfff6f8ff),
          [
            0xff000000,
            0xfff1f0ee,
            0xff67676a,
            0xffe7e3d4,
            0xffcdc9bd,
            0xff000000,
            0xffeab308,
          ],
        ),
      ]) {
        final colors = Palette.fromSeed(input);
        final roles = colors.roles!;
        expect([
          colors.ink,
          colors.surface,
          colors.muted,
          colors.fill(ButtonVariant.secondary),
          roles.border,
          colors.onAccent,
          roles.ring,
        ], expected);
        expect(
          validateTheme(
            ArcaneTheme('Sample', columns: columns, colors: colors),
          ),
          isEmpty,
        );
        for (final v in ButtonVariant.values) {
          expect(
            contrastRatio(colors.foreground(v), colors.fill(v)),
            greaterThanOrEqualTo(4.5),
            reason: v.name,
          );
        }
      }
    },
  );
  test(
    'a low contrast ring falls back to text and unsafe roles are reported',
    () {
      final colors = Palette.fromSeed(seed.copyWith(ring: 0xffffffff));
      expect(colors.focusRing, colors.ink);
      expect(Palette.fromSeed(seed).focusRing, seed.primary);
      for (final bad in [
        seed.copyWith(secondary: 0xff000000),
        seed.copyWith(success: 0x80445566),
      ]) {
        expect(
          validateTheme(
            ArcaneTheme(
              'Unsafe',
              columns: columns,
              colors: Palette.fromSeed(bad),
            ),
          ),
          isNotEmpty,
        );
      }
    },
  );
  test('preference changes preserve dimensions and resolve panel motion', () {
    const theme = ArcaneTheme(
      'Sized',
      columns: columns,
      controls: ControlConfig(heightMd: 50, heightLg: 60),
      motion: MotionConfig(),
    );
    const sheet = Panel(
      content: Text('Open'),
      placement: PanelPlacement.end,
      label: 'Sheet',
      isOpen: true,
      onClose: null,
    );
    final reduced = theme.preferences(highContrast: true, reduceMotion: true);
    expect(reduced.controls, same(theme.controls));
    expect(reduced.controlHeight(ButtonSize.sm), 44);
    expect(reduced.controlHeight(ButtonSize.md), 50);
    expect(reduced.controlHeight(ButtonSize.iconLg), 60);
    expect(sheet.entrance(theme), theme.motion!.slower);
    expect(sheet.entrance(ArcaneTheme.shadcn), MotionTiming.none);
    expect(reduced.transitions.timings, everyElement(MotionTiming.none));
    expect(sheet.entrance(reduced), MotionTiming.none);
    expect(validateThemes([theme]), isEmpty);
  });
  test('custom control padding fits after each adaptive page inset', () {
    ArcaneTheme page(Adaptive<double> inset) => ArcaneTheme(
      'Reading',
      columns: columns,
      inset: inset,
      controls: const ControlConfig(paddingX: 50),
    );

    // At the breakpoint the page has room for 100 pixels of padding
    // and a 44 pixel target. One more pixel on each side no longer fits.
    expect(
      validateThemes([
        page(
          const Adaptive(compact: 88, medium: 228, expanded: 440, wide: 648),
        ),
      ]),
      isEmpty,
    );
    for (final (inset, width) in const [
      (Adaptive<double>(compact: 89), 320),
      (Adaptive<double>(compact: 16, medium: 229), 600),
      (Adaptive<double>(compact: 16, expanded: 441), 1024),
      (Adaptive<double>(compact: 16, wide: 649), 1440),
    ]) {
      expect(
        validateTheme(page(inset)),
        contains('Insufficient room for control padding at $width'),
      );
    }
  });

  test('inconsistent sizes and negative transition durations are rejected', () {
    for (final config in const [
      ControlConfig(heightSm: 50),
      ControlConfig(heightLg: 30),
      ControlConfig(fontSize: 13),
      ControlConfig(labelGap: double.nan),
      ControlConfig(paddingX: 145),
    ]) {
      expect(
        validateTheme(
          ArcaneTheme('Invalid', columns: columns, controls: config),
        ),
        isNotEmpty,
      );
    }
    expect(
      validateTheme(
        const ArcaneTheme(
          'Invalid',
          columns: columns,
          motion: MotionConfig(slow: MotionTiming(Duration(milliseconds: -1))),
        ),
      ),
      isNotEmpty,
    );
  });
}
