import 'package:characters/characters.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';

enum MinimalismTextMotion { decode, typewriter, none }

class MinimalismText extends StatelessComponent {
  final String text;
  final MinimalismTextMotion motion;
  final Duration duration;
  final Duration delay;
  final bool cursor;
  final String? classes;

  const MinimalismText(
    this.text, {
    this.motion = MinimalismTextMotion.decode,
    this.duration = const Duration(milliseconds: 900),
    this.delay = Duration.zero,
    this.cursor = false,
    this.classes,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    final bool animated =
        motion != MinimalismTextMotion.none && duration > Duration.zero;
    if (!animated || text.isEmpty) {
      return dom.span(
        <Component>[Component.text(text)],
        classes: 'minimalism-text${classes == null ? '' : ' $classes'}',
        attributes: const <String, String>{'data-motion': 'none'},
      );
    }
    final List<String> letters = text.characters.toList(growable: false);
    final double milliseconds = duration.inMicroseconds / 1000;
    final double characterDuration = milliseconds.clamp(
      0,
      motion == MinimalismTextMotion.typewriter ? 1 : 240,
    );
    final double interval = letters.length == 1
        ? 0
        : (milliseconds - characterDuration) / (letters.length - 1);
    final double start = delay.isNegative ? 0 : delay.inMicroseconds / 1000;
    final List<Component> content = <Component>[];
    const String glyphs = '+/=:._';
    for (int index = 0; index < letters.length; index++) {
      final bool whitespace = letters[index].trim().isEmpty;
      content.add(
        dom.span(
          <Component>[
            dom.span(<Component>[
              Component.text(letters[index]),
            ], classes: 'minimalism-text-letter'),
          ],
          classes: 'minimalism-text-char',
          attributes: <String, String>{
            if (motion == MinimalismTextMotion.decode) ...<String, String>{
              'data-glyph': whitespace ? ' ' : glyphs[index % glyphs.length],
              'data-glyph-next': whitespace
                  ? ' '
                  : glyphs[(index + 2) % glyphs.length],
              'data-glyph-last': whitespace
                  ? ' '
                  : glyphs[(index + 4) % glyphs.length],
            },
          },
          styles: dom.Styles(
            raw: <String, String>{
              '--minimalism-char-delay':
                  '${(start + interval * index).toStringAsFixed(2)}ms',
              '--minimalism-char-duration':
                  '${characterDuration.toStringAsFixed(2)}ms',
            },
          ),
        ),
      );
    }
    return dom.span(
      <Component>[
        dom.span(
          <Component>[Component.text(text)],
          classes: 'minimalism-text-accessible',
          styles: const dom.Styles(
            raw: <String, String>{
              'position': 'absolute',
              'width': '1px',
              'height': '1px',
              'padding': '0',
              'margin': '-1px',
              'overflow': 'hidden',
              'clip-path': 'inset(50%)',
              'white-space': 'nowrap',
              'border': '0',
            },
          ),
        ),
        dom.span(
          content,
          attributes: const <String, String>{'aria-hidden': 'true'},
        ),
        if (cursor)
          dom.span(
            const <Component>[Component.text('_')],
            classes: 'minimalism-text-cursor',
            attributes: const <String, String>{'aria-hidden': 'true'},
            styles: dom.Styles(
              raw: <String, String>{
                'animation-delay':
                    '${(start + milliseconds).toStringAsFixed(2)}ms',
              },
            ),
          ),
      ],
      classes: 'minimalism-text${classes == null ? '' : ' $classes'}',
      attributes: <String, String>{'data-motion': motion.name},
    );
  }
}
