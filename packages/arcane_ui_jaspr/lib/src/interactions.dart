part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Set every interaction property at the theme boundary. A preview can use
/// another family inside the reader without inheriting its press response.
Map<String, String> _interactionStyle(a.ArcaneTheme theme) {
  final p = theme.colors;
  final comic = theme.name.toLowerCase().contains('neucomic');
  final terminal = _color(p.roles?.success ?? p.accent);
  final highlighted = _color(p.roles?.accentForeground ?? p.accent);
  const raised =
      'inset -1px -1px var(--ink),inset 1px 1px var(--surface),'
      'inset -2px -2px var(--muted),inset 2px 2px var(--face)';
  const sunken =
      'inset -1px -1px var(--surface),inset 1px 1px var(--ink),'
      'inset -2px -2px var(--face),inset 2px 2px var(--muted)';
  final style = theme.surfaceStyle;
  final bold = style == a.SurfaceStyle.bold;
  final classic = style == a.SurfaceStyle.classic;
  final move = bold && !theme.reducedMotion;
  return {
    '--face': _color(p.background),
    '--control-focus': switch (style) {
      a.SurfaceStyle.classic => '2px dotted var(--ink)',
      a.SurfaceStyle.terminal => '2px dashed var(--ring)',
      a.SurfaceStyle.plain => '2px solid var(--ring)',
      _ => '3px solid var(--ring)',
    },
    '--control-focus-offset': classic ? '-4px' : '3px',
    '--control-rest': switch (style) {
      a.SurfaceStyle.classic => raised,
      a.SurfaceStyle.bold =>
        comic ? '3px 3px var(--ink)' : '5px 5px var(--ink)',
      _ => 'none',
    },
    '--control-hover': switch (style) {
      a.SurfaceStyle.classic => raised,
      a.SurfaceStyle.bold =>
        comic ? '3px 4px var(--ink)' : '8px 8px var(--ink)',
      a.SurfaceStyle.terminal => 'inset 0 0 0 1px $highlighted',
      a.SurfaceStyle.glow => 'inset 0 0 0 1px var(--accent)',
      a.SurfaceStyle.plain => 'inset 0 0 0 1px var(--muted)',
      _ => 'inset 0 0 0 1px var(--ring)',
    },
    '--control-pressed': switch (style) {
      a.SurfaceStyle.classic => sunken,
      a.SurfaceStyle.bold ||
      a.SurfaceStyle.glow ||
      a.SurfaceStyle.plain => 'none',
      a.SurfaceStyle.terminal => 'inset 0 0 0 2px $terminal',
      a.SurfaceStyle.paper => 'inset 3px 0 var(--accent)',
      a.SurfaceStyle.outlined => 'inset 0 0 0 1px var(--ring)',
    },
    '--control-pressed-opacity': switch (style) {
      a.SurfaceStyle.glow => '.88',
      a.SurfaceStyle.outlined => '.9',
      _ => '1',
    },
    '--control-pressed-filter': style == a.SurfaceStyle.plain
        ? 'brightness(.92)'
        : 'none',
    '--control-lift': move ? (comic ? '0 -1px' : '-2px -2px') : 'none',
    '--control-push': move ? (comic ? '3px 3px' : '2px 2px') : 'none',
  };
}

// On mobile Chromium :active can start after touch release. Mirror only the
// physical hold, leaving activation and scrolling under the browser's control.
// Touch implicitly captures the pointer, including when a child icon is hit.
final _touchEvents = <String, h.EventCallback>{
  for (final type in [
    'pointerdown',
    'pointerup',
    'pointercancel',
    'lostpointercapture',
  ])
    type: (event) {
      final pointer = event as web.PointerEvent;
      if (pointer.pointerType != 'touch' || !pointer.isPrimary) return;
      final target = pointer.target as web.Element;
      if (target.closest('.arcane-ui') != pointer.currentTarget) return;
      final control = target.closest(_actions);
      if (control == null) return;
      if (type == 'pointerdown') {
        if (control.matches(_enabled)) {
          control.setAttribute('data-arcane-held', '');
        }
      } else {
        control.removeAttribute('data-arcane-held');
      }
    },
};

const _actions =
    '.arcane-ui :is(button,[role=button],summary,[data-arcane-control])';
const _enabled =
    '$_actions:not(:disabled,[aria-disabled=true],[aria-busy=true])';
const _interactionCss =
    '''
$_actions{
  -webkit-tap-highlight-color:transparent;
  -webkit-touch-callout:none;
  -webkit-user-select:none;
  user-select:none;
  touch-action:manipulation
}
.arcane-ui [data-arcane-control]:not([data-arcane-control=card],[data-arcane-control=link],[data-arcane-control=ghost]){
  box-shadow:var(--control-rest)
}
/* A child painted edge to edge covers inset shadows on the card itself.
   Repeat the ring above its content without intercepting pointer events. */
.arcane-ui [data-arcane-control=card]{position:relative;box-shadow:var(--card-shadow,none)}
.arcane-ui [data-arcane-control=card]:is(:hover,:active,[data-arcane-held])::after{
  content:"";position:absolute;inset:0;pointer-events:none;
  border-radius:inherit;box-shadow:inherit
}
@media (hover:hover){
  $_enabled:hover{box-shadow:var(--control-hover)}
}
$_enabled:is(:active,[data-arcane-held]){
  box-shadow:var(--control-pressed);
  opacity:var(--control-pressed-opacity);
  filter:var(--control-pressed-filter)
}
@media (prefers-reduced-motion:no-preference){
  $_enabled{transition:background-color var(--transition),color var(--transition),filter var(--transition-fast),opacity var(--transition-fast),box-shadow var(--transition-fast)}
  @media (hover:hover){$_enabled:hover{translate:var(--control-lift)}}
  $_enabled:is(:active,[data-arcane-held]){translate:var(--control-push)}
}
/* Text ornaments mirror the Ascii stylesheet and stay out of the label. */
.arcane-ui [data-ascii-label][data-arcane-control=primary]::after{content:"→" / ""}
.arcane-ui [data-ascii-label][data-arcane-control=secondary]::before{content:"[" / "";color:var(--ascii-secondary)}
.arcane-ui [data-ascii-label][data-arcane-control=secondary]::after{content:"]" / "";color:var(--ascii-secondary)}
@media (hover:hover){
  $_enabled[data-ascii-label]:hover{color:var(--ascii-secondary)!important}
  $_enabled[data-ascii-label][data-arcane-control=primary]:hover::after{content:"»" / ""}
}
$_enabled[data-ascii-label]:is(:active,[data-arcane-held]){color:var(--ascii-held)!important}
$_enabled[data-ascii-label][data-arcane-control=primary]:is(:active,[data-arcane-held])::after{content:"✓" / ""}
@media (forced-colors:active){
  $_enabled:is(:active,[data-arcane-held]){outline:2px solid Highlight;outline-offset:-2px}
}
''';
