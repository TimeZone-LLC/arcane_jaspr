import 'dart:convert';
import 'dart:typed_data';

import 'package:arcane_ui/arcane_ui.dart';

/// Shared stylesheet geometry. A high contrast palette and explicitly styled
/// controls use the adapters' normal progress and range implementations.
class MeterFace {
  final ButtonStyleId style;
  final ThemePalette p;
  final bool paused;
  const MeterFace._(this.style, this.p, this.paused);

  static MeterFace? resolve(ArcaneTheme theme) {
    final style = theme.controls?.buttonStyle, roles = theme.colors.roles;
    if (style == null || roles == null) return null;
    return MeterFace._(style, roles, theme.reducedMotion);
  }

  static MeterFace? slider(ArcaneTheme theme, ArcaneSlider s) =>
      s.isRange ||
          s.showSteps ||
          s.size != ComponentSize.md ||
          s.variant != SliderVariant.primary
      ? null
      : resolve(theme);
  bool get ascii => style == ButtonStyleId.ascii;
  bool get classic => style == ButtonStyleId.win95;
  bool get minimal => style == ButtonStyleId.minimalism;
  bool get shadcn => style == ButtonStyleId.shadcn;
  bool get simple => minimal || shadcn;
  bool get neon => style == ButtonStyleId.neon;
  bool get comic => style == ButtonStyleId.neucomic;
  bool get brutal => style == ButtonStyleId.neubrutalism;
  bool get bold => comic || brutal;
  bool get dark => p.isDark;
  String get font => ascii
      ? 'ArcaneMono'
      : classic && !dark
      ? 'Pixelated MS Sans Serif'
      : brutal
      ? 'Space Grotesk'
      : 'Akzidenz-GroteskPro';
  double get line => comic
      ? 1.5
      : brutal
      ? 1.7
      : 1.6;
  int get ink => classic && dark ? 0xff254f98 : p.primary;
  int get high => dark ? 0xff8e8e8e : 0xffffffff;
  int get low => dark ? 0xff1c1c1c : 0xff808080;
  int get mid => dark ? 0xff646464 : 0xffdfdfdf;
  int get edge => comic
      ? (dark ? 0xff111315 : 0xff171717)
      : dark
      ? 0xff080808
      : 0xff000000;
  double get shadow => brutal ? (dark ? 1 : 2) : 0;

  // The original ASCII meter uses eighths of a character per cell.
  static String blocks(double value) {
    final units = (value.clamp(0.0, 1.0) * 128).round(),
        buffer = StringBuffer('[');
    for (int i = 0; i < 16; i++) {
      buffer.write('░▏▎▍▌▋▊▉█'[(units - i * 8).clamp(0, 8)]);
    }
    return '${buffer.toString()}]';
  }

  double get barHeight => bold
      ? 12
      : classic
      ? 17.6
      : neon
      ? 25.6
      : 8;
  double get barStroke => comic
      ? 2
      : brutal
      ? 3
      : 0;
  int get barTrack => bold || classic
      ? p.card
      : shadcn
      ? Color(ink).withAlpha(51).value
      : p.muted;
  double get barRadius => shadcn
      ? 8
      : comic
      ? 3
      : neon
      ? 2
      : 0;

  double ringSize(ArcaneCircularProgress w) => classic ? 56 : w.size;
  double ringStroke(ArcaneCircularProgress w) =>
      classic ? 7.424 : (w.strokeWidth + 2).clamp(0, w.size / 2);
  double get percentSize => bold
      ? 14
      : classic
      ? 14.4
      : neon
      ? 16
      : 20;
  double get labelSize => bold
      ? 10
      : classic
      ? 10.4
      : neon
      ? 16
      : 14;
  double get percentHeight => classic
      ? 1
      : minimal
      ? 1.2
      : line;
  double get labelHeight => classic
      ? 1
      : minimal
      ? 1.4
      : line;

  int get spinnerBase => neon
      ? (dark ? 0xff34d399 : 0xff065f46)
      : shadcn
      ? p.border
      : edge;
  double get spinnerStroke => neon
      ? 2
      : comic
      ? 1
      : 3;
  String get glyphs => ascii ? '⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏' : '+x:=';
  int get interval => ascii
      ? 1000
      : minimal
      ? 800
      : classic
      ? hourglassEnds.last
      : 750;

  double get sliderHeight => ascii
      ? 44
      : simple
      ? 24
      : comic
      ? 40
      : 36;
  double get sliderInset => ascii ? 15.6533 : 0;
  double get trackHeight => ascii
      ? 16
      : simple
      ? 6
      : classic || comic
      ? 4
      : 10;
  double get trackStroke => brutal
      ? 3
      : comic
      ? 1
      : 0;
  double get thumbWidth => ascii
      ? 22.4
      : simple
      ? 16
      : comic
      ? 22
      : classic
      ? 11
      : 20;
  double get thumbHeight => ascii
      ? 40
      : comic
      ? 26
      : classic
      ? 21
      : thumbWidth;
  double get thumbStroke => simple
      ? 1
      : comic
      ? 2
      : brutal
      ? 3
      : 0;
  int get thumbFill => simple || ascii
      ? p.background
      : neon
      ? ink
      : bold && dark
      ? p.foreground
      : p.card;
  int get sliderFrame => comic
      ? p.foreground
      : simple
      ? ink
      : p.border;
  int get sliderFill => comic ? (dark ? 0xff767b83 : 0xff70747b) : ink;
  int get sliderTrack => comic
      ? p.border
      : brutal || classic
      ? p.card
      : p.muted;
  int get focus => ascii
      ? p.secondaryForeground
      : classic
      ? p.foreground
      : p.ring;
  int get asciiRule =>
      PaletteGenerator.blendColors(p.primary, p.background, .56);
  double get focusInset => classic
      ? -3
      : brutal || neon
      ? 2
      : 3;
  double get sliderGap => simple ? 8 : 12;

  Widget sliderLayout(ArcaneSlider s) {
    final value = s.showValue
        ? s.format(s.effectiveValue)
        : s.showBounds && s.label == null
        ? '${s.format(s.min)} – ${s.format(s.max)}'
        : null;
    return Collection(
      gap: sliderGap,
      children: [
        if (s.label != null || value != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (s.label != null)
                Flexible(
                  child: Collection(
                    children: [
                      Text(
                        bold ? s.label!.toUpperCase() : s.label!,
                        style: TextStyle(
                          fontSize: bold
                              ? 12
                              : simple
                              ? 14
                              : 16,
                          fontFamily: font,
                          height: s.labelHeight ?? line,
                          letterSpacing: bold ? .96 : 0,
                          fontWeight: bold
                              ? FontWeight.w600
                              : simple
                              ? FontWeight.w500
                              : FontWeight.w400,
                          color: Color(bold ? p.mutedForeground : p.foreground),
                        ),
                      ),
                    ],
                  ),
                ),
              if (value != null)
                Text(
                  value,
                  style: TextStyle(
                    fontSize: bold || simple
                        ? 14
                        : classic
                        ? 12.8
                        : 16,
                    fontFamily: bold ? 'Hack' : font,
                    height: s.labelHeight ?? (classic ? 1.2 : line),
                    fontWeight: bold
                        ? FontWeight.w600
                        : simple
                        ? FontWeight.w500
                        : FontWeight.w400,
                    color: Color(
                      ascii
                          ? ink
                          : simple
                          ? p.mutedForeground
                          : p.foreground,
                    ),
                  ),
                ),
            ],
          ),
        SliderTrack(s),
      ],
    );
  }
}

class MeterBar extends ProgressBar {
  final MeterFace face;
  final bool showValue;
  const MeterBar(
    this.face, {
    required this.showValue,
    required super.value,
    required super.label,
  });
  String get percentage => '${(value * 100).round()}%';
}

// The Win95 hourglass uses 26 logical pixels at every density. Its spinning
// frames are drawn differently at 2x and 3x, so scaling the 1x strip won't do.
const hourglassEnds = [
  350,
  700,
  1100,
  1450,
  1800,
  2150,
  2450,
  2800,
  3150,
  3500,
  3850,
  4300,
  4400,
  4500,
  4650,
];

// Each strip packs the 15 composited frames of
// assets/loaders/apng/win98-hourglass_win98_{1,2,3}x.png left to right.
// A 2-bit palette preserves transparent, black and white pixels losslessly.
final Uint8List hourglassStrip = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAYYAAAAaAgMAAADOPRP6AAAADFBMVEUAAAAAAAD///8AAADF'
  'TF0nAAAAAXRSTlMAQObYZgAAAaNJREFUeNrVlktugzAQhrFUsu6iRSqncW7Aoo6U7LHkOQ2V'
  'kgWsgyXmlJ0ZHILVoLycRVlgf0o0v8fzIsv+3/MRkdL8zo35psUYoxNAZiKJvJI34p6WHQ46'
  'Aahj7MUxvRerNpJYORFCbGgpcUgBJei5RNkxqraVf7Ssr4ZBoHtUwsl+esAyKi9Lad0SgAD6'
  'GySUlz1fnOJIQ32Ug3ejF8M9sCCx6iT0xlCESEIByvEAWK/w/cOAAkhQgMjZQRdy49C3HIwd'
  'JxulHss/C5+jRxar3SgxFktRS2LJue4EO0I//fIGuH9niQOwxNrhjxSGHCXb6hRQ4sGwRI99'
  'Q/FwqJNL5AbIqkVEKoVR7+xn5PSNcOEK10B3w17UTbg1jpabh+4u8H9jn22w1xSLbduE2Mc5'
  '9zxQfVOeUkZt6iZkcJIeBQJ+EHOOqs1QXbRNqMNHrS7VPXlBPeNbqjt0kwVDfn48K+DhSisT'
  'IAkb7FZTTzxZ7S50onkPHhvy1xWgtZva+amzJx6sWe7OAynMp7SDNRqtp21yL6rzRDKv+cpR'
  'eumL53XPL0HRsIuuQptHAAAAAElFTkSuQmCC',
);
final Uint8List _hourglassStrip2x = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAwwAAAA0AgMAAABa0Fe1AAAADFBMVEUAAAAAAAD///8AAADF'
  'TF0nAAAAAXRSTlMAQObYZgAAAtpJREFUeNrtmrFu3DAMhiUg2jvE75OluwuYBqL9Bvt9pKG7'
  'CphPWVG2fKLPcntJ7koDFZDkGBsHfeBPSSSl1P/x8KEPn76dgsEcTVO3p2BojqZpuvU1oNGJ'
  'NNT6YRcQzsCgAQ4YALLSmhERp06kYYZDPwztCRia6ZBh7E6gpT4cask6+QzaulBfXLXt81Od'
  'nCfSMGM/1RdXM7r8VDBDM1msB0SDLgeEHmis3zAxI5qF8WyGPozoqgw9rgEhlyGGA2KWPGRR'
  'GcjhgD9zQOjRe3/9hg8Z6Msp+C9iiOHwBwZYAkIuA4XDqiVara5/Fi3BEhAkn3EqtPQ4404x'
  'Ujhc/bBlID8MS0CIZUjhsDJYi6FVJv4OBcMSELpHjy5/wz8ycMcwlj4uM75lUBYdQGhFMzRg'
  'C/9EBgQFePVDdNgQlh09nrKuRytBhoGRa2nDYNEPblmupDLoG4ZAnikZwC0phO69W09W0ZWl'
  '8cAn9deyMWuprTCYRAhKNsO3FNPw/TUzINBPYnj9ATbEkHpZ86GuTI7kGE1imDeEDUP8LzF0'
  'SjqDGaKWLrPmEwMxJS1p6N9pXWrFM5Qz5QwlnWyGpJg4767Qkk1aKlX23DDGe1+jyKUt72XD'
  'wKJdOEOxgs5rK4SkJbbqzpuKr243D3zi/2bDU5oCYoq6Lxn47ncWhjafNSxpyWwZKicuEUZx'
  'sisZ+GlQPIN6v8wn7Hz2Ji3xU7mUcozfN0hLlznTKRl4diSfIWecLBdlWepzZzrdm7/OJdeU'
  '+TMGVi0Qz6Dtr7kCw2ozrGrzFQ6nQk3d+FTZZ2ZIiT9jYNUz8QykJXtbr9xUMTczZQWUI4dX'
  '6pus8vlZg1eGy3oxryYLZzAXt1O/31T1RfdFUw6x00fZdFeEM6i9cNh2uST3FHnnkAdEdyaG'
  'Ya+dxbu+4rUEe21F3n2XztDst3cPb0GIuzrT3X8bRdqo3PA5vBUkbrx94HbWycZvloeQ+Twr'
  'yTgAAAAASUVORK5CYII=',
);
final Uint8List _hourglassStrip3x = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAABJIAAABOAgMAAAAGMNTLAAAADFBMVEUAAAAAAAD///8AAADF'
  'TF0nAAAAAXRSTlMAQObYZgAABK5JREFUeNrtnEtu2zAQhqUF997oPuoNFEBDoNpnEd6HWXTP'
  'AOIpy6fMx1imkhiJPSaCAnWmUfSV85OcB7vuOZ7jOT43TgdsR7KU5nbTfqIKqYd2WzZTpcSg'
  '3Y0GyPnGMSUWcTySmf2w3Y0gI0qJEsDc7pwZUUKUeg7Q7px/54yS0G6kj+D+IwWPZNaxRR6Y'
  'SwJoUhqEPKBLQo4kKYE+okuLmijqUs/XI7rE15kiJbYoLls3TMObmXkUKRlZyrxoX5Z0Lkws'
  'OHXqstGpH8rMvvjaKEw91zlSKpSsLGndKExs0SoTJiqUrCxp3ShMgzCrY4qUCa7sV/EI92H+'
  'myj7VZrdDSUrS+bvU6MsaZkJExVKVpa0bhOm3s66TJiIUPKylAlTfuxPAwZGlvRHJkxMrItc'
  'l+IR5hNZ/CZfMTP/NfV7VWa3pORl6RClVJiIUPKylHncZUre41JhIkLJy5JWGaW462TFnrQH'
  'RykRJic4vHoEtypU6tKPmH0LpShLK7RQYtx6XCpMNChFWdJtlKwuGaJnaxqUgixlumSfpm1g'
  'zoVe5FroklKJMDHrg976THmxorGm6vbbzXRt5hxszGQp21VepuR3lZAIEwlKPbx5m/a5pMzg'
  '248kQckIT3BBKCjZAKezTSmxxSNNAi8u+KmKJJ3IA6T3bmZCUAs+l1BKcS4lqSkKlMx65hW+'
  '0iWUUtSlZN0jQWkIlOq5tAZnRNY4le7OweyWiwy6E4Ti+Px7zNalNtP7P40Fj6t1CaPk90s6'
  'yyZQoNS/8CDI4zhNu5Sm6WTm5oelNM+0KHUjhPzcy0uUZE/JBiXdn4FSD/MMYI5xVsROeba3'
  'DOENXAGSFL5js0HExT36EU7JnVa4oyTHjhqlsAdylMYdSi5HtTiPg44cJRMVMMPMESnDdiBQ'
  '8nq1RF0C9fr6Kj7MyKO/NCjVr49SqmHSohRc6bwdQCnVjkmLUpBlt+qPpS7xqEu1yO8to42r'
  '7Y+YfW5fEZZ4f045XaCEbBhoUQrbRX9OmXFK2OaTGKWz6mjnTdve2/5rr0vYQWY7Ksq2E+Vv'
  'MTPxpU8diu0K9u6FySJFKGGHYnqUuiBM0n4DoYQFWOjOJRdeO8eXQHhdQoN1raH1BzErQ7U1'
  'JTTwS4+SmUvvW9jfUfqXzyUkiUCPks1UbimkNIcSdQlJSD1SLZyszdYlN/NzSW7pSIQSltyk'
  'R4m5kEhIbTsRyilhiXKClGyoNpZJIHUCWNHFfVD6tqoDX3Ijt5IbrJoCKeAhSIk7Sr5KAuBP'
  'RQkpBqNHyelSLAXEauGQwsJveK/S93GJkLWZLaLTty3AK802SqF6C6OEFKnSo+Q9Dm1HCXWV'
  'FwqeSVHqoKgqRboG0OL5C6+PFHK3F7k1VI8jReZK3NbMQ8grlLu6AwVtxKBFiS15tXtXtw2g'
  'TT20KPVcXumSQxvEKN0nEI67YrexCW02pEbJfGO/SQ5tXKVGqWhbxoUJkOsFqHTKYy3wuDDN'
  '1Cl1V2QJv5yB3lwScK1nVyJziZou/Z2vNVpiukSLUnFlEH71Evm5VEQC8Gu8yN4Jd+Eqs69e'
  'jPao4/q1eEcu2XvU0XDF4vyk1HBd5+kJ6TluMf4DncTudTU/fLkAAAAASUVORK5CYII=',
);

/// Pick the smallest strip that meets the display density, as CSS image-set does.
Uint8List hourglassStripFor(double pixelRatio) => switch (pixelRatio) {
  <= 1 => hourglassStrip,
  <= 2 => _hourglassStrip2x,
  _ => _hourglassStrip3x,
};
