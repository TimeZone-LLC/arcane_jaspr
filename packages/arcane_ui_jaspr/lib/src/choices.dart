part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

// The shared command model emits a search field, group headings, actions
// and optional hints. Keep the field mounted while filtering the actions.
h.Component _commandContents(
  a.CommandRegion region,
  a.ArcaneTheme theme,
  _Host host,
  h.Component Function(a.Widget) render,
) {
  final content = region.child;
  final p = theme.colors.roles;
  final style = theme.controls?.buttonStyle;
  if (p == null ||
      style == null ||
      content is! a.Collection ||
      content.children.firstOrNull is! a.TextInput) {
    return render(content);
  }
  final ascii = style == a.ButtonStyleId.ascii;
  final classic = style == a.ButtonStyleId.win95;
  final comic = style == a.ButtonStyleId.neucomic;
  final print = comic || style == a.ButtonStyleId.neubrutalism;
  final modern =
      style == a.ButtonStyleId.minimalism || style == a.ButtonStyleId.shadcn;
  final items = content.children.skip(1);
  final line = print
      ? (comic ? '1.4' : '1.7')
      : modern
      ? '1.25rem'
      : '1.6';
  final edge = print
      ? (comic
            ? (p.isDark ? '#111315' : '#171717')
            : (p.isDark ? '#080808' : '#000'))
      : _color(p.border);
  final foreground = _color(p.foreground);
  final (padding, radius) = switch (style) {
    a.ButtonStyleId.ascii => ('.5rem', '0'),
    a.ButtonStyleId.win95 => ('.3rem .5rem', '0'),
    a.ButtonStyleId.neon => ('.45rem .6rem', '4px'),
    a.ButtonStyleId.shadcn => ('.375rem .5rem', '6px'),
    a.ButtonStyleId.minimalism => ('.375rem .5rem', '0'),
    _ => ('10px 14px', comic ? '1px' : '0'),
  };
  final (groupPadding, groupWeight, tracking) = switch (style) {
    a.ButtonStyleId.ascii => ('.6rem 0 0', '400', null),
    a.ButtonStyleId.win95 => ('4px 6px 2px', '700', null),
    a.ButtonStyleId.neon => ('.35rem .6rem', '700', '.05em'),
    a.ButtonStyleId.neucomic => ('4px 7px', '800', '.06em'),
    a.ButtonStyleId.neubrutalism => ('10px 14px 4px', '600', '.12em'),
    _ => ('6px 8px', '500', null),
  };

  h.Component command(a.Button action) {
    final label = action.label;
    if (label == null ||
        action.href != null ||
        action.child != null ||
        action.type != a.ButtonType.button ||
        action.loading ||
        action.semanticLabel != null) {
      return render(action);
    }
    // ArcaneCommand joins its shortcut and caption with two spaces.
    final split = label.lastIndexOf('  ');
    return _el(
      'button',
      attrs: {
        'type': 'button',
        'data-command-item': '',
        if (!action.enabled) 'disabled': '',
      },
      css: {
        'display': 'flex',
        'align-items': 'center',
        'text-align': 'start',
        'gap': ascii
            ? '1ch'
            : print
            ? '10px'
            : '8px',
        'font-family': 'inherit',
        'font-weight': print ? '600' : '400',
        'font-size': ascii ? '1rem' : '.875rem',
        'line-height': line,
        'border': print ? '2px solid transparent' : 'none',
        'border-radius': radius,
        'margin': print ? '2px 4px' : '0',
        'min-height': '0',
        'padding': padding,
        'background': 'transparent',
        'color': foreground,
        'overflow-wrap': 'anywhere',
        'transition': 'none',
        '--control-pressed': 'none',
        '--control-hover': 'none',
        '--control-push': 'none',
        '--control-lift': 'none',
        if (ascii) 'counter-increment': 'command',
      },
      events: {if (action.enabled) 'click': (_) => action.onPressed?.call()},
      children: [
        if (action.icon case final icon?) host.render(icon),
        _el(
          'span',
          css: {'flex': '1', if (ascii) 'font-size': '.875rem'},
          children: [
            h.Component.text(split < 0 ? label : label.substring(0, split)),
          ],
        ),
        if (split >= 0)
          _el(
            'kbd',
            css: {
              'font-family': 'inherit',
              'font-size': modern || print ? '.75rem' : '1rem',
              'font-weight': print ? '700' : '400',
              'max-width': '45%',
              if (modern) ...{
                'letter-spacing': '.1em',
                'color': 'var(--muted)',
              },
              if (print) ...{
                'padding': '3px 8px',
                'border': '${comic ? 1 : 2}px solid $edge',
                'border-radius': comic ? '3px' : '0',
                'background': _color(p.card),
              },
            },
            children: [h.Component.text(label.substring(split + 2))],
          ),
      ],
    );
  }

  return _el(
    'div',
    attrs: {'data-command-choices': ''},
    css: {
      'font-family': ascii
          ? _artFont
          : classic
          ? _family(theme.font)
          : 'Akzidenz-GroteskPro, sans-serif',
      '--cmd-edge': edge,
      '--cmd-field': _color(p.input),
      '--cmd-active': ascii
          ? 'transparent'
          : classic
          ? (p.isDark ? '#254f98' : _color(p.primary))
          : modern
          ? _color(p.accent)
          : _color(p.muted),
      '--cmd-active-ink': ascii
          ? _color(p.secondaryForeground)
          : classic
          ? _color(p.primaryForeground)
          : foreground,
      '--cmd-mark': _color(p.warning),
      'counter-reset': 'command',
    },
    children: [
      _el(
        'div',
        attrs: {'data-command-search': ''},
        children: [
          if (ascii)
            _el(
              'span',
              attrs: {'aria-hidden': 'true'},
              children: const [h.Component.text('⌕')],
            )
          else
            host.render(a.ArcaneIcon.search()),
          render(content.children.first),
        ],
      ),
      _el(
        'div',
        attrs: {'data-command-results': ''},
        css: {
          'display': 'flex',
          'flex-direction': 'column',
          'padding': print
              ? '10px'
              : modern
              ? '4px'
              : '0',
          if (classic) ...{
            'margin': '0 6px',
            'padding': '2px',
            'background': _color(p.input),
            'box-shadow': 'inset 0 0 0 1px var(--choice-disabled),inset 0 0 0 2px var(--ink)',
          },
        },
        children: [
          for (final item in items)
            if (item is a.Button)
              command(item)
            else if (item is a.Text && item.weight == a.FontWeight.bold)
              _el(
                'div',
                attrs: {'data-command-group': ''},
                css: {
                  'font-size': ascii || classic
                      ? '1rem'
                      : print
                      ? '11px'
                      : '.75rem',
                  'line-height': modern
                      ? '1rem'
                      : comic
                      ? '1.5'
                      : line,
                  'font-weight': groupWeight,
                  'color': ascii
                      ? _color(p.secondaryForeground)
                      : classic || comic
                      ? foreground
                      : 'var(--muted)',
                  'padding': groupPadding,
                  if (tracking != null) ...{
                    'text-transform': 'uppercase',
                    'letter-spacing': tracking,
                  },
                  if (comic) ...{
                    'align-self': 'flex-start',
                    'margin': '8px 6px 10px',
                    'border': '1px solid $edge',
                    'background': _color(p.muted),
                    'transform': 'rotate(-.8deg)',
                  },
                },
                children: [h.Component.text(item.data)],
              )
            else if (item is! a.Text || !item.muted)
              render(item),
        ],
      ),
      for (final item in items.whereType<a.Text>())
        if (item.muted)
          _el(
            'div',
            attrs: {'data-command-hints': ''},
            children: [
              h.Component.text(
                ascii ? item.data.replaceAll('   ', '\n') : item.data,
              ),
            ],
          ),
    ],
  );
}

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
    if (style == a.ButtonStyleId.win95) ...{
      '--choice-ring': dark ? 'var(--win-dark)' : 'var(--win-light)',
      '--choice-well': dark
          ? 'inset -1px -1px #8e8e8e,inset 1px 1px #1c1c1c,inset -2px -2px #646464,inset 2px 2px #000'
          : 'inset -1px -1px #fff,inset 1px 1px #808080,inset -2px -2px #dfdfdf,inset 2px 2px #000',
    },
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
      '--choice-radio-edge': dark ? '#111315' : '#171717',
      '--choice-selection': dark ? '#383d44' : '#e5dfd2',
    },
    if (style == a.ButtonStyleId.neubrutalism) ...{
      '--choice-line': dark ? '#080808' : '#000',
      '--choice-shadow': dark ? '1px 1px #080808' : '2px 2px #000',
      '--choice-hover-shadow': dark ? '2px 2px #080808' : '3px 3px #000',
      if (!theme.reducedMotion)
        '--choice-transition': '120ms cubic-bezier(.2,.8,.2,1)',
      '--track': _color(p.secondary),
      '--thumb': _color(dark ? p.foreground : p.card),
    },
  };
}

// A 12px Windows radio has stepped edges and two distinct inset bands.
// A crisp SVG mask keeps the rim sharp at fractional layout positions.
const _winMask =
    'M4 0h4v1h2v1h1v2h1v4h-1v2h-1v1H8v1H4v-1H2v-1H1V8H0V4h1V2h1V1h2z';
const _winOuter =
    'M4 0h4v1H4zM2 1h2v1H2zM8 1h2v1H8zM1 2h1v2H1zM0 4h1v4H0zM1 8h1v2H1z';
const _winInner =
    'M4 1h4v1H4zM2 2h2v1H2zM8 2h2v1H8zM2 3h1v1H2zM1 4h1v4H1zM2 8h1v2H2z';
const _winInset =
    'M9 3h1v1H9zM10 4h1v4H10zM9 8h1v1H9zM3 9h1v1H3zM8 9h2v1H8zM4 10h4v1H4z';
const _winRim =
    'M10 2h1v2H10zM11 4h1v4H11zM10 8h1v2H10zM2 10h2v1H2zM8 10h2v1H8zM4 11h4v1H4z';
const _winSvg =
    "data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 12 12' shape-rendering='crispEdges'%3E";
const _choice = '.arcane-ui .check input[data-choice]';
const _check = '$_choice[type=checkbox]:not([role=switch])';
const _inkCheck =
    '[type=checkbox]:not([role=switch]):is([data-choice=neucomic],[data-choice=neubrutalism])';
const _radio = '$_choice[type=radio]';
const _switch = '$_choice[role=switch]';
final _choiceCss =
    '''
.arcane-ui dialog:has(>div>[data-command-style]>[data-command-choices]){
  max-width:min(calc(100% - 32px),40rem)!important;
  padding:0!important;border:1px solid var(--muted)!important
}
.arcane-ui dialog>div:has(>[data-command-style]>[data-command-choices]){position:relative;gap:0!important}
.arcane-ui dialog>div:has(>[data-command-style]>[data-command-choices])>h2{
  position:absolute;clip-path:inset(50%);width:1px;height:1px;overflow:hidden
}
.arcane-ui [data-command-search]{
  display:flex;align-items:center;gap:12px;padding:0 12px;min-height:48px;
  color:var(--muted);border-bottom:1px solid var(--cmd-edge)
}
.arcane-ui [data-command-search]>[data-field]{flex:1}
.arcane-ui [data-command-search] label{
  position:absolute;clip-path:inset(50%);width:1px;height:1px;overflow:hidden
}
.arcane-ui [data-command-search] input{
  outline:none!important;box-shadow:none!important;border:none!important;
  border-radius:0!important;background:transparent!important;padding:0!important;
  width:100%;min-height:0!important;height:40px!important
}
.arcane-ui [data-command-search]:focus-within{border-color:var(--cmd-active-ink)}
.arcane-ui [data-command-results]>button:enabled:is(:hover,:focus-visible){
  background:var(--cmd-active)!important;color:var(--cmd-active-ink)!important
}
.arcane-ui [data-command-hints]{
  border-top:1px solid var(--cmd-edge);padding:10px 76px 10px 12px;
  font-size:.75rem;line-height:1.6;color:var(--muted);white-space:pre-wrap
}
.arcane-ui dialog>div>[data-command-style]:has(>[data-command-choices]) + div{
  justify-content:flex-end!important;padding:4px 8px
}
.arcane-ui dialog>div>[data-command-style]:has([data-command-hints]) + div{
  position:absolute;bottom:1px;right:0
}
.arcane-ui dialog>div>[data-command-style]:not([data-command-style=ascii]):has(>[data-command-choices]) + div button::before{
  content:none
}
.arcane-ui dialog>div>[data-command-style]:has(>[data-command-choices]) + div button{
  font:inherit!important;font-size:.75rem!important;min-height:28px!important;
  padding:0 8px!important;box-shadow:none!important
}
.arcane-ui dialog:has(>div>[data-command-style=ascii]>[data-command-choices]){
  max-width:min(calc(100% - 32px),36rem)!important;border:none!important
}
.arcane-ui [data-command-style=ascii]>[data-command-choices]{
  padding:1.4rem;line-height:1.6;--cmd-line:"${'─' * 100}"
}
.arcane-ui [data-command-style=ascii]>[data-command-choices]::before,
.arcane-ui [data-command-style=ascii]>[data-command-choices]::after{
  content:"╭─ ✦ " var(--cmd-line) / "";overflow:hidden;display:block;white-space:pre;
  color:color-mix(in srgb,var(--accent) 56%,var(--surface));user-select:none
}
.arcane-ui [data-command-style=ascii]>[data-command-choices]::after{content:"╰" var(--cmd-line) / ""}
.arcane-ui [data-command-style=ascii] [data-command-search]{display:block;border:none;padding:0}
.arcane-ui [data-command-style=ascii] .au-terminal-field{padding:0!important}
.arcane-ui [data-command-style=ascii] [data-ascii-frame]{display:none}
.arcane-ui [data-command-style=ascii] [data-command-search] input{
  height:3.2rem!important;padding:.8rem .4rem!important
}
.arcane-ui [data-command-style=ascii] [data-command-item]::before{
  content:counter(command,decimal-leading-zero) / "";color:var(--cmd-mark)
}
.arcane-ui [data-command-style=ascii] [data-command-item]:enabled:is(:hover,:focus-visible){
  text-decoration:underline;text-underline-offset:.28em
}
.arcane-ui [data-command-style=ascii] [data-command-hints]{
  font:inherit;white-space:pre-line;border:none;padding:0 4.5rem 0 0;color:inherit
}
.arcane-ui dialog>div>[data-command-style=ascii]:has([data-command-hints]) + div{
  bottom:3rem!important;right:1.4rem!important;padding:0!important
}
.arcane-ui dialog>div>[data-command-style=ascii] + div button>[data-ascii-frame]{display:none}
.arcane-ui dialog>div>[data-command-style=ascii] + div button::before{content:"[" / "";position:static}
.arcane-ui dialog>div>[data-command-style=ascii] + div button::after{content:"]" / ""}
.arcane-ui dialog:has(>div>[data-command-style=win95]>[data-command-choices]){
  max-width:min(calc(100% - 32px),35rem)!important;padding:3px!important;
  border:0!important;box-shadow:inset -1px -1px #000,inset 1px 1px var(--choice-highlight),
  inset -2px -2px var(--choice-disabled),inset 2px 2px var(--surface)
}
.arcane-ui dialog>div:has(>[data-command-style=win95]>[data-command-choices])>h2{
  position:static;clip-path:none;width:auto;height:23px;padding:2px 6px;
  background:var(--accent);color:white!important;font-size:1rem!important;line-height:19px!important;font-family:inherit!important
}
.arcane-ui [data-command-style=win95] [data-command-search]{
  padding:4px 6px 6px;min-height:0;border:0;gap:6px
}
.arcane-ui [data-command-style=win95] [data-command-search] input{
  background:var(--cmd-field)!important;height:24px!important;padding:3px 5px!important;
  box-shadow:inset 0 0 0 1px var(--choice-disabled),inset 0 0 0 2px var(--ink)!important
}
.arcane-ui [data-command-style=win95] [data-command-hints]{
  font-size:.9rem;padding:4px 74px 4px 6px;margin:6px 3px 0;color:inherit
}
.arcane-ui dialog:has(>div>[data-command-style=neon]>[data-command-choices]){
  max-width:min(calc(100% - 32px),42rem)!important;border-radius:4px!important
}
.arcane-ui [data-command-style=neon] [data-command-search]{padding:14px 16px}
.arcane-ui dialog:has(>div>:is([data-command-style=neucomic],[data-command-style=neubrutalism])>[data-command-choices]){
  border:3px solid var(--ink)!important;border-radius:0!important;max-width:min(calc(100% - 24px),40rem)!important
}
.arcane-ui :is([data-command-style=neucomic],[data-command-style=neubrutalism]) [data-command-search]{
  padding:14px 18px;border-width:3px;min-height:50px
}
.arcane-ui [data-command-style=neubrutalism] [data-command-search] input{height:17px!important}
.arcane-ui [data-command-style=neucomic] [data-command-search] input{
  border:2px solid var(--cmd-edge)!important;height:28px!important
}
.arcane-ui :is([data-command-style=neucomic],[data-command-style=neubrutalism]) [data-command-item]:enabled:is(:hover,:focus-visible){
  border-color:var(--cmd-edge)!important;box-shadow:2px 2px var(--cmd-edge)
}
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
.arcane-ui .check:has(>input[data-choice=ascii]:is([type=radio],[role=switch])){gap:1ch}
.arcane-ui .check:has(>input[data-choice=win95][role=switch]){gap:6px;line-height:1.25}
.arcane-ui .check:has(>input[data-choice=shadcn][role=switch]){line-height:1}
.arcane-ui .check:has(>input[data-choice=neucomic][role=switch]){line-height:1.5}
.arcane-ui .check:has(>input[data-choice=neubrutalism][role=switch]){line-height:1.7}
/* These styles use the label's line box as the row height on touch too.
   Preserve the 44px rows in Minimalism, ASCII and the Win95 touch layout. */
.arcane-ui .check:has(>input[type=checkbox]:is([data-choice=shadcn],[data-choice=neon])),
.arcane-ui .check:has(>input[type=checkbox]:is([data-choice=neucomic],[data-choice=neubrutalism]):not([role=switch])){min-height:0}
@media (pointer:fine),(pointer:none){
  .arcane-ui .check:has(>input[data-choice][type=radio]),
  .arcane-ui .check:has(>input:is([data-choice=minimalism],[data-choice=win95])){min-height:0}
  .arcane-ui .check:has(>input[data-choice=ascii][type=radio]){min-height:44px}
}
@media (pointer:coarse),(max-width:600px){
  .arcane-ui .check:has(>input[data-choice=win95][type=checkbox]){min-height:44px}
  $_check[data-choice=win95]{width:1.25rem;height:1.25rem}
}
.arcane-ui .check:has(>input[data-choice][type=radio]),
.arcane-ui .check:has(>input[data-choice][type=checkbox]):has(small){align-items:flex-start}
.arcane-ui .check:has(>input[data-choice=ascii][type=radio]){align-items:center}
.arcane-ui .check:has(>input[data-choice]:not([role=switch])) small{margin-top:4px;line-height:1.5}
.arcane-ui .check:has(>input:is([data-choice=ascii],[data-choice=win95]):not([role=switch])) small{margin-top:3.2px;line-height:1.4}
.arcane-ui .check:has(>input[data-choice=ascii][type=radio]) small{font-size:.9rem;margin-top:0;line-height:1.6}
.arcane-ui .check:has(>input:is([data-choice=neucomic],[data-choice=neubrutalism])[type=radio]){
  gap:.7rem;font-weight:500;line-height:1.5;padding-block:4px
}
.arcane-ui .check:has(>input[data-choice=neubrutalism][type=radio]){line-height:1.7}
.arcane-ui .check:has(>input:is([data-choice=neucomic],[data-choice=neubrutalism])[type=radio]) small{margin-top:3.2px;line-height:1.35}
.arcane-ui .check:has(>input$_inkCheck){align-items:flex-start}
.arcane-ui .check:has(>input$_inkCheck) small{line-height:1.4;color:inherit!important}
.arcane-ui .check:has(>input[data-choice=shadcn]:not([role=switch])),
.arcane-ui .check:has(>input[data-choice=minimalism][type=radio]){line-height:1}
.arcane-ui .check:has(>input[data-choice=shadcn]:not([role=switch])) small{line-height:1.6}
.arcane-ui .check:has(>input[data-choice=ascii]:not([role=switch]):disabled){color:var(--muted)}
.arcane-ui .check:has(small) input:is([data-choice=ascii],[data-choice=win95])[type=checkbox]{margin-top:2px}
.arcane-ui .check:has(>input:is([data-choice=shadcn],[data-choice=minimalism])[type=radio]) small{
  /* Keep the full prose line box on every wrapped line. The smaller text
     sits one pixel below its center on the original 16px baseline. */
  margin-top:0;line-height:1.6rem;position:relative;top:.0625rem
}
.arcane-ui .check:has(>input[data-choice=neon][type=checkbox]:not([role=switch])){align-items:flex-start}
$_check[data-choice=neon]{margin-top:1px}
.arcane-ui .check:has(>input[data-choice][role=switch]:disabled:not([data-choice=ascii],[data-choice=neon],[data-choice=win95])){color:var(--muted)}
$_choice:disabled{opacity:.5}
.arcane-ui .check:has(>input[data-choice][type=checkbox]:not([role=switch],[data-choice=ascii],[data-choice=win95]):disabled){opacity:.5}
$_check:disabled{opacity:1}
$_choice:is([data-choice=ascii],[data-choice=win95]):disabled{opacity:1}
.arcane-ui .check:has(>input[data-choice=win95]:disabled){
  opacity:1;color:var(--choice-disabled);text-shadow:1px 1px var(--choice-highlight)
}
.arcane-ui .check:has(>input[data-choice=win95]:disabled) small{color:inherit!important}
.arcane-ui .check:has(>input[type=radio]:is([data-choice=shadcn],[data-choice=win95],[data-choice=minimalism])):not(:has(small)){
  align-items:center
}
.arcane-ui .check:has(small) input[type=radio][data-choice=win95]{margin-top:3px}
$_radio[data-choice=neon]{margin-top:1px}
$_radio:is([data-choice=neucomic],[data-choice=neubrutalism]){margin-top:2px}
$_radio:disabled{opacity:1}
.arcane-ui .check:has(>input[data-choice][type=radio]:disabled:where(:not([data-choice=ascii],[data-choice=win95],[data-choice=neubrutalism]))){opacity:.5}
.arcane-ui .check:has(>input[data-choice=neucomic][type=radio]:disabled){opacity:.45}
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
  $_check[data-choice=minimalism]:checked::after{
    --tick-size:min(16px,var(--choice-size) - 2px);
    width:calc(var(--tick-size)*.36);height:calc(var(--tick-size)*.64)
  }
  $_check:is([data-choice=neon],[data-choice=shadcn]):checked::after{
    content:"${a.ArcaneIcon.check().character}" / "";position:static;transform:none;
    width:auto;height:auto;border:0;font:12px/1 ArcaneLucide
  }
  $_check[data-choice=shadcn]:checked::after{font-size:min(16px,calc(var(--choice-size) - 2px))}
  $_choice$_inkCheck:checked::after{
    content:"✓" / "";position:static;width:auto;height:auto;border:0;transform:none;
    font:900 calc(var(--choice-size)*.5 + 3px)/1 Akzidenz-GroteskPro,sans-serif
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
  $_switch[data-choice=neon]:checked{justify-content:flex-start}
  $_switch[data-choice=neon]:checked::before{transform:translateX(1.1rem)}
  $_switch[data-choice=neon]:checked:dir(rtl)::before{transform:translateX(-1.1rem)}

  $_choice[data-choice=neubrutalism]{
    border:3px solid var(--choice-edge);box-shadow:var(--choice-shadow)
  }
  $_choice[data-choice=neubrutalism]:checked{border-color:var(--choice-line)}
  $_check[data-choice=neubrutalism]:enabled:hover{
    transform:translate(-1px,-1px);box-shadow:var(--choice-hover-shadow)
  }
  @media (prefers-reduced-motion:no-preference){
    $_check[data-choice=neubrutalism]{
      transition:transform var(--choice-transition,0s),box-shadow var(--choice-transition,0s)
    }
  }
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
  $_radio[data-choice=neucomic]:checked{background:var(--choice-selection);border-color:var(--choice-radio-edge)}
  $_radio[data-choice=neucomic]:checked::after{width:10px;background:var(--ink)}

  $_choice[data-choice=win95]{
    border:none;box-shadow:var(--choice-well);color:var(--ink);
    background:var(--choice-input)
  }
  $_check[data-choice=win95]:checked{background:var(--choice-input)}
  $_check[data-choice=win95]:disabled{background:var(--choice-paper)}
  $_choice[data-choice=win95]:disabled{color:var(--choice-disabled)}
  $_radio[data-choice=win95]{
    --win-light:url("$_winSvg%3Cpath fill='%23808080' d='$_winOuter'/%3E%3Cpath d='$_winInner'/%3E%3Cpath fill='%23dfdfdf' d='$_winInset'/%3E%3Cpath fill='%23fff' d='$_winRim'/%3E%3C/svg%3E");
    --win-dark:url("$_winSvg%3Cpath fill='%231c1c1c' d='$_winOuter'/%3E%3Cpath d='$_winInner'/%3E%3Cpath fill='%23646464' d='$_winInset'/%3E%3Cpath fill='%238e8e8e' d='$_winRim'/%3E%3C/svg%3E");
    width:12px;height:12px;border-radius:0;box-shadow:none;background-image:var(--choice-ring);
    mask:url("$_winSvg%3Cpath d='$_winMask'/%3E%3C/svg%3E") 0 0 / 12px 12px no-repeat
  }
  .arcane-ui .check:has(>input[data-choice=win95][type=radio]:focus-visible){outline:1px dotted currentColor}
  $_radio[data-choice=win95]:disabled{background-color:var(--choice-paper)}
  $_radio[data-choice=win95]:checked::after{
    width:4px;
    background:linear-gradient(currentColor,currentColor) center/2px 4px no-repeat,
               linear-gradient(currentColor,currentColor) center/4px 2px no-repeat
  }
  $_switch:is([data-choice=win95],[data-choice=neucomic]){
    display:grid;place-content:center;background:transparent;border:none;box-shadow:none;
    width:44px;height:44px
  }
  $_switch[data-choice=win95]{width:24px;height:24px}
  $_switch[data-choice=win95]::before{background:var(--choice-input);box-shadow:var(--choice-well)}
  $_switch[data-choice=win95]:disabled::before{background:var(--choice-paper)}
  $_switch[data-choice=neucomic]::before{background:var(--choice-paper);border:2px solid var(--choice-line)}
  $_switch[data-choice=neucomic]:checked::before{background:var(--choice-fill)}
  $_switch[data-choice=neucomic]:checked::after{
    width:calc(var(--choice-size)*.25);height:calc(var(--choice-size)*.45)
  }
  $_switch:is([data-choice=win95],[data-choice=neucomic]):checked::after{
    top:50%;left:50%;transform:translate(-50%,-60%) rotate(45deg)
  }

  $_check[data-choice=win95]:checked::after,$_switch[data-choice=win95]:checked::after{
    top:50%;left:50%;width:12px;height:12px;border:0;transform:translate(-50%,-50%);background:currentColor;
    mask:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 7 7'%3E%3Cpath d='M0 3h1v2H0zM1 4h1v2H1zM2 5h1v2H2zM3 4h1v2H3zM4 3h1v2H4zM5 2h1v2H5zM6 1h1v2H6z'/%3E%3C/svg%3E") center/contain no-repeat
  }
  @media (pointer:coarse),(max-width:600px){
    $_check[data-choice=win95]:checked::after{width:.875rem;height:.875rem}
  }
  $_choice[data-choice=ascii]{
    display:grid;place-content:center;
    width:max-content;height:1.5em;font:1rem/1.5 ArcaneMono,monospace;white-space:pre;
    border:none;border-radius:0;background:transparent;color:var(--choice-off)
  }
  $_choice[data-choice=ascii]:checked{color:var(--choice-on);background:transparent}
  $_choice[data-choice=ascii]::before{background:none;width:auto;height:auto;direction:ltr}
  $_check[data-choice=ascii]::before{content:"[ ]" / ""}
  $_check[data-choice=ascii]:checked::before{content:"[×]" / ""}
  $_radio[data-choice=ascii]{border-radius:0}
  $_radio[data-choice=ascii]::before{content:"( )" / ""}
  $_radio[data-choice=ascii]:checked::before{content:"(●)" / ""}
  $_switch[data-choice=ascii]{height:44px}
  $_switch[data-choice=ascii]::before{content:"(●)────" / ""}
  $_switch[data-choice=ascii]:checked::before{content:"────(●)" / "";background:none}
}
''';
