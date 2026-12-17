part of 'theme_demos.dart';

/// The five styles without a dedicated art page use the original interactive
/// demos. Changing stylesheet remounts the lab, changing palette preserves it.
class ThemeLaboratory extends StatefulWidget {
  const ThemeLaboratory({super.key});

  @override
  State<ThemeLaboratory> createState() => _ThemeLaboratoryState();
}

class _ThemeLaboratoryState extends State<ThemeLaboratory> {
  bool paused = false;

  @override
  Widget build(BuildContext context) {
    final chrome = originalChrome(context.theme);
    final p = chrome.tokens;
    final id = chrome.id;
    final style = [...originalStyles, ...lexiconStyles].firstWhere(
      (s) => s.theme.name == context.theme.name,
      orElse: () => originalStyles.firstWhere((s) => s.id == id),
    );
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
    final title = '${style.name}  /  ${style.label}';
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
              title,
              style: TextStyle(
                fontFamily: chrome.headingFont,
                color: Color(
                  classic || print ? p.primaryForeground : chrome.heading,
                ),
                fontWeight: FontWeight.w700,
                fontSize: classic ? 16 : 24,
                height: 1.2,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Collection(
              children: [
                _row([
                  Text(
                    '${componentNames.length} live examples',
                    weight: FontWeight.w600,
                  ),
                  Button.outline(
                    label: context.theme.reducedMotion
                        ? 'Reduced motion'
                        : paused
                        ? 'Resume motion'
                        : 'Pause motion',
                    disabled: context.theme.reducedMotion,
                    onPressed: () => setState(() => paused = !paused),
                  ),
                  if (id != 'neon')
                    const ArcaneSpinner(label: 'Motion preview'),
                ]),
                if (classic)
                  const ArcaneProgressBar(
                    value: .5,
                    indeterminate: true,
                    label: 'Windows 95 activity',
                  ),
                if (id == 'shadcn') componentDemo('skeleton')!,
                if (print) componentDemo('slot-counter')!,
                _Laboratory(initial: initial),
              ],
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
      child: Padding(padding: EdgeInsets.all(print ? 6 : 0), child: panel),
    );
  }
}
