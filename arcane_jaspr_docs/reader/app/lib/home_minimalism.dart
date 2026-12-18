part of 'theme_demos.dart';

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
  int orbitRevision = 0;
  int milliseconds = 1400;
  String specimen = 'Precision, character by character.';

  void toggleMotion() => setState(() {
    motion = !motion;
    replay++;
  });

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
                    onPressed: toggleMotion,
                  ),
                ],
              ),
            ],
          );
          final specimen = Collection(
            gap: 0,
            children: [
              MinimalismOrbit(
                key: Key('orbit-$orbitRevision'),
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
      Widget cell(String label, List<Widget> samples) => Container(
        width: compact ? bounds.maxWidth : bounds.maxWidth / 2,
        constraints: BoxConstraints(minHeight: compact ? 128 : 144),
        padding: EdgeInsets.all(compact ? 20 : 24),
        decoration: BoxDecoration(
          color: Color(palette.card),
          border: Border.all(color: Color(palette.border)),
        ),
        child: Collection(
          gap: label == 'D / REVEAL' ? 12 : 20,
          children: [
            Text(
              label,
              muted: true,
              style: TextStyle(
                fontFamily: chrome.codeFont,
                fontSize: 11,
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
        motion: animate ? effect : MinimalismTextMotion.none,
        duration: duration,
        cursor: animate && effect == MinimalismTextMotion.typewriter,
      );
      const lines = ['A fine line.', 'A measured entrance.', 'Room to read.'];
      return Wrap(
        key: Key('samples-$replay'),
        children: [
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
                child: Text(line, style: const TextStyle(fontSize: 18)),
              ),
          ]),
        ],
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
        MinimalismDatum(
          label: '01 / MOTION STUDIES',
          value: 'REPLAYABLE',
          animated: animate,
        ),
        Collection(
          gap: 0,
          children: [
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (_, bounds) {
                final size = ((widget.viewportWidth ?? bounds.maxWidth) * .025)
                    .clamp(24.0, 32.0);
                return Text(
                  'Set the pace.',
                  role: TextRole.section,
                  heading: true,
                  style: TextStyle(
                    fontFamily: chrome.headingFont,
                    fontSize: size,
                    height: 1.25,
                    letterSpacing: -.045 * size,
                    fontWeight: FontWeight.w500,
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            paragraph(
              'Slow orbits give a composition depth. Reveals introduce a section. '
              'Short character transitions add texture to labels.',
            ),
            const SizedBox(height: 8),
          ],
        ),
        _row([
          SizedBox(
            width: 288,
            child: TextInput(
              label: 'Specimen text',
              value: specimen,
              fullWidth: true,
              onChanged: (text) => setState(() => specimen = text),
            ),
          ),
          SizedBox(
            width: 208,
            child: ArcaneSelect(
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
                replay++;
              }),
            ),
          ),
        ]),
        _row([
          Button.secondary(
            label: motion ? 'Pause specimens' : 'Enable motion',
            pressed: !motion,
            disabled: reduced,
            onPressed: toggleMotion,
          ),
          Button.primary(
            label: 'Replay motion',
            disabled: !animate,
            onPressed: () => setState(() {
              orbitRevision++;
              replay++;
            }),
          ),
        ]),
        motionSamples(animate),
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
        const Text(
          'Your system’s reduced-motion preference takes priority. Text remains readable and controls remain usable when motion is disabled.',
          muted: true,
          style: TextStyle(fontSize: 12, height: 1.7),
        ),
        const SizedBox(height: 24),
        ScrollTargets(
          controller: targets,
          child: ScrollTarget(
            id: 'component-lab',
            child: _MinimalismLab(animated: animate),
          ),
        ),
      ],
      fullBleed: true,
      background: Color(chrome.tokens.background),
    );
  }
}

class _MinimalismLab extends StatefulWidget {
  final bool animated;
  const _MinimalismLab({required this.animated});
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
  int revision = 0;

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
        const Text.heading2('The whole system, in your hands.'),
        const Text(
          'Pick a family, then interact with a component. Hover, focus, select, expand, and open. '
          'The header switches the entire documentation site between light, dark, and other Arcane themes.',
          muted: true,
          style: TextStyle(fontSize: 15, height: 1.7),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final name in families.keys)
              Button(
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
        _row([
          SizedBox(
            width: 286,
            child: TextInput(
              label: 'Find a component',
              placeholder: 'Search all $count examples…',
              value: query,
              fullWidth: true,
              onChanged: (text) => setState(() => query = text),
            ),
          ),
          if (visible.isNotEmpty)
            SizedBox(
              width: 250,
              child: ArcaneSelect(
                label: filter.isEmpty ? family : 'Search results',
                value: visible.contains(component) ? component : null,
                placeholder: 'Choose a component',
                fullWidth: true,
                options: [
                  for (final id in visible)
                    ArcaneSelectOption(value: id, label: label(id)),
                ],
                onChanged: select,
              ),
            )
          else
            Text(
              'No components match “$query”. Try a name such as button, chart, or dialog.',
            ),
        ]),
        _row([
          Text('$family / ${label(component)}'),
          Button.ghost(
            label: 'Reset example',
            onPressed: () => setState(() => revision++),
          ),
        ]),
        Container(
          key: Key('$component-$revision'),
          constraints: const BoxConstraints(minHeight: 140),
          alignment: Alignment.center,
          child: componentDemo(component),
        ),
        ArcaneDisclosure(
          summary: Text('Browse all $count examples'),
          showTreeLines: false,
          child: Collection(
            children: [
              for (final entry in families.entries) ...[
                Text.heading3(entry.key),
                Wrap(
                  children: [
                    for (final id in entry.value)
                      Button.ghost(
                        label: label(id),
                        onPressed: () => select(id),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
