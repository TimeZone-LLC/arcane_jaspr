part of 'theme_demos.dart';

// Motion controls share the remaining width after their 18rem and 13rem
// bases. Lab controls are equal columns, stacked below 720px.
Widget _studyFields(
  Widget first,
  Widget second, {
  double? viewport,
  bool lab = false,
}) => LayoutBuilder(
  builder: (_, box) {
    final width = box.maxWidth;
    final gap = lab ? 16.0 : 12.0;
    if (lab ? (viewport ?? width) <= 720 || width < 400 : width < 508) {
      return Collection(gap: gap, children: [first, second]);
    }
    return Row(
      spacing: gap,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizedBox(width: (width - gap) / 2 + (lab ? 0 : 40), child: first),
        Expanded(child: second),
      ],
    );
  },
);

Widget _studyHeading(String title, String description, double? viewport) =>
    LayoutBuilder(
      builder: (context, box) {
        final size = ((viewport ?? box.maxWidth) * .025).clamp(24.0, 32.0);
        return Collection(
          gap: 12,
          children: [
            Text(
              title,
              role: TextRole.section,
              heading: true,
              style: TextStyle(
                fontFamily: originalChrome(context.theme).headingFont,
                fontSize: size,
                height: 1.25,
                letterSpacing: -.04 * size,
                fontWeight: FontWeight.w500,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 585.915),
                child: Text(
                  description,
                  muted: true,
                  style: const TextStyle(fontSize: 15, height: 1.7),
                ),
              ),
            ),
          ],
        );
      },
    );

class _MinimalismShowcase extends StatefulWidget {
  final double? viewportWidth;
  const _MinimalismShowcase(this.viewportWidth);
  @override
  State<_MinimalismShowcase> createState() => _MinimalismState();
}

class _MinimalismState extends _ShowcaseState<_MinimalismShowcase> {
  static final style = originalStyles.firstWhere((s) => s.id == 'minimalism');
  OriginalChrome get chrome => dark ? style.dark : style.light;
  final targets = ScrollTargetController();
  bool motion = true;
  int replay = 0;
  int exampleRevision = 0;
  int milliseconds = 1400;
  String specimen = 'Precision, character by character.';

  // The source workbench replays the studies and the selected example
  // together. The hero orbit keeps its place and the lab keeps its filters.
  void restartStudies() {
    replay++;
    exampleRevision++;
  }

  Widget glyph(String text, double viewport) {
    final side = (viewport * .05).clamp(40.0, 68.0);
    final reverse = text == '01';
    final code = text == '+ / :';
    final serif = text == 'a';
    final palette = chrome.tokens;
    return Container(
      width: side,
      height: side,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(color: Color(palette.border)),
        color: Color(reverse ? palette.foreground : palette.background),
      ),
      child: Text(
        text,
        whiteSpace: WhiteSpace.nowrap,
        style: TextStyle(
          color: Color(reverse ? palette.background : palette.foreground),
          fontFamily: serif
              ? 'Georgia'
              : code || reverse
              ? chrome.codeFont
              : chrome.headingFont,
          fontFamilyFallback: serif ? const ['serif'] : null,
          fontStyle: serif ? FontStyle.italic : FontStyle.normal,
          fontSize: code
              ? (viewport * .013).clamp(10.0, 14.0)
              : (viewport * .03).clamp(20.0, 36.0),
          height: 1,
        ),
      ),
    );
  }

  Widget paragraph(String text) => Text(
    text,
    muted: true,
    style: const TextStyle(fontSize: 15, height: 1.7),
  );

  Widget hero(bool animate, bool reduced, ScrollTargetController? article) =>
      LayoutBuilder(
        builder: (_, bounds) {
          // The original grid uses viewport units for the gap and container
          // units for the headline. Its second column holds a square orbit.
          final width = bounds.maxWidth;
          final viewport = widget.viewportWidth ?? width;
          final compact = viewport <= 720 || width < 520;
          final gap = (viewport * .04).clamp(24.0, 64.0);
          final introWidth = compact ? width : (width - gap) * 11 / 21;
          final size = math.min(introWidth * .2, 144.0);
          final lede = (viewport * .025).clamp(22.0, 32.0);
          final intro = Collection(
            gap: 0,
            children: [
              Text(
                'Minimalism.',
                heading: true,
                role: TextRole.title,
                style: TextStyle(
                  fontFamily: chrome.headingFont,
                  fontSize: size,
                  height: .95,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -size * .045,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'A lighter kind of interface.',
                style: TextStyle(
                  fontSize: lede,
                  height: 1.25,
                  letterSpacing: -lede * .035,
                ),
              ),
              const SizedBox(height: 20),
              paragraph(
                'Warm paper. Fine lines. Motion with room to breathe. '
                'A complete Arcane theme, from a quiet reading surface to a moving composition.',
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  Button.primary(
                    label: 'Explore components',
                    onPressed: () => targets.reveal('component-lab'),
                  ),
                  Button.secondary(
                    label: 'Use this theme',
                    onPressed: () => article?.reveal('Installation'),
                  ),
                  Button.ghost(
                    label: motion ? 'Pause motion' : 'Resume motion',
                    pressed: !motion,
                    disabled: reduced,
                    onPressed: () => setState(() => motion = !motion),
                  ),
                ],
              ),
            ],
          );
          final specimen = Collection(
            gap: 0,
            children: [
              MinimalismOrbit(
                animated: animate,
                children: [
                  for (final mark in ['Aa', '+ / :', '01', 'a'])
                    glyph(mark, viewport),
                ],
              ),
              const SizedBox(height: 24),
              Collection(
                gap: 14,
                children: [
                  MinimalismDatum(
                    label: 'LIVE COMPONENTS',
                    value: '${_MinimalismLab.count}',
                    animated: animate,
                  ),
                  MinimalismDatum(
                    label: 'COLOR MODES',
                    value: 'PAPER / INK',
                    animated: animate,
                  ),
                  MinimalismDatum(
                    label: 'MOTION',
                    value: animate ? 'ORBIT / REVEAL' : 'PAUSED',
                    animated: animate,
                  ),
                ],
              ),
            ],
          );
          return Collection(
            gap: 0,
            children: [
              MinimalismDatum(
                label: 'ARCANE / THEME 05',
                value: 'MINIMALISM',
                animated: animate,
              ),
              SizedBox(height: compact ? 32 : 44),
              if (compact) ...[
                intro,
                SizedBox(height: gap),
                Center(
                  child: SizedBox(
                    width: math.min(384.0, width),
                    child: specimen,
                  ),
                ),
              ] else
                Row(
                  spacing: gap,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 11, child: intro),
                    Expanded(flex: 10, child: specimen),
                  ],
                ),
              // 16px below the grid, 32px below the hero and 40px above
              // the motion section, including the enclosing collection gap.
              const SizedBox(height: 72),
            ],
          );
        },
      );

  Widget motionSamples(bool animate) => LayoutBuilder(
    builder: (_, bounds) {
      final compact =
          (widget.viewportWidth ?? bounds.maxWidth) <= 720 ||
          bounds.maxWidth < 520;
      final duration = Duration(milliseconds: milliseconds);
      final palette = chrome.tokens;
      final border = Color(palette.border);
      Widget cell(String label, List<Widget> samples) => Container(
        constraints: BoxConstraints(minHeight: compact ? 128 : 144),
        padding: EdgeInsets.all(compact ? 20 : 24),
        color: Color(palette.card),
        child: Collection(
          gap: label == 'D / REVEAL' ? 12 : 20,
          children: [
            Text(
              label,
              muted: true,
              style: TextStyle(
                fontFamily: chrome.codeFont,
                fontSize: 11,
                height: 1.6,
                letterSpacing: 1.1,
              ),
            ),
            ...samples,
          ],
        ),
      );
      MinimalismText lettering(MinimalismTextMotion effect) => MinimalismText(
        specimen,
        key: Key('${effect.name}-$replay-$milliseconds-$specimen'),
        style: TextStyle(
          fontFamily: chrome.codeFont,
          fontSize: 16,
          height: 1.6,
        ),
        motion: animate ? effect : MinimalismTextMotion.none,
        duration: duration,
        cursor: animate && effect == MinimalismTextMotion.typewriter,
      );
      const lines = ['A fine line.', 'A measured entrance.', 'Room to read.'];
      final samples = [
        cell('A / DECODE', [lettering(MinimalismTextMotion.decode)]),
        cell('B / TYPEWRITER', [lettering(MinimalismTextMotion.typewriter)]),
        cell('C / DATUM', [
          MinimalismDatum(
            label: 'TYPEFACE',
            value: 'MONOSPACE',
            animated: animate,
          ),
          MinimalismDatum(
            label: 'PALETTE',
            value: 'PAPER / INK',
            animated: animate,
          ),
        ]),
        cell('D / REVEAL', [
          for (final (index, line) in lines.indexed)
            MinimalismReveal(
              key: Key('line-$index-$replay'),
              animated: animate,
              duration: duration,
              delay: Duration(milliseconds: index * 120),
              child: Text(
                line,
                style: const TextStyle(fontSize: 18, height: 1.6),
              ),
            ),
        ]),
      ];
      return Container(
        key: Key('samples-$replay'),
        decoration: BoxDecoration(
          color: border,
          border: Border.all(color: border),
        ),
        child: ResponsiveGrid(
          columns: Adaptive(compact: compact ? 1 : 2),
          spacing: 1,
          children: samples,
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final reduced = context.theme.reducedMotion;
    final animate = motion && !reduced;
    final article = context.dependOnInheritedWidgetOfExactType<ScrollTargets>();
    return _surface(
      context,
      style.themeFor(dark),
      dark,
      [
        hero(animate, reduced, article?.controller),
        Collection(
          gap: 0,
          children: [
            MinimalismDatum(
              label: '01 / MOTION STUDIES',
              value: 'REPLAYABLE',
              animated: animate,
            ),
            const SizedBox(height: 24),
            _studyHeading(
              'Set the pace.',
              'Slow orbits give a composition depth. Reveals introduce a section. '
                  'Short character transitions add texture to labels.',
              widget.viewportWidth,
            ),
            const SizedBox(height: 24),
            _studyFields(
              TextInput(
                label: 'Specimen text',
                value: specimen,
                fullWidth: true,
                onChanged: (text) => setState(() => specimen = text),
              ),
              ArcaneSelect(
                label: 'Duration',
                fullWidth: true,
                value: '$milliseconds',
                options: const [
                  ArcaneSelectOption(value: '700', label: 'Quick / 700 ms'),
                  ArcaneSelectOption(value: '1400', label: 'Measured / 1.4 s'),
                  ArcaneSelectOption(value: '2400', label: 'Slow / 2.4 s'),
                ],
                onChanged: (value) => setState(() {
                  milliseconds = int.parse(value);
                  restartStudies();
                }),
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (_, box) {
                final compact = (widget.viewportWidth ?? box.maxWidth) <= 720;
                final buttons = [
                  MinimalismButton(
                    variant: ButtonVariant.secondary,
                    fullWidth: compact,
                    label: motion ? 'Pause specimens' : 'Enable motion',
                    pressed: !motion,
                    disabled: reduced,
                    onPressed: () => setState(() {
                      motion = !motion;
                      restartStudies();
                    }),
                  ),
                  MinimalismButton(
                    variant: ButtonVariant.primary,
                    fullWidth: compact,
                    label: 'Replay motion',
                    disabled: !animate,
                    onPressed: () => setState(restartStudies),
                  ),
                ];
                return compact
                    ? Row(
                        spacing: 12,
                        children: [
                          for (final button in buttons) Expanded(child: button),
                        ],
                      )
                    : _row(buttons);
              },
            ),
            const SizedBox(height: 20),
            motionSamples(animate),
            const SizedBox(height: 14),
            const Text(
              'Your system’s reduced-motion preference takes priority. Text remains readable and controls remain usable when motion is disabled.',
              muted: true,
              style: TextStyle(fontSize: 12, height: 1.7),
            ),
            const SizedBox(height: 4),
            _row([
              Button.ghost(
                label: 'Replay text',
                disabled: !animate,
                onPressed: () => setState(() => replay++),
              ),
              Button.ghost(
                label: dark ? 'Use paper' : 'Use ink',
                onPressed: () => setState(() => dark = !dark),
              ),
            ]),
            ScrollTargets(
              controller: targets,
              child: ScrollTarget(
                id: 'component-lab',
                child: _MinimalismLab(
                  animated: animate,
                  revision: exampleRevision,
                  reset: () => setState(restartStudies),
                  viewportWidth: widget.viewportWidth,
                ),
              ),
            ),
          ],
        ),
      ],
      fullBleed: true,
      background: Color(chrome.tokens.background),
    );
  }
}

class _MinimalismLab extends StatefulWidget {
  final bool animated;
  final double? viewportWidth;
  final int revision;
  final VoidCallback reset;
  const _MinimalismLab({
    required this.animated,
    required this.revision,
    required this.reset,
    this.viewportWidth,
  });
  static const groups = {
    'Controls': [
      'button',
      'button-group',
      'checkbox',
      'switch',
      'radio-group',
      'slider',
      'toggle',
      'toggle-group',
    ],
    'Inputs': [
      'input',
      'textarea',
      'select',
      'combobox',
      'input-group',
      'input-otp',
      'field',
      'calendar',
      'date-picker',
      'time-picker',
      'native-select',
    ],
    'Navigation': [
      'tabs',
      'breadcrumb',
      'navigation-menu',
      'menubar',
      'pagination',
      'sidebar',
    ],
    'Data & layout': [
      'card',
      'data-table',
      'table',
      'chart',
      'accordion',
      'collapsible',
      'carousel',
      'item',
      'avatar',
      'resizable',
      'scroll-area',
      'aspect-ratio',
      'direction',
      'separator',
      'slot-counter',
      'spec-row',
      'scroll-rail',
      'flexi-cards',
      'flow',
      'gutter',
      'gallery',
    ],
    'Cards': [
      'cta-card',
      'feature-card',
      'pricing-card',
      'stat-card',
      'testimonial-card',
    ],
    'Overlays': [
      'dialog',
      'alert-dialog',
      'sheet',
      'drawer',
      'popover',
      'dropdown-menu',
      'context-menu',
      'command',
      'tooltip',
      'hover-card',
    ],
    'Feedback': [
      'alert',
      'badge',
      'progress',
      'spinner',
      'skeleton',
      'sonner',
      'empty',
      'promo',
      'check-list',
      'toast',
    ],
    'Foundations': [
      'typography',
      'kbd',
      'styling',
      'tokens',
      'theming',
      'aliases',
      'borders',
      'colors',
      'display',
      'effects',
      'spacing',
      'typography-styles',
    ],
  };
  static final names = componentNames
      .where((id) => componentCode(id) != null)
      .toSet();
  static final families = {
    for (final entry in groups.entries)
      if (entry.value.any(names.contains))
        entry.key: entry.value.where(names.contains).toList(),
  };
  static int get count => names.length;
  @override
  State<_MinimalismLab> createState() => _MinimalismLabState();
}

class _MinimalismLabState extends State<_MinimalismLab> {
  // Search the documented symbol, avoiding matches on unrelated code in a demo.
  static const symbols = {
    'badge': 'ArcaneStatusBadge',
    'breadcrumb': 'ArcaneBreadcrumbs',
    'button': 'Button',
    'button-group': 'ButtonGroup',
    'card': 'Card',
    'carousel': 'CardCarousel',
    'collapsible': 'ArcaneDisclosure',
    'data-table': 'DataTable',
    'empty': 'ArcaneEmptyState',
    'field': 'ArcaneFormField',
    'input': 'TextInput',
    'input-otp': 'ArcaneOtpInput',
    'navigation-menu': 'ArcaneNavDropdown',
    'progress': 'ArcaneProgressBar',
    'switch': 'ArcaneToggleSwitch',
    'table': 'StaticTable',
    'textarea': 'TextArea',
    'toggle': 'ArcaneToggleButton',
    'typography': 'Text',
    'styling': 'ArcaneStyleData',
    'tokens': 'Background',
    'theming': 'ArcaneStyleData',
    'aliases': 'ArcaneBox',
    'borders': 'BorderPreset',
    'colors': 'Background',
    'display': 'Display',
    'effects': 'Shadow',
    'spacing': 'Gap',
    'typography-styles': 'Text',
    'promo': 'ArcaneInlineHeroBanner',
    'cta-card': 'CtaCard',
    'feature-card': 'FeatureCard',
    'pricing-card': 'PricingCard',
    'stat-card': 'StatCard',
    'testimonial-card': 'TestimonialCard',
    'flow': 'Wrap',
    'gutter': 'Gutter',
  };

  String family = 'Controls';
  String component = 'button';
  String query = '';
  bool indexOpen = false;

  String label(String id) => id
      .split('-')
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');

  void select(String id) => setState(() {
    component = id;
    family = _MinimalismLab.families.entries
        .firstWhere((entry) => entry.value.contains(id))
        .key;
  });

  @override
  Widget build(BuildContext context) {
    final families = _MinimalismLab.families;
    final count = _MinimalismLab.count;
    final filter = query.trim().toLowerCase();
    final visible = filter.isEmpty
        ? families[family]!
        : _MinimalismLab.names
              .where(
                (id) =>
                    id.contains(filter) ||
                    label(id).toLowerCase().contains(filter) ||
                    (symbols[id] ?? 'Arcane${label(id).replaceAll(' ', '')}')
                        .toLowerCase()
                        .contains(filter),
              )
              .toList();

    return Collection(
      children: [
        MinimalismDatum(
          label: '02 / COMPONENT LAB',
          value: '$count LIVE EXAMPLES',
          animated: widget.animated,
        ),
        Collection(
          gap: 0,
          children: [
            const SizedBox(height: 8),
            _studyHeading(
              'The whole system, in your hands.',
              'Pick a family, then interact with a component. Hover, focus, select, expand, and open. '
                  'The header switches the entire documentation site between light, dark, and other Arcane themes.',
              widget.viewportWidth,
            ),
            const SizedBox(height: 8),
          ],
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final name in families.keys)
              MinimalismButton(
                familyTab: true,
                label: name,
                pressed: family == name,
                variant: family == name
                    ? ButtonVariant.primary
                    : ButtonVariant.ghost,
                onPressed: () => setState(() {
                  family = name;
                  component = families[name]!.first;
                  query = '';
                }),
              ),
          ],
        ),
        Container(
          padding: const EdgeInsets.only(top: 4),
          child: _studyFields(
            TextInput(
              label: 'Find a component',
              placeholder: 'Search all $count examples…',
              value: query,
              fullWidth: true,
              onChanged: (text) => setState(() => query = text),
            ),
            visible.isNotEmpty
                ? ArcaneSelect(
                    label: filter.isEmpty ? family : 'Search results',
                    value: visible.contains(component) ? component : null,
                    placeholder: 'Choose a component',
                    fullWidth: true,
                    options: [
                      for (final id in visible)
                        ArcaneSelectOption(value: id, label: label(id)),
                    ],
                    onChanged: select,
                  )
                : Text(
                    'No components match “$query”. Try a name such as button, chart, or dialog.',
                  ),
            lab: true,
            viewport: widget.viewportWidth,
          ),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '$family / ${label(component)}',
              style: TextStyle(
                fontFamily: originalChrome(context.theme).codeFont,
                fontSize: 13,
                height: 1.6,
              ),
            ),
            Button.ghost(label: 'Reset example', onPressed: widget.reset),
          ],
        ),
        LayoutBuilder(
          builder: (_, box) => showcaseDemo(
            component,
            viewportWidth: widget.viewportWidth ?? box.maxWidth,
            key: Key('$component-${widget.revision}'),
          ),
        ),
        _exampleIndex(context),
      ],
    );
  }

  Widget _exampleIndex(BuildContext context) {
    final chrome = originalChrome(context.theme);
    final edge = Container(height: 1, color: Color(chrome.tokens.border));
    final labelStyle = TextStyle(
      fontFamily: chrome.codeFont,
      fontSize: 13,
      height: 28 / 13,
    );
    return Collection(
      gap: 0,
      children: [
        const SizedBox(height: 8),
        edge,
        const SizedBox(height: 16),
        ArcaneDisclosure.minimal(
          open: indexOpen,
          onOpenChange: (value) => setState(() => indexOpen = value),
          showTreeLines: false,
          showChevron: false,
          summary: Row(
            spacing: 8,
            children: [
              Text(indexOpen ? '▼' : '▶', style: labelStyle),
              Flexible(
                child: Text(
                  'Browse all ${_MinimalismLab.count} examples',
                  style: labelStyle,
                ),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (_, box) => Container(
              padding: const EdgeInsets.only(top: 16),
              child: ResponsiveGrid(
                columns: Adaptive(
                  compact: (widget.viewportWidth ?? box.maxWidth) <= 720
                      ? 1
                      : 2,
                ),
                spacing: 24,
                children: [
                  for (final entry in _MinimalismLab.families.entries)
                    Collection(
                      gap: 8,
                      children: [
                        Text(
                          entry.key,
                          heading: true,
                          role: TextRole.subsection,
                          style: TextStyle(
                            fontFamily: chrome.headingFont,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            height: 1.6,
                            letterSpacing: -.525,
                          ),
                        ),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            for (final id in entry.value)
                              MinimalismButton(
                                familyTab: true,
                                variant: ButtonVariant.ghost,
                                label: label(id),
                                onPressed: () => select(id),
                              ),
                          ],
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        edge,
      ],
    );
  }
}
