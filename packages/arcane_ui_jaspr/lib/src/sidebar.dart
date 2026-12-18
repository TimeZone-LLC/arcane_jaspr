part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

Map<String, String> _sidebarButton(SidebarButton w) {
  final face = w.face;
  return {
    'box-sizing': 'border-box',
    'display': 'inline-flex',
    'align-self': 'flex-start',
    'align-items': 'center',
    'justify-content': w.compact ? 'center' : 'flex-start',
    'width': w.fullWidth ? '100%' : 'fit-content',
    'max-width': '100%',
    'min-width': '0',
    'min-height': w.touchBreakpoint == null
        ? _px(w.height)
        : 'var(--sidebar-touch-${w.touchBreakpoint},${_px(w.height)})',
    'gap': _px(w.gap),
    'padding': '0 ${_px(w.pad)}',
    'text-align': 'start',
    'text-decoration': 'none',
    'text-transform': 'none',
    'white-space': 'normal',
    'overflow-wrap': 'anywhere',
    'font-family': _family(w.font),
    'font-size': _px(w.fontSize),
    'font-weight': '${w.weight}',
    'line-height': '${w.line}',
    'letter-spacing': 'normal',
    'color': w.mutedLabel
        ? 'color-mix(in srgb, ${_color(face.ink)} ${SidebarButton.labelWeight * 100}%, ${_color(face.colors.mutedForeground)})'
        : _color(w.ink),
    'opacity': w.disabled ? '.45' : '1',
    'background-color': _color(w.fill),
    'border':
        '${_px(w.border)} ${w.raised ? 'outset' : 'solid'} ${_color(w.edge)}',
    'border-radius': _px(w.radius),
    if (w.tree) ...{
      '--tree-mark': '"${w.prefix}"',
      '--tree-color': _color(
        w.selected
            ? face.colors.primary
            : face.dark
            ? 0xff358492
            : 0xff6da8b1,
      ),
    },
    '--sidebar-hover': _color(w.selectedFill),
    if (face.classic) '--sidebar-highlight': _color(face.high),
    '--sidebar-edge': _color(face.edge),
    '--control-rest': 'none',
    '--control-hover': 'none',
    '--control-pressed': 'inset 0 0 0 1px currentColor',
    '--control-lift': 'none',
    '--control-push': 'none',
  };
}

const _sidebarCss = '''
@media (max-width:720px){.arcane-ui{--sidebar-touch-720:44px}}
@media (max-width:900px){.arcane-ui{--sidebar-touch-900:44px}}
.arcane-ui [data-sidebar-item=win95][data-sidebar-selected]:not(:focus-visible){
  outline:1px dotted var(--sidebar-highlight);outline-offset:-3px
}
.arcane-ui [data-sidebar-item=neon][data-sidebar-selected]:not(:focus-visible){
  outline:1px solid currentColor;outline-offset:-1px
}
.arcane-ui [data-sidebar-item=win95][data-sidebar-selected]:focus-visible{
  outline-color:currentColor
}
.arcane-ui [data-sidebar-tree]::before{
  content:var(--tree-mark) / "";color:var(--tree-color);white-space:pre
}
@media(hover:hover){
  .arcane-ui [data-sidebar-tree]:not(:disabled):hover{
    --tree-mark:"└▶"!important;--tree-color:var(--accent)!important;color:var(--accent)!important
  }
  .arcane-ui :is([data-sidebar-item=minimalism],[data-sidebar-item=shadcn]):enabled:hover,
  .arcane-ui a:is([data-sidebar-item=minimalism],[data-sidebar-item=shadcn]):hover{
    background:var(--sidebar-hover)!important
  }
  .arcane-ui :is([data-sidebar-item=neucomic],[data-sidebar-item=neubrutalism]):not(:disabled):hover{
    border-color:var(--sidebar-edge)!important
  }
}
''';
