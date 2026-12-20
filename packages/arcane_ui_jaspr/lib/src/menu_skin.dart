part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Presentation of an open menu. The host retains ownership of focus,
/// navigation, checked state and the popover's viewport placement.
class _MenuSkin {
  final Map<String, String> panel, separator;
  final Map<String, String> Function(
    a.ArcaneMenuItem item,
    bool? checked,
    bool destructive,
  )
  row;
  final List<h.Component> Function(bool checked, bool radio) indicators;
  final String? hover, hoverInk;

  const _MenuSkin({
    required this.panel,
    required this.separator,
    required this.row,
    required this.indicators,
    this.hover,
    this.hoverInk,
  });

  static _MenuSkin? forTheme(a.ArcaneTheme theme, a.ArcaneDropdownMenu menu) {
    final bar = menu.inMenubar;
    final contextual = menu is a.ArcaneContextMenu;
    if (theme.colors.roles == null) return null;
    return switch (theme.controls?.buttonStyle) {
      a.ButtonStyleId.ascii || a.ButtonStyleId.win95 => _classicMenuSkin(
        theme,
        bar: bar,
        contextual: contextual,
      ),
      a.ButtonStyleId.neucomic || a.ButtonStyleId.neubrutalism =>
        _printMenuSkin(theme, bar: bar, contextual: contextual),
      a.ButtonStyleId.minimalism ||
      a.ButtonStyleId.shadcn ||
      a.ButtonStyleId.neon => _modernMenuSkin(
        theme,
        bar: bar,
        contextual: contextual,
      ),
      null => null,
    };
  }
}

_MenuSkin _modernMenuSkin(
  a.ArcaneTheme theme, {
  required bool bar,
  required bool contextual,
}) {
  final style = theme.controls!.buttonStyle;
  final minimal = style == a.ButtonStyleId.minimalism;
  final neon = style == a.ButtonStyleId.neon;
  final dropdown = !bar && !contextual;
  final compact = neon && contextual;
  final p = theme.colors.roles!;
  final edge = _color(p.border);
  final ink = _color(p.popoverForeground);
  return _MenuSkin(
    panel: {
      if (neon) ...{
        'width': 'max-content',
        'min-width': bar
            ? '200px'
            : compact
            ? '0'
            : '10rem',
        'padding': '.35rem',
        '--menu-card': _color(p.card),
        'background': dropdown
            ? 'color-mix(in srgb, var(--menu-card) 78%, transparent)'
            : 'var(--menu-card)',
        'backdrop-filter': 'blur(18px)',
        '-webkit-backdrop-filter': 'blur(18px)',
        'box-shadow': '0 18px 48px rgba(0,0,0,.32)',
      } else ...{
        'width': 'max-content',
        'min-width': bar ? '12rem' : '8rem',
        'padding': '.25rem',
        'background': _color(p.popover),
        'box-shadow': minimal
            ? '0 0 0 1px color-mix(in srgb, $edge 45%, transparent)'
            : '0 4px 6px rgba(0,0,0,.1),0 2px 4px rgba(0,0,0,.06)',
      },
      'max-width': 'calc(100vw - 2rem)',
      'border': '1px solid ${minimal && contextual ? _color(p.input) : edge}',
      if (p.isDark) '--menu-danger-mix': '20%',
      'border-radius': minimal
          ? '0'
          : neon
          ? '4px'
          : '8px',
      'color': ink,
      'overflow-x': 'hidden',
    },
    separator: {
      'height': neon && !dropdown ? '0' : '1px',
      'background': edge,
      'margin': neon ? (dropdown ? '.35rem 0' : '0') : '.25rem -.25rem',
    },
    row: (item, checked, destructive) => {
      'min-height': minimal ? 'var(--minimalism-touch-height, 2rem)' : '0',
      'padding': compact
          ? '0'
          : neon
          ? (bar ? '8px 10px' : '8px 12px')
          : '.375rem .5rem',
      if (checked != null)
        'padding-left': compact
            ? '1rem'
            : neon
            ? '36px'
            : '2rem',
      if (dropdown && checked == null && minimal)
        'font-family': 'Hack, monospace',
      if (dropdown && checked == null && neon)
        'font-family': 'Arial, sans-serif',
      'font-size': compact ? '1rem' : '.875rem',
      'line-height': neon
          ? (dropdown && checked == null ? 'normal' : '1.6')
          : '1.25rem',
      'font-weight': '400',
      'color': destructive ? _color(p.destructive) : ink,
      'background': 'transparent',
      'border': 'none',
      'border-radius': minimal || compact
          ? '0'
          : neon
          ? '4px'
          : '6px',
      if (!item.enabled) 'opacity': '.5',
    },
    indicators: (checked, radio) => [
      if (checked)
        if (minimal)
          _el(
            'span',
            attrs: {'aria-hidden': 'true', 'data-minimal-indicator': ''},
          )
        else
          _el(
            'span',
            attrs: {'aria-hidden': 'true'},
            css: {
              'position': 'absolute',
              'left': compact
                  ? '0'
                  : neon
                  ? '12px'
                  : '.5rem',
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
                    (radio ? a.ArcaneIcon.dot() : a.ArcaneIcon.check())
                        .character,
                  ),
                ],
              ),
            ],
          ),
    ],
    hover: neon
        ? 'color-mix(in srgb, ${_color(p.primary)} 14%, transparent)'
        : _color(p.accent),
    hoverInk: neon
        ? (p.isDark ? '#34d399' : '#065f46')
        : _color(p.accentForeground),
  );
}

const _menuSkinCss = '''
@supports (width:calc-size(max-content,round(up,size,1px))) {
  .arcane-ui [data-menu-intrinsic]{width:calc-size(max-content,round(up,size,1px))!important}
}
.arcane-ui [data-menu-style] > [data-menu-index]{
  --control-lift:none;--control-push:none;--control-hover:none;--control-pressed:none;
  --control-pressed-opacity:1;--control-pressed-filter:none;
}
.arcane-ui [data-menu-hover]:where(:not([data-menu-style=neon])) > [data-menu-index]:not(:disabled,[disabled]):is(:hover,:focus-visible),
.arcane-ui [data-menu-style=neon] > :is([aria-checked],[aria-selected]):not(:disabled,[disabled]):is(:hover,:focus-visible) {
  background:var(--menu-hover)!important;color:var(--menu-hover-ink)!important
}
.arcane-ui :is([data-menu-style=shadcn],[data-menu-style=minimalism]) > [data-menu-destructive]:not(:disabled):is(:hover,:focus-visible){
  background:color-mix(in srgb,var(--menu-danger) var(--menu-danger-mix,10%),transparent)!important;
  color:var(--menu-danger)!important
}
@media(prefers-reduced-transparency:reduce){
  .arcane-ui [data-menu-style=neon]{
    background:var(--menu-card)!important;backdrop-filter:none!important;-webkit-backdrop-filter:none!important
  }
}
''';
