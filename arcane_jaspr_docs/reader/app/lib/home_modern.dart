part of 'theme_demos.dart';

Widget _neonHome(BuildContext context, bool lexicon) => _SignalStudio(lexicon);

Widget _shadcnHome(BuildContext context, bool lexicon) =>
    _PublishingChecklist(lexicon);

Widget _modernHeading(OriginalChrome style, double width, bool lexicon) {
  final neon = style.id == 'neon';
  final label = neon ? style.link : style.tokens.mutedForeground;
  final surface = neon ? style.tokens.card : style.articleBackground;
  final size = math.min(neon ? 96.0 : 78.0, width / (neon ? 3.4 : 4.2));
  return Collection(
    gap: 8,
    children: [
      Text(
        lexicon ? 'Arcane Lexicon' : 'Arcane Jaspr',
        style: TextStyle(
          fontFamily: neon ? style.codeFont : style.bodyFont,
          color: Color(
            contrastRatio(label, surface) >= 4.5 ? label : style.heading,
          ),
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.5,
        ),
      ),
      Text(
        neon ? 'Neon' : 'Shadcn',
        role: TextRole.title,
        style: TextStyle(
          color: Color(style.heading),
          fontFamily: style.headingFont,
          fontSize: size,
          fontWeight: FontWeight.w700,
          letterSpacing: -size * .045,
          height: 1.08,
        ),
      ),
    ],
  );
}

class _SignalStudio extends StatefulWidget {
  final bool lexicon;
  const _SignalStudio(this.lexicon);

  @override
  State<_SignalStudio> createState() => _SignalStudioState();
}

class _SignalStudioState extends State<_SignalStudio> {
  String wave = 'Sine';
  double gain = 85;

  double sample(double t) => switch (wave) {
    'Pulse' => math.pow(math.cos(t * 2.1), 8).toDouble(),
    'Sweep' => (t * .64) % 1,
    _ => .5 + .5 * math.sin(t * 3.6),
  };

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final style = originalChrome(context.theme);
      final palette = style.tokens;
      final ink = Color(palette.primary);
      final width = bounds.maxWidth / math.max(1.0, bounds.textScale);
      final padding = width < 350 ? 12.0 : 28.0;
      final columns = (bounds.maxWidth / 12).round().clamp(20, 72);
      final height = (bounds.maxWidth * .26).clamp(128.0, 252.0);
      // Pre-fill the series using the host's 100 ms sampling interval so
      // a paused or reduced-motion preview is a complete waveform too.
      final scope = AsciiSignal(
        key: ValueKey(wave),
        label: '$wave waveform',
        columns: columns,
        sample: sample,
        history: [for (var i = columns - 1; i > 0; i--) sample(-i / 10)],
        plotBuilder: (_, values) => SizedBox(
          height: height,
          child: Row(
            spacing: 3,
            children: [
              for (final (i, value) in values.indexed)
                Expanded(
                  child: Container(
                    height: 5 + value * (height - 5) * gain / 100,
                    decoration: BoxDecoration(
                      color: ink.withOpacity(.32 + .68 * (i + 1) / columns),
                      borderRadius: Radius.sm,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
      final controls = Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final name in ['Sine', 'Pulse', 'Sweep'])
            Button(
              label: name,
              pressed: wave == name,
              variant: wave == name
                  ? ButtonVariant.primary
                  : ButtonVariant.outline,
              onPressed: () => setState(() => wave = name),
            ),
        ],
      );
      final level = ArcaneSlider(
        label: 'Gain',
        value: gain,
        valueSuffix: '%',
        step: 1,
        showBounds: false,
        onChanged: (next) => setState(() => gain = next),
      );
      return Container(
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: Color(palette.card),
          border: Border.all(color: ink.withOpacity(.48)),
          borderRadius: Radius.md,
          boxShadow: [BoxShadow(color: ink.withOpacity(.1), blurRadius: 24)],
        ),
        child: Collection(
          gap: 24,
          children: [
            _modernHeading(style, width - 2 * padding, widget.lexicon),
            scope,
            if (width >= 640)
              Row(
                spacing: 32,
                children: [
                  controls,
                  Expanded(child: level),
                ],
              )
            else ...[
              controls,
              level,
            ],
          ],
        ),
      );
    },
  );
}

class _PublishingChecklist extends StatefulWidget {
  final bool lexicon;
  const _PublishingChecklist(this.lexicon);

  @override
  State<_PublishingChecklist> createState() => _PublishingChecklistState();
}

class _PublishingChecklistState extends State<_PublishingChecklist> {
  final done = {0, 1};

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final style = originalChrome(context.theme);
      final palette = style.tokens;
      final width = bounds.maxWidth / math.max(1.0, bounds.textScale);
      final split = width >= 660;
      final tasks = widget.lexicon
          ? const [
              'Edit the article',
              'Check the links',
              'Preview the layout',
              'Publish the page',
            ]
          : const [
              'Build the widget',
              'Check keyboard access',
              'Preview on mobile',
              'Publish the example',
            ];
      final title = Collection(
        gap: 20,
        children: [
          _modernHeading(style, split ? width * .4 : width, widget.lexicon),
          Text(
            'Try the checklist. Each task updates the progress bar.',
            style: TextStyle(
              fontSize: 17,
              height: 1.5,
              fontFamily: style.bodyFont,
              color: Color(
                context.theme.colors.textInk(palette.mutedForeground),
              ),
            ),
          ),
        ],
      );
      final checklist = Container(
        padding: EdgeInsets.all(width < 360 ? 14 : 26),
        decoration: BoxDecoration(
          color: Color(palette.card),
          border: Border.all(color: Color(palette.border)),
          borderRadius: Radius.md,
          boxShadow: const [
            BoxShadow(color: Color(0x0d000000), blurRadius: 4, offsetY: 2),
          ],
        ),
        child: Collection(
          gap: 14,
          children: [
            Text(
              'Publishing checklist',
              role: TextRole.section,
              style: TextStyle(
                fontSize: 21,
                fontFamily: style.headingFont,
                fontWeight: FontWeight.w600,
                height: 1.25,
                letterSpacing: -.5,
              ),
            ),
            Text('${done.length} of ${tasks.length} complete', muted: true),
            ArcaneProgressBar(
              label: 'Tasks completed',
              value: done.length / tasks.length,
            ),
            for (final (index, task) in tasks.indexed)
              ArcaneCheckbox(
                label: task,
                checked: done.contains(index),
                onChanged: (checked) => setState(() {
                  if (checked) {
                    done.add(index);
                  } else {
                    done.remove(index);
                  }
                }),
              ),
            Container(height: 1, color: Color(palette.border)),
            Align(
              alignment: Alignment.centerRight,
              child: Button.outline(
                label: 'Clear all',
                disabled: done.isEmpty,
                onPressed: () => setState(done.clear),
              ),
            ),
          ],
        ),
      );
      return split
          ? Row(
              spacing: 40,
              children: [
                Expanded(flex: 4, child: title),
                Expanded(flex: 5, child: checklist),
              ],
            )
          : Collection(gap: 24, children: [title, checklist]);
    },
  );
}
