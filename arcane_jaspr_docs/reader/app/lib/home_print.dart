part of 'theme_demos.dart';

Widget _comicHome(BuildContext context, bool lexicon) =>
    _ComicCover(lexicon: lexicon);

Widget _brutalHome(BuildContext context, bool lexicon) =>
    _BrutalPoster(lexicon: lexicon);

class _ComicCover extends StatefulWidget {
  final bool lexicon;
  const _ComicCover({required this.lexicon});

  @override
  State<_ComicCover> createState() => _ComicCoverState();
}

class _ComicCoverState extends State<_ComicCover> {
  static const words = ['Pow!', 'Zap!', 'Boom!'];
  int sound = 0;
  final plates = <(int, int), Uint8List>{};

  // Print the halftone and burst once per ink. Keep the lettering live so
  // the reader controls its sizing, font and motion on both hosts.
  Uint8List burst(int ink, int index) {
    final sheet = image.Image(width: 640, height: 320);
    final black = image.ColorRgb8(18, 17, 22);
    image.fill(
      sheet,
      color: image.ColorRgb8(ink >> 16 & 255, ink >> 8 & 255, ink & 255),
    );
    for (var y = 0; y <= 320; y += 12) {
      for (var x = y % 24 ~/ 2; x <= 640; x += 12) {
        image.fillCircle(sheet, x: x, y: y, radius: 2, color: black);
      }
    }
    final spikes = [17, 12, 21][index];
    void star(double size, int offset, image.Color color) {
      image.Point vertex(int i) {
        final a = math.pi * i / spikes + index * .12;
        final r = size * (i.isOdd ? .64 : (i % 4 == 0 ? 1 : .88));
        return image.Point(
          320 + offset + 285 * r * math.cos(a),
          160 + offset + 138 * r * math.sin(a),
        );
      }

      image.fillPolygon(
        sheet,
        vertices: [for (var i = 0; i < spikes * 2; i++) vertex(i)],
        color: color,
      );
    }

    star(1.04, 7, black);
    star(1, 0, black);
    star(.92, 0, image.ColorRgb8(255, 247, 210));
    return image.encodePng(sheet, level: 2);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      final chrome = originalChrome(context.theme);
      final p = chrome.tokens;
      final unit = box.maxWidth / math.max(1, box.textScale);
      final wide = unit >= 660;
      final edge = Color(chrome.heading);
      final artWidth = wide ? (box.maxWidth - 20) * .54 : box.maxWidth - 10;
      final lettering = Collection(
        gap: 14,
        children: [
          Text(
            widget.lexicon ? 'Arcane Lexicon' : 'Arcane Jaspr',
            transform: TextTransform.uppercase,
            weight: FontWeight.w800,
          ),
          Text(
            'NeuComic',
            role: TextRole.title,
            heading: true,
            style: TextStyle(
              fontFamily: chrome.headingFont,
              color: edge,
              fontSize: (unit * (wide ? .118 : .22)).clamp(22.0, 120.0),
              height: 1.05,
            ),
          ),
          const Text('Pick a sound effect to redraw the panel.'),
          _row([
            for (final (index, word) in words.indexed)
              Button(
                variant: index == sound
                    ? ButtonVariant.primary
                    : ButtonVariant.secondary,
                label: word,
                pressed: index == sound,
                onPressed: () => setState(() => sound = index),
              ),
          ]),
        ],
      );
      final panel = Container(
        decoration: BoxDecoration(
          border: Border.all(color: edge, width: 2),
          boxShadow: [BoxShadow(color: edge, offsetX: 5, offsetY: 5)],
        ),
        child: Stack(
          children: [
            Image.memory(
              plates.putIfAbsent((
                p.primary,
                sound,
              ), () => burst(p.primary, sound)),
              alt: '',
              fillWidth: true,
              height: artWidth / 2,
              cover: true,
            ),
            Positioned.fill(
              child: Center(
                child: MinimalismReveal(
                  key: Key(words[sound]),
                  animated: !context.theme.reducedMotion,
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    words[sound],
                    excludeSemantics: true,
                    style: TextStyle(
                      fontFamily: chrome.headingFont,
                      fontSize: artWidth * .15 / math.max(1, box.textScale),
                      height: 1,
                      color: const Color(0xff100e10),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      return Padding(
        padding: const EdgeInsets.only(right: 6, bottom: 6),
        child: wide
            ? Row(
                spacing: 24,
                children: [
                  Expanded(child: lettering),
                  SizedBox(width: artWidth, child: panel),
                ],
              )
            : Collection(gap: 20, children: [lettering, panel]),
      );
    },
  );
}

class _BrutalPoster extends StatefulWidget {
  final bool lexicon;
  const _BrutalPoster({required this.lexicon});
  @override
  State<_BrutalPoster> createState() => _BrutalPosterState();
}

class _BrutalPosterState extends State<_BrutalPoster> {
  int shift = 0;
  bool inverted = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      final chrome = originalChrome(context.theme);
      final p = chrome.tokens;
      final edge = Color(chrome.heading);
      final paper = Color(p.card);
      final accent = Color(p.primary);
      final unit = (box.maxWidth - 12) / math.max(1, box.textScale);
      final pad = (unit * .045).clamp(8.0, 36.0);
      final count = unit < 420 ? 4 : 8;
      final tile = (box.maxWidth - 14) / count;
      final inks = [edge, accent, paper];
      Widget block(int i) {
        final n = i + shift;
        final bg = inks[n % 3];
        final fg = inks[(n + (inverted ? 2 : 1)) % 3];
        return Expanded(
          child: Container(
            color: bg,
            height: tile,
            alignment: Alignment.center,
            child: MinimalismReveal(
              key: Key('$i-$shift-$inverted'),
              animated: !context.theme.reducedMotion,
              delay: Duration(milliseconds: i * 35),
              duration: const Duration(milliseconds: 240),
              child: Container(
                width: tile * .77,
                height: tile * .77,
                color: fg,
                alignment: Alignment.center,
                child: Container(
                  width: tile * (n.isEven ? .33 : .77),
                  height: tile * (n % 4 < 2 ? .33 : .16),
                  color: bg,
                ),
              ),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.only(right: 8, bottom: 8),
        child: Container(
          decoration: BoxDecoration(
            color: paper,
            border: Border.all(color: edge, width: 3),
            boxShadow: [BoxShadow(color: edge, offsetX: 7, offsetY: 7)],
          ),
          child: Collection(
            gap: 0,
            children: [
              Container(
                padding: EdgeInsets.all(pad),
                child: Collection(
                  gap: 12,
                  children: [
                    Text(
                      widget.lexicon ? 'Arcane Lexicon' : 'Arcane Jaspr',
                      style: TextStyle(
                        fontFamily: chrome.codeFont,
                        fontWeight: FontWeight.w700,
                      ),
                      transform: TextTransform.uppercase,
                    ),
                    Text(
                      'NeuBrutalism',
                      heading: true,
                      role: TextRole.title,
                      style: TextStyle(
                        fontFamily: 'Syne',
                        color: edge,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                        fontSize: ((unit - pad * 2) / 8.0).clamp(12.0, 116.0),
                      ),
                    ),
                  ],
                ),
              ),
              Container(color: edge, height: 3),
              Row(children: [for (var i = 0; i < count; i++) block(i)]),
              Container(color: edge, height: 3),
              Padding(
                padding: EdgeInsets.all(pad),
                child: _row([
                  Button.primary(
                    label: 'Shift',
                    onPressed: () => setState(() => shift = (shift + 1) % 12),
                  ),
                  Button.secondary(
                    label: 'Invert',
                    pressed: inverted,
                    onPressed: () => setState(() => inverted = !inverted),
                  ),
                  Text(
                    'Print ${(shift + 1).toString().padLeft(2, '0')} / 12',
                    style: TextStyle(fontFamily: chrome.codeFont),
                  ),
                ]),
              ),
            ],
          ),
        ),
      );
    },
  );
}
