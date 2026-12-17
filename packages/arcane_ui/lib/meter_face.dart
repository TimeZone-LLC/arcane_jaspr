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
                          height: line,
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
                    height: classic ? 1.2 : line,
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

// The original Win95 26px hourglass frames share a strip so hosts can
// stop on the first frame when the user disables animation.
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
final Uint8List hourglassStrip = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAYYAAAAaCAYAAACzU/tpAAADT0lEQVR42u2dy3LkIAxFLdf8'
  '/y9rNu0JoXkjMTY+tyqVLDochN1cEGAfB0IIIYQQQuif9PNDnB9JpZBeyWBl4cCBA2clJ8eb'
  'KevuptAc559qaVq/TiLzbQkHDhw4izl6cT5l7WoKV2xhvFqKlxkDHDhwXskJTUFVdzcHvWJs'
  'MUNpbbwG5xYL54YDBw4cZ86XKRjW/bamEMZYM4ezyY4/U7bcb/M5z2KO5RTYa2qNELLtJGNT'
  'CFJYurspXH1SLt6zNd8XFhhPSaw70dWc3E3ixcFMMVd0P1Mw3vmjNysr+51KmcPZsxjk3VnD'
  'eQ7H+cv1ZXKrOJgbpjCx1lHq2GsdfM9nh9drrrhVtThzOHtu5lSnY3Wzw4HzFo6HWdTK9eJ4'
  'mZ8xR1P5da8tsHHne/0UDEdzn58cEEmp/eJsRlgXaW3UVAWDAsXK3eDAgQPHmKMD22DFavdP'
  'pe7FOA12S+nAgEfOVtcp5LCt5sdSGem4cIiHeHaMZ7d2m+TIz7/LSBpGLVOx8Slk4zRptt6X'
  '0WRmMhL+PnsvUjT1sE6aivNNTTzE84p4dms3A86oOehh/NiM0AhypjCQkhuqazQbkeaTzwgh'
  'tJnkc/K3+9R17cSwxcnuTO5/+NxHWE6izCTkHMn3VRZSTPKKUY7OjUM8xLNjPLRb0wxCEn+3'
  'dOg6W49r8XfCFLTnMGBvzGfvxYm2N1neDMmbwJtDPMSzYzy7tVsmR2+Wrjqi1FWpY541h3gE'
  'H2/Lbtg5NWoKzam4s/fiZP5Wrx0I3hziIZ4d49mt3ZzN4av8eNSe6sAnt+H+GrGnDvb2nCmy'
  '1jn7lEOrFXU4cOA8jxN3TE/jtB5qC80iYkvrgcnM4rnkDqq2jP47zEFNjQEhdDzqBPTKk9ye'
  'o9bVnFon3/pk0miRO05NSWn3VcejbSRMFza0jWAML+wMdux0/gdnxbOsPDu5kZQEnL5ZTMUU'
  '5Egv8tYWuKXjs6Pm8GxjWN2J7jqy8uClvqTWnFxnsILjcZ3g3JuT62xTqZ3Fj+VuMpSSOYzW'
  'lxf1wIED53jxqz2bH6Nx83c1mL54iFd7woED57Wcjldh3v0FPiIiGu2oEvOn7zESgQMHDjMG'
  'V8ZBvRFC6Flye0kO9UYIIfQo/QUCFbCYxUQ9OwAAAABJRU5ErkJggg==',
);
