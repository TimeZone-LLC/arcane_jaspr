part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

_MenuSkin _printMenuSkin(
  a.ArcaneTheme theme, {
  required bool bar,
  required bool contextual,
}) {
  final comic = theme.controls?.buttonStyle == a.ButtonStyleId.neucomic;
  final palette = theme.colors.roles!;
  final dark = palette.isDark;
  final line = comic
      ? (dark ? '#111315' : '#171717')
      : (dark ? '#080808' : '#000');
  final control = comic ? (dark ? '#767b83' : line) : _color(palette.border);
  final ink = _color(palette.foreground);
  final selected = comic
      ? (dark ? '#383d44' : '#e5dfd2')
      : _color(palette.muted);
  final lift = comic ? 'none' : (dark ? '1px 1px $line' : '2px 2px $line');
  const family = 'Akzidenz-GroteskPro, sans-serif';

  return _MenuSkin(
    panel: {
      if (bar || contextual) ...{
        'width': 'max-content',
        'min-width': bar
            ? 'min(200px, 100vw - 16px)'
            : 'min(180px, 100vw - 16px)',
      } else
        'width': '420px',
      'max-width': 'calc(100vw - 16px)',
      'padding': '6px',
      'overflow-x': 'hidden',
      'scrollbar-width': 'thin',
      'scrollbar-color':
          '${_color(palette.primary)} ${_color(palette.background)}',
      'font-family': family,
      'line-height': comic ? '1.5' : '1.7',
      'background': comic && !dark
          ? 'color-mix(in srgb, ${_color(palette.card)} 92%, #d7c7a4)'
          : _color(palette.card),
      'color': ink,
      'border': comic ? '2px solid $line' : '3px solid $line',
      'border-radius': '0',
      'box-shadow': comic
          ? '2px 2px ${dark ? '#55534d' : '#ded5c3'}, 3px 3px $line'
          : (dark ? '4px 4px $line' : '8px 8px $line'),
      '--print-menu-edge': comic ? control : line,
      '--print-menu-lift': lift,
      if (!theme.reducedMotion) ...{
        '--print-menu-enter': comic
            ? '220ms cubic-bezier(.18,.85,.3,1)'
            : '180ms cubic-bezier(.2,.8,.3,1)',
        '--print-menu-distance': comic ? '-3px' : '6px',
        '--print-menu-pop': comic ? '1' : '1.01',
        '--print-menu-state': comic ? '180ms' : '160ms',
      },
    },
    separator: {'height': '2px', 'background': line, 'margin': '4px 0'},
    row: (item, checked, destructive) {
      // Only the dropdown's plain commands used native button metrics.
      // The other lists leave both margins inside the panel.
      final action = !bar && !contextual && checked == null;
      final on = checked == true && !contextual;
      return {
        'width': action ? '100%' : 'calc(100% - 8px)',
        'min-height': '0',
        'margin': '2px 4px',
        'padding': checked != null
            ? '8px 12px 8px 36px'
            : bar
            ? '8px 10px'
            : '8px 12px',
        'gap': '10px',
        'font-family': comic || !action ? family : 'Arial',
        'font-size': '.875rem',
        'font-weight': comic && on ? '800' : '600',
        'line-height': comic ? '1.4' : (action ? 'normal' : '1.7'),
        'letter-spacing': 'normal',
        'text-decoration': 'none',
        'color': ink,
        'background': on ? selected : 'transparent',
        '--print-menu-fill': _color(palette.muted),
        'border': '2px solid ${on ? control : 'transparent'}',
        'border-radius': comic ? '1px' : '0',
        if (on && !comic) ...{
          'transform': 'translate(-1px,-1px)',
          'box-shadow': lift,
        },
        if (!item.enabled) ...{
          'opacity': comic && !contextual ? '.45' : '.5',
          'cursor': 'not-allowed',
        },
      };
    },
    indicators: (checked, radio) => [
      if (checked)
        _el(
          'span',
          attrs: {'aria-hidden': 'true'},
          css: {
            'position': 'absolute',
            'left': '12px',
            'color': _color(palette.primary),
          },
          children: [
            _el(
              'span',
              css: {
                'display': 'inline-block',
                'font': '${radio ? 16 : 12}px/1 ArcaneLucide',
              },
              children: [
                h.Component.text(
                  (radio ? a.ArcaneIcon.dot() : a.ArcaneIcon.check()).character,
                ),
              ],
            ),
          ],
        ),
    ],
  );
}

const _printMenuCss = '''
@keyframes arcane-print-menu-enter {
  from {opacity:0;translate:0 var(--print-menu-distance);scale:.96}
  70% {opacity:1;translate:0 0;scale:var(--print-menu-pop)}
  to {opacity:1;translate:0 0;scale:1}
}
@media (prefers-reduced-motion:no-preference) {
  .arcane-ui :is([data-menu-style=neucomic],[data-menu-style=neubrutalism]){
    transform-origin:center top;
    animation:arcane-print-menu-enter var(--print-menu-enter,0s)
  }
  .arcane-ui :is([data-menu-style=neucomic],[data-menu-style=neubrutalism]) > [role^=menuitem]{
    transition-property:color,background-color;
    transition-duration:var(--print-menu-state,0s);
    transition-timing-function:cubic-bezier(.2,.75,.25,1)
  }
}
.arcane-ui :is([data-menu-style=neucomic],[data-menu-style=neubrutalism])
  > [role^=menuitem]:not(:disabled):is(:hover,:focus-visible){
  border-color:var(--print-menu-edge)!important;
  box-shadow:var(--print-menu-lift);
  transform:translate(-1px,-1px);
  background:var(--print-menu-fill)!important
}
''';
