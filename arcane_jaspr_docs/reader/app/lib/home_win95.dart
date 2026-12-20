part of 'theme_demos.dart';

Widget _win95Home(BuildContext context, bool lexicon) =>
    _DisplayProperties(lexicon: lexicon);

/// A working display control panel. The same scene moves between the CRT
/// and the larger preview, and follows the reader's motion preference.
class _DisplayProperties extends StatefulWidget {
  final bool lexicon;
  const _DisplayProperties({required this.lexicon});

  @override
  State<_DisplayProperties> createState() => _DisplayPropertiesState();
}

class _DisplayPropertiesState extends State<_DisplayProperties> {
  static const _savers = {
    'Starfield': (AsciiEffect.meteors, AsciiPalette.deepSpace),
    'Terrain': (AsciiEffect.terrain, AsciiPalette.phosphorDark),
    'Skyline': (AsciiEffect.cybercity, AsciiPalette.ultravioletDark),
    'Fireflies': (AsciiEffect.fireflies, AsciiPalette.amberDark),
    'Vortex': (AsciiEffect.vortex, AsciiPalette.deepSpace),
  };

  String saver = 'Starfield';
  bool monochrome = false;
  bool preview = false;
  bool minimized = false;

  // A small, palette-independent pixel icon, like the 16-colour icons
  // displayed against the active caption bar on a classic desktop.
  static final _icon = () {
    const rows = [
      ' WWWWWWWWWWWWW  ',
      ' WGGGGGGGGGGGK  ',
      ' WGBBBBBBBBBGK  ',
      ' WGBCCCCCCCTGK  ',
      ' WGBCCTTTTTTGK  ',
      ' WGBCTTTTTTTGK  ',
      ' WGBTTTTTTTTGK  ',
      ' WGBTTTTTTTTGK  ',
      ' WGGWWWWWWWWGK  ',
      ' WGGGGGGGGYGGK  ',
      '  KKKKKKKKKKKK  ',
      '     WGGGGK     ',
      '  WWWWWWWWWWWW  ',
      '  WGGGGGGBBBBGK ',
      '  KKKKKKKKKKKKK ',
      '                ',
    ];
    const inks = {
      'W': 0xffffff,
      'G': 0xc0c0c0,
      'B': 0x000080,
      'K': 0,
      'C': 0x00ffff,
      'T': 0x008080,
      'Y': 0xffff00,
    };
    final icon = image.Image(width: 16, height: 16, numChannels: 4);
    for (var y = 0; y < 16; y++) {
      for (var x = 0; x < 16; x++) {
        final rgb = inks[rows[y][x]];
        if (rgb != null) {
          icon.setPixelRgba(x, y, rgb >> 16, (rgb >> 8) & 255, rgb & 255, 255);
        }
      }
    }
    return image.encodePng(icon);
  }();

  Widget _bevel(Widget child, {bool inset = false, double step = 1}) {
    final dark = context.brightness == Brightness.dark;
    final light = Color(dark ? 0xff999999 : 0xffffffff);
    const shadow = Color(0xff101010);
    return Container(
      color: inset ? shadow : light,
      padding: EdgeInsets.only(top: step, left: step),
      child: Container(
        color: inset ? light : shadow,
        padding: EdgeInsets.only(right: step, bottom: step),
        child: child,
      ),
    );
  }

  Widget _scene(double height) {
    final (effect, palette) = _savers[saver]!;
    return AsciiField(
      effect: effect,
      palette: monochrome ? AsciiPalette.monoDark : palette,
      glyphs: saver == 'Starfield' ? AsciiGlyphs.stars : AsciiGlyphs.blocks,
      label: '$saver screen saver',
      fitGrid: true,
      height: height,
    );
  }

  Widget _monitor(double width) {
    final casing = Color(
      context.brightness == Brightness.dark ? 0xff595856 : 0xffdfded4,
    );
    return Collection(
      gap: 0,
      children: [
        _bevel(
          Container(
            color: casing,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 7),
            child: Collection(
              gap: 7,
              children: [
                _bevel(
                  _scene(math.max(80, (width - 32) * .65)),
                  inset: true,
                  step: 2,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: 6,
                  children: [
                    for (int i = 0; i < 4; i++)
                      Container(
                        width: 3,
                        height: 7,
                        color: const Color(0xff797975),
                      ),
                    const SizedBox(width: 6),
                    _bevel(
                      Container(
                        width: 8,
                        height: 5,
                        color: const Color(0xff52ff32),
                      ),
                      inset: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
          step: 2,
        ),
        for (final (fraction, height) in [(.31, 13.0), (.6, 8.0)])
          Center(
            child: _bevel(
              Container(width: width * fraction, height: height, color: casing),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final chrome = originalChrome(context.theme);
    return LayoutBuilder(
      builder: (_, bounds) {
        final scale = math.max(1.0, bounds.textScale);
        final width = math.min(900.0, bounds.maxWidth) / scale;
        final wide = width >= 640;
        final margin = wide
            ? 36.0
            : width >= 360
            ? 18.0
            : 6.0;
        final inset = wide
            ? 28.0
            : width >= 360
            ? 18.0
            : 10.0;
        final room =
            math.min(900.0, bounds.maxWidth - margin * 2) - 8 - inset * 2;
        final monitorWidth = math.min(360.0, wide ? room * .45 : room);
        final title = Text(
          'Windows 95',
          role: TextRole.title,
          style: TextStyle(
            fontFamily: chrome.headingFont,
            color: Color(chrome.heading),
            fontSize: (width * .07).clamp(18.0, 48.0),
            height: 1.18,
            fontWeight: FontWeight.w700,
          ),
        );
        final settings = Collection(
          gap: 14,
          children: [
            title,
            ArcaneSelect.strings(
              label: 'Screen saver',
              value: saver,
              options: _savers.keys.toList(),
              onChanged: (value) => setState(() => saver = value),
            ),
            ArcaneCheckbox(
              label: 'Monochrome',
              checked: monochrome,
              onChanged: (value) => setState(() => monochrome = value),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Button.secondary(
                label: 'Preview',
                onPressed: () => setState(() => preview = true),
              ),
            ),
          ],
        );
        final monitor = SizedBox(
          width: monitorWidth,
          child: _monitor(monitorWidth),
        );
        final body = preview
            ? Collection(
                children: [
                  _bevel(_scene((room * .55).clamp(190.0, 420.0)), inset: true),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Button.secondary(
                      label: 'Back',
                      onPressed: () => setState(() => preview = false),
                    ),
                  ),
                ],
              )
            : wide
            ? Row(
                spacing: 28,
                children: [
                  monitor,
                  Expanded(child: settings),
                ],
              )
            : Collection(
                children: [
                  Center(child: monitor),
                  settings,
                ],
              );
        final product = widget.lexicon ? 'Arcane Lexicon' : 'Arcane Jaspr';
        return Container(
          padding: EdgeInsets.all(margin),
          color: Color(chrome.tokens.isDark ? 0xff003e42 : 0xff008080),
          alignment: Alignment.center,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 900),
            child: _bevel(
              Container(
                color: Color(chrome.background),
                padding: const EdgeInsets.all(2),
                child: Collection(
                  gap: 0,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(6, 3, 3, 3),
                      color: Color(chrome.topbarActive),
                      child: Row(
                        spacing: 6,
                        children: [
                          if (width > 180)
                            Image.memory(_icon, alt: '', width: 16, height: 16),
                          Expanded(
                            child: Text(
                              width > 330
                                  ? '$product - Display Properties'
                                  : product,
                              style: TextStyle(
                                color: Color(chrome.topbarActiveInk),
                                fontFamily: chrome.bodyFont,
                                fontWeight: FontWeight.w700,
                                height: 1.2,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          IconButton.secondary(
                            icon: minimized
                                ? ArcaneIcon.maximize()
                                : ArcaneIcon.minus(),
                            semanticLabel: minimized
                                ? 'Restore display properties'
                                : 'Minimize display properties',
                            size: ButtonSize.iconSm,
                            onPressed: () =>
                                setState(() => minimized = !minimized),
                          ),
                        ],
                      ),
                    ),
                    if (!minimized)
                      Padding(padding: EdgeInsets.all(inset), child: body),
                  ],
                ),
              ),
              step: 2,
            ),
          ),
        );
      },
    );
  }
}
