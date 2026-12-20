part of 'theme_demos.dart';

/// A stylesheet change opens a new home. Palette changes keep the current
/// example, local controls and playback state.
class ThemeHome extends StatefulWidget {
  final bool lexicon;
  final Widget? guide;
  const ThemeHome({this.lexicon = false, this.guide, super.key});

  @override
  State<ThemeHome> createState() => _ThemeHomeState();
}

class _ThemeHomeState extends State<ThemeHome> {
  bool paused = false;
  bool guideOpen = false;

  Widget cover(BuildContext context, String id) => switch (id) {
    'win95' => _win95Home(context, widget.lexicon),
    'neon' => _neonHome(context, widget.lexicon),
    'shadcn' => _shadcnHome(context, widget.lexicon),
    'neucomic' => _comicHome(context, widget.lexicon),
    'neubrutalism' => _brutalHome(context, widget.lexicon),
    _ => throw StateError('Missing home for $id'),
  };

  @override
  Widget build(BuildContext context) {
    final chrome = originalChrome(context.theme);
    final p = chrome.tokens;
    final id = chrome.id;
    final classic = id == 'win95';
    final print = id == 'neucomic' || id == 'neubrutalism';
    final edge = Color(print ? chrome.heading : p.border);
    final initial = switch (id) {
      'neon' => 'slot-counter',
      'win95' => 'progress',
      'neucomic' => 'flexi-cards',
      'neubrutalism' => 'button-group',
      _ => 'switch',
    };
    final panel = Container(
      decoration: BoxDecoration(
        color: Color(p.card),
        border: Border.all(color: edge, width: id == 'neubrutalism' ? 3 : 1),
        borderRadius: id == 'shadcn' ? Radius.md : Radius.none,
        boxShadow: print
            ? [
                BoxShadow(
                  color: edge,
                  offsetX: id == 'neucomic' ? 3 : 5,
                  offsetY: id == 'neucomic' ? 3 : 5,
                ),
              ]
            : null,
      ),
      child: Collection(
        gap: 0,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: 14,
              vertical: classic ? 6 : 14,
            ),
            color: classic || print ? Color(p.primary) : null,
            child: Text(
              '${componentNames.length} live examples',
              role: TextRole.section,
              style: TextStyle(
                fontFamily: chrome.headingFont,
                color: Color(
                  classic || print ? p.primaryForeground : chrome.heading,
                ),
                fontWeight: FontWeight.w700,
                fontSize: classic ? 16 : 20,
                height: 1.2,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: _Laboratory(
              initial: initial,
              motion: Button.outline(
                label: context.theme.reducedMotion
                    ? 'Reduced motion'
                    : paused
                    ? 'Resume motion'
                    : 'Pause motion',
                disabled: context.theme.reducedMotion,
                onPressed: () => setState(() => paused = !paused),
              ),
            ),
          ),
        ],
      ),
    );
    final reader = ArcaneThemeProvider.of(context);
    return ArcaneThemeProvider(
      theme: reader?.theme ?? context.theme,
      brightness: context.brightness,
      highContrast: reader?.highContrast ?? false,
      reduceMotion: context.theme.reducedMotion || paused,
      child: Center(
        child: Container(
          constraints: BoxConstraints(
            maxWidth: classic ? double.infinity : 1088,
          ),
          width: double.infinity,
          child: Collection(
            gap: 24,
            children: [
              Builder(builder: (inner) => cover(inner, id)),
              Padding(padding: EdgeInsets.all(print ? 6 : 0), child: panel),
              if (widget.guide case final guide?) ...[
                DisclosureTrigger(
                  summary: const Text('Documentation guide'),
                  expanded: guideOpen,
                  onPressed: () => setState(() => guideOpen = !guideOpen),
                  variant: DisclosureVariant.default_,
                  showChevron: true,
                ),
                if (guideOpen) guide,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
