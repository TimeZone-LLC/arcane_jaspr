part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

_MenuSkin _classicMenuSkin(
  a.ArcaneTheme theme, {
  required bool bar,
  required bool contextual,
}) {
  final ascii = theme.controls?.buttonStyle == a.ButtonStyleId.ascii;
  final dropdown = !bar && !contextual;
  final terminalContext = ascii && contextual;
  final minimum = ascii
      ? 200
      : bar
      ? 180
      : 160;
  final p = theme.colors.roles!;
  final dark = p.isDark;
  final shadow = dark ? '#1c1c1c' : '#808080';
  final rim = dark ? '#646464' : '#dfdfdf';
  const highlight = 'var(--choice-highlight)';
  final ink = _color(p.popoverForeground);
  final selection = dark && p.primary == 0xff000080
      ? '#254f98'
      : _color(p.primary);

  return _MenuSkin(
    panel: {
      'width': dropdown ? '420px' : 'max-content',
      if (!dropdown) 'min-width': 'min(${minimum}px, calc(100vw - 16px))',
      'max-width': 'calc(100vw - 16px)',
      'padding': ascii ? '1.4rem' : '2px',
      'border': 'none',
      'border-radius': '0',
      'background': _color(p.popover),
      'color': ink,
      'font-family': ascii
          ? _artFont
          : dark
          ? 'Akzidenz-GroteskPro, sans-serif'
          : _family('Pixelated MS Sans Serif'),
      'font-size': '1rem',
      'font-weight': '400',
      'line-height': '1.6',
      if (ascii)
        '--menu-rule':
            'color-mix(in srgb,${_color(p.primary)} 56%,${_color(p.background)})'
      else
        'box-shadow':
            'inset -1px -1px #000,inset 1px 1px $rim,inset -2px -2px $shadow,inset 2px 2px $highlight',
    },
    separator: ascii
        ? {
            if (!dropdown) 'display': 'none',
            'overflow': 'hidden',
            'white-space': 'pre',
            'color': 'var(--menu-rule)',
          }
        : {
            'height': '2px',
            'margin': '3px 2px',
            'box-shadow': 'inset 0 1px $shadow,inset 0 2px $highlight',
          },
    hover: ascii ? 'transparent' : selection,
    hoverInk: ascii
        ? _color(p.secondaryForeground)
        : _color(p.primaryForeground),
    row: (item, checked, destructive) => {
      'gap': ascii ? '10px' : '.5rem',
      'min-height': ascii
          ? (dropdown ? '0' : '44px')
          : (contextual ? '0' : 'var(--win95-command-height, 0px)'),
      'padding': switch ((ascii, bar, contextual)) {
        (false, _, _) => '2px 22px 2px 8px',
        (true, true, _) => '8px 10px',
        (true, _, true) => '.4rem .7rem',
        _ => '8px 12px',
      },
      if (terminalContext)
        'align-items': 'flex-start'
      else if (checked != null)
        'padding-inline-start': ascii ? '36px' : '24px',
      'font-family': 'inherit',
      'font-size': ascii && !contextual ? '.875rem' : '1rem',
      'font-weight': '400',
      'line-height': ascii ? '1.6' : '1.5',
      'text-decoration': 'none',
      'border': 'none',
      'border-radius': '0',
      'background': 'transparent',
      'color': ascii && dropdown && destructive ? _color(p.destructive) : ink,
      'cursor': ascii && (!bar || checked != null) ? 'pointer' : 'default',
      if (!item.enabled) ...{
        'color': ascii ? _color(p.mutedForeground) : 'var(--choice-disabled)',
        'opacity': ascii && !contextual ? '.5' : '1',
        'pointer-events': 'none',
        if (!ascii) 'text-shadow': '1px 1px $highlight',
      },
    },
    indicators: (checked, radio) => [
      if (checked)
        _el(
          'span',
          attrs: {'aria-hidden': 'true'},
          css: {
            'position': 'absolute',
            // Context checks sit in the panel gutter, outside the row.
            'inset-inline-start': terminalContext
                ? 'calc(6px - 1.4rem)'
                : ascii && bar
                ? '10px'
                : '6px',
            if (ascii)
              'color': contextual ? 'currentColor' : ink
            else ...{
              'inset-block': '0',
              'margin-block': 'auto',
              if (radio) ...{
                'width': '6px',
                'height': '6px',
                'background':
                    'linear-gradient(currentColor,currentColor) 2px 0/2px 6px no-repeat,'
                    'linear-gradient(currentColor,currentColor) 1px 1px/4px 4px no-repeat,'
                    'linear-gradient(currentColor,currentColor) 0 2px/6px 2px no-repeat',
              } else ...{
                'width': '7px',
                'height': '7px',
                'background': 'currentColor',
                'mask':
                    'url("data:image/svg+xml,%3Csvg xmlns=\'http://www.w3.org/2000/svg\' viewBox=\'0 0 7 7\'%3E'
                    '%3Cpath d=\'M0 3h1v2H0zM1 4h1v2H1zM2 5h1v2H2zM3 4h1v2H3zM4 3h1v2H4zM5 2h1v2H5zM6 1h1v2H6z\'/%3E'
                    '%3C/svg%3E") 0 0/7px 7px no-repeat',
              },
            },
          },
          children: [
            if (ascii)
              _el(
                'span',
                css: {
                  'display': 'inline-grid',
                  'place-items': 'center',
                  'min-width': '1em',
                  'line-height': '1',
                  'font-size': radio ? '16px' : '12px',
                },
                children: [h.Component.text(radio ? '●' : '✓')],
              ),
          ],
        ),
    ],
  );
}

h.Component _asciiMenuRule(String edge) =>
    _el('span', attrs: {'aria-hidden': 'true', 'data-menu-rule': edge});

final _classicMenuCss =
    '''
.arcane-ui [data-menu-style=ascii]{--menu-line:"${'─' * 160}"}
.arcane-ui [data-menu-rule]{
  display:grid;grid-template-columns:minmax(0,1fr) auto;contain:inline-size;
  white-space:pre;color:var(--menu-rule);user-select:none
}
.arcane-ui [data-menu-rule]::before{overflow:hidden}
.arcane-ui [data-menu-rule=top]::before{content:"╭─ ✦ " var(--menu-line) / ""}
.arcane-ui [data-menu-rule=top]::after{content:"╮" / ""}
.arcane-ui [data-menu-rule=bottom]::before{content:"╰" var(--menu-line) / ""}
.arcane-ui [data-menu-rule=bottom]::after{content:"╯" / ""}
.arcane-ui [data-menu-style=ascii]>[role=separator]::before{content:var(--menu-line) / ""}
.arcane-ui [data-menu-style=ascii]:not([data-context-panel],[data-menubar-panel])>:is([aria-checked],[aria-selected]):enabled:is(:hover,:focus-visible){
  text-decoration:underline!important;text-underline-offset:.28em
}
.arcane-ui [data-menu-style=win95] [role^=menuitem] :is(kbd,small,svg){color:inherit!important}
''';
