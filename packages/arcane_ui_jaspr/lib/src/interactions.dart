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
    '--card-push': move ? '2px 2px' : 'none',
  };
}

Map<String, String> _buttonFace(a.ButtonFace f, a.ArcaneTheme theme) {
  final dark = theme.colors.roles!.isDark;
  final high = dark ? '#8e8e8e' : '#fff';
  final low = dark ? '#1c1c1c' : '#808080';
  final mid = dark ? '#646464' : '#dfdfdf';
  String shadow(double offset) {
    if (f.classic) {
      return 'inset -1px -1px #000,inset 1px 1px $high,'
          'inset -2px -2px $low,inset 2px 2px $mid';
    }
    if (f.shadcn && !f.ghost) return '0 1px 2px rgb(0 0 0 / 5%)';
    if (offset == 0) return 'none';
    return '${offset}px ${offset}px ${_color(f.shadowColor)}';
  }

  return {
    'display': 'inline-flex',
    'position': 'relative',
    'align-items': 'center',
    'justify-content': 'center',
    'min-height': f.classic
        ? 'var(--win95-command-height, ${_px(f.height)})'
        : f.style == a.ButtonStyleId.minimalism
        ? 'var(--minimalism-touch-height, ${_px(f.height)})'
        : _px(f.height),
    'padding': '0 ${_px(f.paddingX)}',
    'gap': f.terminal
        ? '${f.gapCh}ch'
        : f.classic
        ? '6.4px'
        : '8px',
    'font-family': '${_family(f.font)}, sans-serif',
    'font-size': '${f.size / 16}rem',
    'font-weight': f.weight.toString(),
    'line-height': '${f.lineHeight / f.size}',
    'letter-spacing': f.tracking == 0 ? 'normal' : _px(f.tracking),
    'text-transform': f.uppercase ? 'uppercase' : 'none',
    'overflow-wrap': 'anywhere',
    'background': _color(f.fill),
    'color': _color(f.ink),
    'border-radius': _px(f.radius),
    'border': f.borderWidth == 0
        ? 'none'
        : '${_px(f.borderWidth)} solid ${_color(f.border)}',
    '--button-hover-fill': _color(f.hoverFill),
    '--button-hover-edge': _color(f.hoverBorder),
    '--button-hover-ink': _color(f.hoverInk),
    '--button-held-ink': _color(f.heldInk),
    '--control-rest': f.classic && f.ghost
        ? 'inset -1px -1px $low,inset 1px 1px $high'
        : shadow(f.shadowOffset),
    '--control-hover': shadow(f.hoverShadowOffset),
    '--control-pressed': f.classic
        ? 'inset -1px -1px $high,inset 1px 1px #000,inset -2px -2px $mid,inset 2px 2px $low'
        : shadow(0),
    if (f.shadcn) '--control-pressed-opacity': '1',
    if (f.ghost || f.comic && f.shadowOffset == 0) ...{
      '--control-lift': 'none',
      '--control-push': 'none',
    },
    if (f.terminal) ...{
      '--ascii-secondary': _color(f.hoverInk),
      '--ascii-held': _color(f.heldInk),
    },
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

// Keep the anchor or button mounted so presses, pointer capture and focus
// survive a change of face. Touch has no persistent hover after release.
class _FeedbackCard extends h.StatefulComponent {
  final h.Component Function(bool, Map<String, h.EventCallback>) builder;
  const _FeedbackCard(this.builder);

  @override
  h.State<_FeedbackCard> createState() => _FeedbackCardState();
}

class _FeedbackCardState extends h.State<_FeedbackCard> {
  bool showing = false;

  void show(bool value) {
    if (mounted && showing != value) setState(() => showing = value);
  }

  @override
  h.Component build(h.BuildContext context) => component.builder(showing, {
    'pointerenter': (e) {
      if ((e as web.PointerEvent).pointerType != 'touch') show(true);
    },
    'pointerleave': (_) => show(false),
    'pointerdown': (e) {
      if ((e as web.PointerEvent).isPrimary) show(true);
    },
    'pointerup': (e) {
      if ((e as web.PointerEvent).pointerType == 'touch') show(false);
    },
    'pointercancel': (_) => show(false),
  });
}

const _actions =
    '.arcane-ui :is(button,[role=button],summary,[data-arcane-control])';
const _enabled =
    '$_actions:not(:disabled,[aria-disabled=true],[aria-busy=true],[data-select-trigger])';
final _interactionCss =
    '''
$_actions{
  -webkit-tap-highlight-color:transparent;
  -webkit-touch-callout:none;
  -webkit-user-select:none;
  user-select:none;
  touch-action:manipulation
}
.arcane-ui [data-button-style=win95][data-arcane-control=ghost],
.arcane-ui [data-arcane-control]:not([data-arcane-control=card],[data-arcane-control=link],[data-arcane-control=ghost]){
  box-shadow:var(--control-rest)
}
/* A child painted edge to edge covers inset shadows on the card itself.
   Repeat the ring above its content without intercepting pointer events. */
.arcane-ui [data-arcane-control=card]{position:relative;box-shadow:var(--card-shadow,none)}
/* Only the middle action fills the tile. The outer border shows its active
   state, while controls in the header and footer keep their own feedback. */
.arcane-ui [data-flexi-card] > div{flex:1 0 auto}
.arcane-ui [data-flexi-card] > div > [data-arcane-control=card]{
  display:flex!important;flex-direction:column;flex:1 0 auto;
  --control-hover:none;--control-pressed:none;--control-lift:none;--card-push:none
}
.arcane-ui [data-custom-feedback]{
  --control-hover:none;--control-pressed:none;--control-lift:none;--card-push:none;
  --control-pressed-opacity:1;--control-pressed-filter:none
}
.arcane-ui [data-custom-feedback]>:first-child{pointer-events:none}
@media (prefers-reduced-motion:no-preference){
  .arcane-ui [data-custom-feedback]>:first-child{
    translate:var(--feedback-offset,0) var(--feedback-offset,0)
  }
}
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
  $_enabled[data-arcane-control=card]:is(:active,[data-arcane-held]){translate:var(--card-push)}
}
/* Keep the visual face compact. The transparent area remains tappable. */
.arcane-ui [data-button-style]:not([data-ascii-label])::before{
  content:"";position:absolute;left:0;right:0;top:50%;transform:translateY(-50%);
  height:max(100%,var(--target))
}
@media (hover:hover){
  $_enabled[data-button-style]:hover{
    background-color:var(--button-hover-fill)!important;
    border-color:var(--button-hover-edge)!important;
    color:var(--button-hover-ink)!important
  }
}
$_enabled[data-button-style]:is(:active,[data-arcane-held]){
  color:var(--button-held-ink)!important;
  background-color:var(--button-hover-fill)!important;
  border-color:var(--button-hover-edge)!important
}
@media (hover:none) and (pointer:coarse){
  .arcane-ui{--minimalism-touch-height:2.75rem}
}
@media (pointer:coarse),(max-width:600px){
  .arcane-ui{--win95-command-height:44px}
}
.arcane-ui [data-ascii-frame]{
  --tl:"+";--tr:"+";--bl:"+";--br:"+";--across:"${'┄' * 160}";--down:"${'│' * 24}";
  position:absolute;inset:0;overflow:hidden;pointer-events:none;
  font:400 16px/1 ArcaneMono,monospace;direction:ltr;text-align:left;white-space:pre
}
.arcane-ui [data-ascii-dotted]>[data-ascii-frame]{
  --tl:"╭── ✧ ";--tr:"╮";--bl:"╰── +";--br:"╯";--across:"${'┄' * 360}";--down:"${'┊' * 360}";
  color:color-mix(in srgb,var(--frame-primary) 56%,transparent);user-select:none;letter-spacing:0
}
.arcane-ui [data-ascii-dotted]:focus-within>[data-ascii-frame]{color:var(--frame-secondary)}
.arcane-ui [data-ascii-dotted]>[data-ascii-frame]>[data-edge=right]::after{
  content:"✦";position:absolute;top:28%;left:0;color:var(--frame-mark)
}
@keyframes arcane-rail {to{top:calc(100% - 1em)}}
@media (prefers-reduced-motion:no-preference){
  .arcane-ui .arcane-rail>[data-ascii-frame]>[data-edge=right]::after{
    animation:arcane-rail calc(16s / var(--rail-speed)) steps(16) infinite alternate paused
  }
  .arcane-ui .arcane-rail[data-motion-visible]>[data-ascii-frame]>[data-edge=right]::after{
    animation-play-state:running
  }
}
.arcane-ui [data-alert]>[data-ascii-frame]{
  --tl:"┌";--tr:"┐";--bl:"└";--br:"┘";--across:"${'─' * 160}";color:var(--alert-tone)
}
.arcane-ui [data-arcane-control=outline]>[data-ascii-frame]{
  --tl:"╭";--tr:"╮";--bl:"╰";--br:"╯";--across:"${'─' * 160}";color:var(--ascii-secondary)
}
$_enabled:is(:hover,:active,[data-arcane-held],[aria-pressed=true])>[data-ascii-frame]{
  --tl:"╔";--tr:"╗";--bl:"╚";--br:"╝";--across:"${'═' * 160}";--down:"${'║' * 24}";color:inherit
}
.arcane-ui [data-ascii-label]:disabled>[data-ascii-frame]{
  --across:"${'┄' * 160}";--down:"${'┊' * 24}";color:var(--muted)
}
.arcane-ui [data-ascii-frame]>span{position:absolute;display:block;overflow:hidden}
.arcane-ui [data-edge=top],.arcane-ui [data-edge=bottom]{left:0;right:0;height:1em}
.arcane-ui [data-edge=top]{top:0}
.arcane-ui [data-edge=bottom]{bottom:0}
.arcane-ui [data-edge=top]::before,.arcane-ui [data-edge=bottom]::before{display:block;margin-right:1ch;overflow:hidden}
.arcane-ui [data-edge=top]::before{content:var(--tl) var(--across)}
.arcane-ui [data-edge=bottom]::before{content:var(--bl) var(--across)}
.arcane-ui [data-edge=top]::after,.arcane-ui [data-edge=bottom]::after{position:absolute;right:0;top:0}
.arcane-ui [data-edge=top]::after{content:var(--tr)}
.arcane-ui [data-edge=bottom]::after{content:var(--br)}
.arcane-ui [data-edge=left],.arcane-ui [data-edge=right]{top:1em;bottom:1em;width:1ch;white-space:normal;word-break:break-all}
.arcane-ui [data-edge=left]{left:0}
.arcane-ui [data-edge=right]{right:0}
.arcane-ui [data-edge=left]::before,.arcane-ui [data-edge=right]::before{content:var(--down)}
.arcane-ui [data-ascii-label][data-arcane-control=primary]:disabled::after{content:"×" / ""}
$_enabled[data-ascii-label][data-arcane-control=secondary]:is(:hover,:focus-visible,[aria-pressed=true])::before,
$_enabled[data-ascii-label][data-arcane-control=secondary]:is(:hover,:focus-visible,[aria-pressed=true])::after{color:var(--accent)}
.arcane-ui [data-ascii-label][data-arcane-control=ghost]::before{content:"‹" / "";color:var(--muted)}
.arcane-ui [data-ascii-label][data-arcane-control=ghost]::after{content:"›" / "";color:var(--muted)}
.arcane-ui [data-ascii-label][data-arcane-control=ghost][data-motion-paused=true]::before,
$_enabled[data-ascii-label][data-arcane-control=ghost]:is(:hover,:focus-visible,[aria-pressed=true])::before{content:"[" / "";color:var(--accent)}
.arcane-ui [data-ascii-label][data-arcane-control=ghost][data-motion-paused=true]::after,
$_enabled[data-ascii-label][data-arcane-control=ghost]:is(:hover,:focus-visible,[aria-pressed=true])::after{content:"]" / "";color:var(--accent)}
$_enabled[data-ascii-label][data-motion-paused=true],
$_enabled[data-ascii-label][data-arcane-control=ghost][aria-pressed=true]{color:var(--ascii-secondary)!important}
.arcane-ui [data-ascii-label][data-motion-paused=true]:disabled{color:var(--muted)!important}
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

(String, String) _classicBevel(bool dark) {
  final high = dark ? '#8e8e8e' : '#fff';
  final low = dark ? '#1c1c1c' : '#808080';
  final mid = dark ? '#646464' : '#dfdfdf';
  final up =
      'inset -1px -1px #000,inset 1px 1px $high,inset -2px -2px $low,inset 2px 2px $mid';
  final down =
      'inset -1px -1px $high,inset 1px 1px #000,inset -2px -2px $mid,inset 2px 2px $low';
  return (up, down);
}
