part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

Map<String, String> _toggleFace(ToggleFace face) {
  final high = face.dark ? '#8e8e8e' : '#fff';
  final low = face.dark ? '#1c1c1c' : '#808080';
  final mid = face.dark ? '#646464' : '#dfdfdf';
  final up =
      'inset -1px -1px #000,inset 1px 1px $high,inset -2px -2px $low,inset 2px 2px $mid';
  final down =
      'inset -1px -1px $high,inset 1px 1px #000,inset -2px -2px $mid,inset 2px 2px $low';
  final shadow = face.classic && !face.grouped
      ? (face.active ? down : up)
      : face.shadow != 0
      ? '${face.shadow}px ${face.shadow}px ${_color(face.edge)}'
      : face.shadcn && !face.grouped
      ? '0 1px 2px #0000000d'
      : 'none';
  return {
    'position': 'relative',
    'display': 'inline-flex',
    'align-items': 'center',
    'justify-content': 'center',
    'gap': face.ascii || face.plain
        ? '0'
        : face.classic
        ? '6.4px'
        : face.brutal && !face.grouped
        ? '9.6px'
        : '8px',
    'min-width': _px(face.minimum),
    'min-height': face.minimal
        ? 'max(${_px(face.faceHeight)}, var(--minimalism-touch-height, 0px))'
        : _px(face.faceHeight),
    'padding': face.classic && !face.grouped
        ? '${_px(6.4 * face.factor)} ${_px(face.paddingX)}'
        : '0 ${_px(face.paddingX)}',
    'font-family': face.font == null ? 'inherit' : _family(face.font!),
    'font-size': _px(face.fontSize),
    'font-weight': '${face.weight}',
    'line-height':
        face.plain ||
            face.brutal ||
            face.grouped && (face.shadcn || face.minimal)
        ? 'normal'
        : '${face.line}',
    'letter-spacing': _px(face.tracking),
    'text-transform': face.comic ? 'uppercase' : 'none',
    if (face.plain && !face.classic) ...{
      // Neon uses the platform button. Win95 groups retain square corners.
      'appearance': 'auto',
      'color-scheme': face.dark ? 'dark' : 'light',
      'border-radius': 'revert',
      'border': 'revert',
      'background': 'revert',
      'background-color': 'revert',
    } else ...{
      'border-radius': _px(face.corner),
      'border': face.plain
          ? '2px solid ${_color(face.bevelLight)}'
          : face.borderSize == 0
          ? 'none'
          : '${_px(face.borderSize)} solid ${_color(face.borderInk)}',
      if (face.plain) ...{
        'border-right-color': _color(face.bevelDark),
        'border-bottom-color': _color(face.bevelDark),
      },
      'background': _color(face.fill),
      'background-color': _color(face.fill),
    },
    'color': _color(face.ink),
    '--control-rest': shadow,
    if (face.classic && !face.grouped) '--control-pressed': down,
  };
}

const _toggleCss = '''
.arcane-ui [role=group]:has(button[data-toggle][data-grouped]){
 width:fit-content;max-width:100%
}
.arcane-ui button[data-toggle]::before{
 content:"";position:absolute;left:0;right:0;top:50%;height:max(100%,var(--target));transform:translateY(-50%)
}
.arcane-ui button[data-toggle=ascii]:hover{color:var(--accent)!important}
.arcane-ui [role=group]>div:has(>button[data-toggle=plain][data-grouped]){
 display:block!important;line-height:1.6;text-align:center
}
''';
