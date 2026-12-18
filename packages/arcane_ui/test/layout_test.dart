import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('box shadows and corners follow the active light or dark palette', () {
    BoxDecoration decoration(ButtonStyleId style, bool dark, Shadow shadow) {
      final theme = ArcaneTheme(
        style.name,
        columns: ArcaneTheme.grid,
        controls: ControlConfig(buttonStyle: style),
        colors: Palette.fromSeed(ThemeSeed(primary: 0xff2563eb, isDark: dark)),
      );
      final box = ArcaneBox(
        borderRadius: Radius.md,
        shadow: shadow,
        child: const Text('Sample'),
      );
      final context = BuildContext(
        (_) => Theme(data: theme, child: box),
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      );
      return (box.build(context) as Container).decoration!;
    }

    const minimal = ButtonStyleId.minimalism;
    const comic = ButtonStyleId.neucomic;
    expect(decoration(minimal, false, Shadow.sm).boxShadow, isNull);
    expect(decoration(minimal, false, Shadow.md).boxShadow, hasLength(1));
    expect(decoration(minimal, false, Shadow.lg).boxShadow, hasLength(1));
    for (final shadow in [Shadow.sm, Shadow.md, Shadow.lg]) {
      expect(decoration(minimal, true, shadow).boxShadow, hasLength(2));
    }
    expect(decoration(comic, false, Shadow.none).borderRadius, Radius.md);
    expect(decoration(comic, true, Shadow.none).borderRadius, Radius.none);
  });

  test('box colors resolve across compact and generated palettes', () {
    final generated = Palette.fromSeed(const ThemeSeed(primary: 0xff2563eb));
    final roles = generated.roles!;
    expect(Background.cardHover.resolve(generated), roles.cardHover);
    expect(Background.muted.resolve(generated), roles.muted);
    expect(
      Background.successContainer.resolve(generated),
      roles.successContainer,
    );
    expect(Background.code.resolve(generated), roles.codeBackground);
    expect(Background.tertiary.resolve(generated), roles.accent);
    expect(Background.tooltip.resolve(generated), roles.popover);
    for (final colors in [
      generated,
      Palette.light,
      Palette.dark,
      Palette.contrast,
    ]) {
      for (final value in Background.values) {
        expect(
          value.resolve(colors) == null,
          value == Background.transparent,
          reason: value.name,
        );
      }
      expect(
        Background.error.resolve(colors),
        Background.destructive.resolve(colors),
      );
      expect(
        Background.warning.resolve(colors),
        colors.fill(ButtonVariant.warning),
      );
      expect(
        Background.success.resolve(colors),
        colors.fill(ButtonVariant.success),
      );
      expect(Background.info.resolve(colors), colors.fill(ButtonVariant.info));
    }
    expect(Background.navbar.resolve(Palette.dark)! >>> 24, 204);
    expect(Background.overlay.resolve(Palette.light), 0x80000000);
    expect(Background.accentContainer.resolve(Palette.dark)! >>> 24, 26);
  });

  test('centered bottom presets preserve the fixed edge', () {
    for (final (preset, amount) in [
      (MarginPreset.centerBottomMd, 16),
      (MarginPreset.centerBottomLg, 24),
      (MarginPreset.centerBottomXl, 32),
      (MarginPreset.centerBottomXxl, 48),
    ]) {
      final insets = preset.insets as AutoMargin;
      expect(
        (insets.horizontal, insets.vertical, insets.bottom),
        (true, false, amount),
      );
    }
  });

  test('flex styles preserve precedence and follow the final axis', () {
    const base = ArcaneStyleData(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.center,
      rowGap: Gap.none,
      columnGap: Gap.xs,
    );
    final style = base
        .merge(ArcaneStyleData.spacedLg)
        .copyWith(
          alignItems: AlignItems.baseline,
          justifyContent: JustifyContent.spaceEvenly,
          flexDirection: FlexDirection.rowReverse,
        );
    expect(base.merge(null), same(base));
    expect(base.alignItems, isNull);
    expect(style.toMap(), {
      'flex-direction': 'row-reverse',
      'align-items': 'baseline',
      'justify-content': 'space-evenly',
      'row-gap': '0',
      'column-gap': '4px',
      'gap': '24px',
    });
    final row = Column(style: style, gapSize: Gap.sm, spacing: 3);
    expect(row.effectiveDirection, FlexDirection.rowReverse);
    expect(row.effectiveSpacing, 4);
    expect(row.effectiveMainAxisAlignment, MainAxisAlignment.spaceEvenly);
    expect(row.effectiveCrossAxisAlignment, CrossAxisAlignment.baseline);
    final column = Row(
      style: style.copyWith(flexDirection: FlexDirection.columnReverse),
    );
    expect(column.effectiveSpacing, 0);
    expect(column.effectiveCrossAxisAlignment, CrossAxisAlignment.start);
    expect(
      const Column(
        style: ArcaneStyleData.spaced,
        gapSize: Gap.lg,
      ).effectiveSpacing,
      16,
    );
    expect(
      const Row(style: ArcaneStyleData(), gapSize: Gap.lg).effectiveSpacing,
      24,
    );
  });

  test('all named alignments have a shared equivalent', () {
    expect(
      JustifyContent.values.map(
        (v) =>
            Row(style: ArcaneStyleData(justifyContent: v))
                .effectiveMainAxisAlignment,
      ),
      MainAxisAlignment.values,
    );
    expect(
      AlignItems.values.map(
        (v) =>
            Row(style: ArcaneStyleData(alignItems: v))
                .effectiveCrossAxisAlignment,
      ),
      [
        CrossAxisAlignment.stretch,
        CrossAxisAlignment.start,
        CrossAxisAlignment.end,
        CrossAxisAlignment.center,
        CrossAxisAlignment.baseline,
      ],
    );
  });

  test('physical gaps follow the axis and preserve zero overrides', () {
    const horizontal = Wrap.gaps(gap: 8, rowGap: 0);
    const vertical = Wrap.gaps(direction: Axis.vertical, gap: 8, columnGap: 0);
    expect((horizontal.spacing, horizontal.runSpacing), (8, 0));
    expect((vertical.spacing, vertical.runSpacing), (8, 0));
    for (final axis in Axis.values) {
      final wrap = Wrap.gaps(direction: axis, rowGap: 7, columnGap: 11);
      expect((
        wrap.spacing,
        wrap.runSpacing,
      ), axis == Axis.vertical ? (7, 11) : (11, 7));
    }
    expect(() => Wrap.gaps(rowGap: -1), throwsA(isA<AssertionError>()));
    expect(() => Wrap.gaps(columnGap: -1), throwsA(isA<AssertionError>()));
    expect(() => Wrap.gaps(gap: -1), throwsA(isA<AssertionError>()));
  });

  test('tabular figures inherit and accept explicit overrides', () {
    const digits = TextStyle(tabularFigures: true);
    expect(const TextStyle().tabularFigures, isNull);
    expect(digits.copyWith(fontSize: 14).tabularFigures, isTrue);
    expect(digits.merge(const TextStyle(fontSize: 14)).tabularFigures, isTrue);
    expect(
      digits.merge(const TextStyle(tabularFigures: false)).tabularFigures,
      isFalse,
    );
    expect(
      digits.merge(const TextStyle(inherit: false)).tabularFigures,
      isNull,
    );
    const label = Text('1908', style: digits);
    expect(label.resolve(ArcaneTheme.shadcn).tabularFigures, isTrue);
    expect(ArcaneChart.usesTabularFigures(label), isTrue);
  });

  test(
    'font roles and radii survive theme preferences and allow overrides',
    () {
      const custom = ArcaneTheme(
        'Reading',
        columns: ArcaneTheme.grid,
        fonts: FontConfig(sans: 'Body', heading: 'Title', mono: 'Source'),
        radii: RadiusConfig.compact(),
      );
      for (final theme in [
        custom,
        custom.preferences(dark: true),
        custom.preferences(highContrast: true, reduceMotion: true),
      ]) {
        expect(validateTheme(theme), isEmpty);
        expect(const Text('Body').resolve(theme).fontFamily, 'Body');
        expect(const Text.heading('Title').resolve(theme).fontFamily, 'Title');
        expect(const Text.code('Code').resolve(theme).fontFamily, 'Source');
        expect(
          const Text.heading(
            'Custom',
            style: TextStyle(fontFamily: 'Alternate'),
          ).resolve(theme).fontFamily,
          'Alternate',
        );
        expect(theme.radius, 6);
        expect(Radius.values.map((r) => r.resolve(theme)), [0, 2, 4, 6]);
      }
      const system = FontConfig.system();
      expect(system.headingOrSans, system.sans);
      expect(system.copyWith(sans: 'Body').headingOrSans, 'Body');
      expect(const RadiusConfig.sharp().md, 0);
      expect(const RadiusConfig.dense().sm, 4);
      expect(const RadiusConfig.uniform(5).xs, 5);
      expect(Radius.md.resolve(ArcaneTheme.shadcn), 8);
      expect(ArcaneTheme.shadcn.radius, 12);
    },
  );
  test('the theme validator rejects CSS stacks and invalid radii', () {
    const invalid = ArcaneTheme(
      'Invalid',
      columns: ArcaneTheme.grid,
      fonts: FontConfig(sans: 'Body, serif'),
      radii: RadiusConfig(xs: double.nan, sm: -1),
    );
    expect(
      validateTheme(invalid),
      containsAll([
        'Use a single font family name per role',
        'Radii must be finite and nonnegative',
      ]),
    );
  });

  final context = BuildContext(
    (_) => null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );
  test('auto-fit counts gaps, uses narrow space and removes empty tracks', () {
    const grid = Carpet(children: [Text('A'), Text('B'), Text('C')]);
    expect(
      [
        120,
        240,
        495,
        496,
        751,
        752,
        1920,
      ].map((n) => grid.columns(n.toDouble())),
      [1, 1, 1, 2, 2, 3, 3],
    );
    expect(const Carpet(children: []).columns(900), 1);
  });
  test('spacing presets and filled stack placement preserve their axes', () {
    for (final size in GutterSize.values) {
      final box =
          Gutter(size: size, horizontal: true).build(context) as SizedBox;
      expect(box.width, size.pixels);
    }
    const fill = Positioned.fill(top: null, bottom: 8, child: Text('Test'));
    expect([fill.left, fill.top, fill.right, fill.bottom], [0, null, 0, 8]);
  });
  test('a section only divides a heading from nonempty content', () {
    Collection section({String? title, List<Widget> children = const []}) =>
        Section(
          titleText: title,
          children: children,
          showDivider: true,
        ).build(context) as Collection;
    const items = [Text('A')];
    expect(section(title: 'Title').children, hasLength(1));
    expect(section(children: items).children, items);
    expect(
      section(title: 'Title', children: items).children[1],
      isA<ArcaneSeparator>(),
    );
  });
  test(
    'page widths and gutters match reading, media and full-bleed layouts',
    () {
      ArcanePage page(ArcanePageWidth width) =>
          ArcanePage(title: 'Title', body: const Text('Body'), width: width);
      expect(ArcanePageWidth.reading.maxWidth, 768);
      expect(page(ArcanePageWidth.full).inset(1920), 0);
      expect(page(ArcanePageWidth.standard).inset(320), 16);
      expect(page(ArcanePageWidth.standard).inset(1920), 48);
      expect(page(ArcanePageWidth.media).inset(320), 8);
    },
  );
  test('radio cards dispatch the typed option even with duplicate labels', () {
    final selected = <int>[];
    final group = RadioCards<int>(
      values: const [1, 2],
      value: 1,
      labelBuilder: (_) => 'same',
      onChanged: selected.add,
    ).build(context) as ArcaneRadioGroup<int>;
    group.select(1);
    expect(selected, [2]);
    expect(group.variant, RadioGroupVariant.cards);
  });
}
