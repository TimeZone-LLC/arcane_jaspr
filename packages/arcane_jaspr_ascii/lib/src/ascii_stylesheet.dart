import 'package:arcane_jaspr/stylesheets/stylesheet.dart';
import 'package:arcane_jaspr/theme/index.dart';
import 'package:arcane_jaspr_ascii/src/ascii_css.dart';
import 'package:arcane_jaspr_ascii/src/font.dart';
import 'package:arcane_jaspr_ascii/src/icons.dart';
import 'package:arcane_jaspr_ascii/src/renderers/ascii_renderers.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' show Component;

enum AsciiPalette {
  porcelain(
    0xfff7f5ef,
    0xff182031,
    0xff006b80,
    0xff6941b8,
    0xff925600,
    0xff147545,
    0xffb52a47,
  ),
  deepSpace(
    0xff090c13,
    0xffe8ecf4,
    0xff57e3f5,
    0xffb89aff,
    0xffffcb72,
    0xff75e6a4,
    0xffff8294,
  ),
  phosphorLight(
    0xffeaf8ed,
    0xff102b1d,
    0xff006336,
    0xff20634e,
    0xff54601b,
    0xff165127,
    0xff834033,
  ),
  phosphorDark(
    0xff021009,
    0xffdefee2,
    0xff61ff93,
    0xffa3ffce,
    0xffd3fc74,
    0xff42eb85,
    0xfff7ffae,
  ),
  amberLight(
    0xfffff6de,
    0xff352209,
    0xff884300,
    0xff7e4c17,
    0xff915100,
    0xff66500c,
    0xffa33212,
  ),
  amberDark(
    0xff140c04,
    0xfffff2cf,
    0xffffc254,
    0xfff79b46,
    0xffffe38d,
    0xffead17e,
    0xffff9874,
  ),
  ultravioletLight(
    0xfff7f0ff,
    0xff211237,
    0xff5137b3,
    0xff793399,
    0xff85365e,
    0xff185776,
    0xff9f285a,
  ),
  ultravioletDark(
    0xff110821,
    0xfff7ebff,
    0xffb796ff,
    0xfff689f3,
    0xffffbb92,
    0xff73dcff,
    0xffff84ae,
  ),
  monoLight(
    0xfff5f5f5,
    0xff131313,
    0xff272727,
    0xff424242,
    0xff545454,
    0xff353535,
    0xff171717,
  ),
  monoDark(
    0xff101010,
    0xfff5f5f5,
    0xffefefef,
    0xffc5c5c5,
    0xffdedede,
    0xffbcbcbc,
    0xffffffff,
  ),
  deepOceanLight(
    0xffecf8fc,
    0xff08273e,
    0xff00567c,
    0xff194c99,
    0xff865015,
    0xff006657,
    0xff9b3552,
  ),
  deepOceanDark(
    0xff031526,
    0xffe5f5ff,
    0xff44def8,
    0xff87acff,
    0xffffdb91,
    0xff4cf4cf,
    0xffff94a6,
  );

  final int background, foreground, cyan, violet, amber, green, coral;
  const AsciiPalette(
    this.background,
    this.foreground,
    this.cyan,
    this.violet,
    this.amber,
    this.green,
    this.coral,
  );
  ThemeSeed get seed => ThemeSeed(
    primary: cyan,
    background: background,
    secondary: background,
    accent: violet,
    border: foreground,
    destructive: coral,
    success: green,
    warning: amber,
    info: cyan,
    isDark: this == deepSpace || name.endsWith('Dark'),
  );
  String get variables {
    String hex(int value) => '#${value.toRadixString(16).substring(2)}';
    return '--background:${hex(background)};--foreground:${hex(foreground)};--cyan:${hex(cyan)};--violet:${hex(violet)};--amber:${hex(amber)};--green:${hex(green)};--coral:${hex(coral)};';
  }
}

enum AsciiScheme {
  original('Original', AsciiPalette.porcelain, AsciiPalette.deepSpace),
  phosphor(
    'Phosphor green',
    AsciiPalette.phosphorLight,
    AsciiPalette.phosphorDark,
  ),
  amber('Amber CRT', AsciiPalette.amberLight, AsciiPalette.amberDark),
  ultraviolet(
    'Ultraviolet',
    AsciiPalette.ultravioletLight,
    AsciiPalette.ultravioletDark,
  ),
  mono('Monochrome', AsciiPalette.monoLight, AsciiPalette.monoDark),
  deepOcean(
    'Deep ocean',
    AsciiPalette.deepOceanLight,
    AsciiPalette.deepOceanDark,
  );

  const AsciiScheme(this.label, this.light, this.dark);
  final String label;
  final AsciiPalette light, dark;
}

class AsciiLayouts extends DefaultLayoutRenderers {
  const AsciiLayouts();
  @override
  Component scaffold(ArcaneScaffoldProps props) =>
      dom.div(classes: 'ascii-scaffold', [super.scaffold(props)]);
}

class AsciiStylesheet extends ArcaneStylesheet {
  final AsciiScheme scheme;
  const AsciiStylesheet({this.scheme = AsciiScheme.original});
  @override
  String get id => 'ascii';
  @override
  String get name => 'Ascii';
  @override
  String get bodyClass => 'ascii';
  @override
  ComponentRenderers get renderers => const AsciiRenderers();
  @override
  LayoutRenderers get layouts => const AsciiLayouts();
  @override
  ThemeSeed get lightSeed => scheme.light.seed;
  @override
  ThemeSeed get darkSeed => scheme.dark.seed;
  static const _mono =
      "ArcaneMono, Hack, 'SFMono-Regular', Consolas, monospace";
  @override
  FontConfig get fonts =>
      const FontConfig(sans: _mono, heading: _mono, mono: _mono);
  @override
  RadiusConfig get radius => const RadiusConfig.sharp();
  @override
  String get fontFaces => asciiFont;
  @override
  String iconText(String identifier) => asciiIcons[identifier] ?? '◇';

  /// Scoped rules that can stay mounted when switching palettes.
  static final String sharedCss = asciiCss.trim();

  @override
  String get componentCss =>
      '''
$sharedCss
#arcane-root.arcane-theme-ascii {
  ${scheme.light.variables}
  &.dark { ${scheme.dark.variables} }
}
''';
}
