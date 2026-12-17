part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

// The input itself paints the indicator. Native checked state, keyboard
// navigation, label activation and form submission remain browser-owned.
a.ButtonStyleId? _choiceSkin(a.ArcaneTheme theme) =>
    theme.colors.roles == null ? null : theme.controls?.buttonStyle;

Map<String, String> _choiceStyle(
  a.ArcaneTheme theme,
  a.ComponentSize size,
  a.ColorVariant color,
) {
  final p = theme.colors.roles!;
  final style = theme.controls!.buttonStyle!;
  final (fill, mark) = switch (color) {
    a.ColorVariant.primary => (p.primary, p.primaryForeground),
    a.ColorVariant.secondary => (p.secondary, p.secondaryForeground),
    a.ColorVariant.destructive => (p.destructive, p.destructiveForeground),
    a.ColorVariant.success => (p.success, p.successForeground),
    a.ColorVariant.warning => (p.warning, p.warningForeground),
    a.ColorVariant.info => (p.info, p.infoForeground),
  };
  final i = size.index;
  final dark = p.isDark;
  final diameter = switch (style) {
    a.ButtonStyleId.ascii => 24,
    a.ButtonStyleId.win95 => 18,
    a.ButtonStyleId.neon => const [16, 18, 22][i],
    a.ButtonStyleId.neucomic ||
    a.ButtonStyleId.neubrutalism => const [20, 24, 28][i],
    _ => const [14, 16, 20][i],
  };
  return {
    '--choice-size': '${diameter}px',
    '--choice-fill': _color(fill),
    '--choice-mark': _color(mark),
    '--choice-input': _color(p.input),
    '--choice-paper': _color(p.card),
    '--choice-edge': _color(p.border),
    if (style == a.ButtonStyleId.ascii) ...{
      '--choice-off': _color(p.primary),
      '--choice-on': _color(color == a.ColorVariant.primary ? p.success : fill),
    },
    if (style == a.ButtonStyleId.win95)
      '--choice-well': dark
          ? 'inset -1px -1px #8e8e8e,inset 1px 1px #1c1c1c,inset -2px -2px #646464,inset 2px 2px #000'
          : 'inset -1px -1px #fff,inset 1px 1px #808080,inset -2px -2px #dfdfdf,inset 2px 2px #000',
    if (style == a.ButtonStyleId.minimalism) ...{
      '--track': _color(p.muted),
      '--track-on': _color(p.accent),
      '--thumb': _color(p.mutedForeground),
      '--thumb-on': _color(color == a.ColorVariant.secondary ? mark : fill),
    },
    if (style == a.ButtonStyleId.shadcn) ...{
      '--choice-line':
          'color-mix(in srgb,var(--choice-input) ${dark ? 72 : 60}%,var(--ink))',
      '--choice-base': dark
          ? 'color-mix(in srgb,var(--choice-input) 30%,transparent)'
          : 'transparent',
      '--track': dark
          ? 'color-mix(in srgb,var(--choice-input) 80%,transparent)'
          : 'var(--choice-line)',
      '--thumb': _color(dark ? p.foreground : p.background),
      '--thumb-on': _color(dark ? mark : p.background),
    },
    if (style == a.ButtonStyleId.neon)
      '--choice-line': dark ? '#707070' : '#858585',
    if (style == a.ButtonStyleId.neucomic) ...{
      '--choice-line': dark ? '#767b83' : '#171717',
      '--choice-selection': dark ? '#383d44' : '#e5dfd2',
    },
    if (style == a.ButtonStyleId.neubrutalism) ...{
      '--choice-line': dark ? '#080808' : '#000',
      '--choice-shadow': dark ? '1px 1px #080808' : '2px 2px #000',
      '--track': _color(p.secondary),
      '--thumb': _color(dark ? p.foreground : p.card),
    },
  };
}

const _choice = '.arcane-ui .check input[data-choice]';
const _check = '$_choice[type=checkbox]:not([role=switch])';
const _radio = '$_choice[type=radio]';
const _switch = '$_choice[role=switch]';
const _choiceCss =
    '''
.arcane-ui .check:has(>input[data-choice]){
  gap:8px;min-width:var(--target);font-size:.875rem;font-weight:500;line-height:1.5
}
.arcane-ui .check:has(>input:is([data-choice=ascii],[data-choice=win95])){
  font-size:1rem;font-weight:400;line-height:1.6
}
.arcane-ui .check:has(>input:is([data-choice=neon],[data-choice=neucomic],[data-choice=neubrutalism])){
  gap:10px;font-weight:600;line-height:1.4
}
.arcane-ui .check:has(>input[data-choice=neon][role=switch]){font-weight:400}
.arcane-ui .check:has(>input[data-choice]) small{font-size:.875rem;font-weight:400}
$_choice:disabled{opacity:.5}
$_choice:focus-visible{outline-offset:3px}
@media (forced-colors:none){
  $_choice{
    appearance:none;display:grid;place-items:center;position:relative;
    width:var(--choice-size);height:var(--choice-size);
    border:1px solid var(--choice-input);border-radius:0;
    background:var(--choice-paper);color:var(--choice-mark);
    -webkit-tap-highlight-color:transparent
  }
  $_choice::before,$_choice::after{box-sizing:border-box;pointer-events:none}
  $_check:where(:not([data-choice=ascii])):checked{background:var(--choice-fill)}
  $_check:not([data-choice=ascii]):checked::after,$_switch:is([data-choice=win95],[data-choice=neucomic]):checked::after{
    content:"";position:absolute;width:calc(var(--choice-size)*.3);height:calc(var(--choice-size)*.54);
    border:solid currentColor;border-width:0 2px 2px 0;transform:translateY(-12%) rotate(45deg)
  }
  $_radio{border-radius:50%}
  $_radio:not([data-choice=ascii]):checked::after{
    content:"";width:calc(var(--choice-size)/2);aspect-ratio:1;
    border-radius:inherit;background:var(--choice-fill)
  }
  $_switch{
    display:flex;align-items:center;justify-content:flex-start;
    width:calc(var(--choice-size)*2);height:calc(var(--choice-size) + 2px);
    background:var(--track)
  }
  $_switch::before{
    content:"";flex:none;width:var(--choice-size);height:var(--choice-size);
    border-radius:inherit;background:var(--thumb)
  }
  $_switch:checked{background:var(--choice-fill);justify-content:flex-end}
  $_switch:checked::before{background:var(--thumb-on,var(--thumb))}
  $_switch[data-choice=minimalism]:checked{background:var(--track-on)}
  $_choice[data-choice=shadcn]{
    border-color:var(--choice-line);border-radius:4px;
    box-shadow:0 1px 2px #0000000d
  }
  $_choice[data-choice=shadcn]:not([role=switch]):not(:checked),
  $_radio[data-choice=shadcn]{background:var(--choice-base)}
  $_check[data-choice=shadcn]:checked{border-color:var(--choice-fill)}
  $_radio[data-choice=shadcn]{border-radius:50%}
  $_switch[data-choice=shadcn]{border-color:transparent;border-radius:8px}

  $_choice[data-choice=neon]:not([role=switch]){
    border-color:var(--choice-line);background:var(--choice-input)
  }
  $_check[data-choice=neon]{border-radius:4px}
  $_check[data-choice=neon]:checked{background:var(--choice-fill);border-color:var(--choice-fill)}
  $_radio[data-choice=neon]:checked{border:5px solid var(--choice-fill)}
  $_radio[data-choice=neon]:checked::after{content:none}
  $_switch[data-choice=neon]{width:40px;height:22.4px;border:0;padding:2px;border-radius:4px}
  $_switch[data-choice=neon]:not(:checked){background:var(--choice-edge)}
  $_switch[data-choice=neon]::before{width:16px;height:16px;border-radius:50%;background:white}

  $_choice[data-choice=neubrutalism]{
    border:3px solid var(--choice-edge);box-shadow:var(--choice-shadow)
  }
  $_choice[data-choice=neubrutalism]:checked{border-color:var(--choice-line)}
  $_switch[data-choice=neubrutalism]{
    width:calc(var(--choice-size)*4 - 24px);height:calc(var(--choice-size)*2 - 4px);padding:2px
  }
  $_switch[data-choice=neubrutalism]::before{
    width:calc(var(--choice-size)*2 - 14px);height:100%;border:2px solid var(--choice-line)
  }
  $_radio[data-choice=neubrutalism]{border-radius:0;box-shadow:none}
  $_radio[data-choice=neubrutalism]:checked{background:#ff6b6b}
  $_radio[data-choice=neubrutalism]:checked::after{width:10px;background:#000}
  $_check[data-choice=neucomic]{border:2px solid var(--choice-line);border-radius:1px}
  $_radio[data-choice=neucomic]{border:2px solid var(--choice-line)}
  $_radio[data-choice=neucomic]:checked{background:var(--choice-selection)}
  $_radio[data-choice=neucomic]:checked::after{width:10px;background:var(--ink)}

  $_choice[data-choice=win95]{
    border:none;box-shadow:var(--choice-well);color:var(--ink);
    background:var(--choice-input)
  }
  $_check[data-choice=win95]:checked{background:var(--choice-input)}
  $_check[data-choice=win95]:disabled{background:var(--choice-paper)}
  $_radio[data-choice=win95]{width:12px;height:12px}
  $_radio[data-choice=win95]:checked::after{width:4px;background:var(--ink)}
  $_switch:is([data-choice=win95],[data-choice=neucomic]){
    display:grid;place-content:center;background:transparent;border:none;box-shadow:none;
    width:44px;height:44px
  }
  $_switch[data-choice=win95]{width:24px;height:24px}
  $_switch[data-choice=win95]::before{background:var(--choice-input);box-shadow:var(--choice-well)}
  $_switch[data-choice=neucomic]::before{background:var(--choice-paper);border:2px solid var(--choice-line)}
  $_switch[data-choice=neucomic]:checked::before{background:var(--choice-fill)}
  $_switch[data-choice=neucomic]:checked::after{
    width:calc(var(--choice-size)*.25);height:calc(var(--choice-size)*.45)
  }
  $_switch:is([data-choice=win95],[data-choice=neucomic]):checked::after{
    top:50%;left:50%;transform:translate(-50%,-62%) rotate(45deg)
  }

  $_choice[data-choice=ascii]{
    display:grid;place-content:center;
    width:3ch;height:1.5em;font:1rem/1.5 ArcaneMono,monospace;white-space:pre;
    border:none;background:transparent;color:var(--choice-off)
  }
  $_choice[data-choice=ascii]:checked{color:var(--choice-on);background:transparent}
  $_choice[data-choice=ascii]::before{background:none;width:auto;height:auto;direction:ltr}
  $_check[data-choice=ascii]::before{content:"[ ]" / ""}
  $_check[data-choice=ascii]:checked::before{content:"[×]" / ""}
  $_radio[data-choice=ascii]::before{content:"( )" / ""}
  $_radio[data-choice=ascii]:checked::before{content:"(●)" / ""}
  $_switch[data-choice=ascii]{width:7ch;height:44px}
  $_switch[data-choice=ascii]::before{content:"(●)────" / ""}
  $_switch[data-choice=ascii]:checked::before{content:"────(●)" / "";background:none}
}
''';
