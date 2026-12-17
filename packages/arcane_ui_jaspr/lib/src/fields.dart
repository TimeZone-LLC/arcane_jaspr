part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _frameEdges() => _el(
  'span',
  attrs: {'aria-hidden': 'true', 'data-ascii-frame': ''},
  children: [
    for (final side in ['top', 'bottom', 'left', 'right'])
      _el('span', attrs: {'data-edge': side}),
  ],
);

Map<String, String> _fieldStyle(a.FieldFace f) => {
  'font-family': _family(f.font),
  'font-weight': '${f.weight}',
  'font-size': '${f.fontSize / 16}rem',
  'line-height': '${f.lineHeight / f.fontSize}',
  'min-height': '${f.height / 16}rem',
  if (!f.multiline) 'height': '${f.height / 16}rem',
  'color': _color(f.ink),
  'background': _color(f.fill),
  'border': f.borderWidth == 0
      ? 'none'
      : '${_px(f.borderWidth)} solid var(--field-state-edge,var(--field-edge))',
  'border-radius': _px(f.radius),
  'padding': '${f.paddingY / 16}rem ${f.paddingX / 16}rem',
  if (f.select) ...{
    'appearance': 'none',
    'padding-inline-end': f.ascii
        ? '3ch'
        : f.classic
        ? '1.65rem'
        : f.comic || f.brutal
        ? '2.625rem'
        : '2.5rem',
    if (f.comic || f.brutal) 'field-sizing': 'content',
  },
  if (f.classic)
    'box-shadow': f.palette.isDark
        ? 'inset -1px -1px #8e8e8e,inset 1px 1px #1c1c1c,inset -2px -2px #646464,inset 2px 2px #000'
        : 'inset -1px -1px #fff,inset 1px 1px #808080,inset -2px -2px #dfdfdf,inset 2px 2px #000',
  if (f.brutal) ...{
    '--field-shadow': _color(f.shadowColor),
    '--field-shift': _px(f.shadowOffset),
    '--field-raised': _px(f.focusShadowOffset),
  },
  '--field-hint': _color(f.hint),
  '--field-hint-weight': '${f.hintWeight}',
  '--field-edge': _color(f.border),
  '--field-active': _color(f.focusBorder),
  '--field-focus': _color(f.ring),
  '--field-error': _color(f.palette.destructive),
};

h.Component _fieldShell(a.FieldFace? f, h.Component field) {
  if (f == null || (!f.ascii && !f.select)) return field;
  return _el(
    'div',
    classes: f.select ? 'au-picker' : 'au-terminal-field',
    css: {
      'position': 'relative',
      if (f.ascii) 'padding-inline': f.select ? '1.25ch' : '.9rem',
      '--field-mark': _color(
        f.ascii ? f.palette.primary : f.palette.mutedForeground,
      ),
      '--field-error': _color(f.palette.destructive),
    },
    children: [field, if (!f.select) _frameEdges()],
  );
}

final _fieldCss =
    '''
.arcane-ui [data-field]{max-width:100%;min-width:0}
.arcane-ui [data-field] :is(input,textarea,select):focus{
  outline:none;--field-state-edge:var(--field-active)
}
.arcane-ui [data-field] :is(input,textarea)::placeholder{color:var(--field-hint);font-weight:var(--field-hint-weight)}
.arcane-ui [data-field] :is(input,textarea,select):disabled{opacity:.55;cursor:not-allowed}
.arcane-ui [data-field] :is(input,textarea,select)[aria-invalid=true]{--field-state-edge:var(--field-error)}
.arcane-ui [data-field=shadcn] :is(input,textarea,select){box-shadow:0 1px 2px #0000000d}
.arcane-ui [data-field=shadcn] :is(input,textarea,select):focus{
  box-shadow:0 1px 2px #0000000d,0 0 0 3px color-mix(in srgb,var(--field-focus) 50%,transparent)
}
.arcane-ui [data-field=win95] :is(input,textarea,select):focus{
  outline:1px dotted currentColor;outline-offset:-4px
}
.arcane-ui [data-field=minimalism] :is(input,textarea):focus-visible,
.arcane-ui [data-field=neon] input:focus-visible,
.arcane-ui [data-field=neucomic] :is(input,textarea,select):focus-visible{
  outline:2px solid var(--field-focus);outline-offset:2px
}
.arcane-ui [data-field=neubrutalism] :is(input,textarea,select){
  box-shadow:var(--field-shift) var(--field-shift) var(--field-shadow)
}
.arcane-ui [data-field=neubrutalism] :is(input,textarea,select):focus{
  outline:3px solid var(--field-focus);outline-offset:2px;
  box-shadow:var(--field-raised) var(--field-raised) var(--field-shadow)
}
.arcane-ui [data-field=neubrutalism] :is(input,textarea):focus{translate:-1px -1px}
.arcane-ui [data-field=neubrutalism] select:focus{box-shadow:none}
.arcane-ui :is([data-field=neubrutalism],[data-field=neucomic],[data-field=neon]) select:focus{
  --field-state-edge:var(--field-focus)
}
.arcane-ui .au-terminal-field>[data-ascii-frame]{
  --tl:"┌─┬";--tr:"┐";--bl:"└";--br:"┘";color:var(--muted)
}
.arcane-ui .au-terminal-field:focus-within>[data-ascii-frame]{
  --tl:"╔═╤";--tr:"╗";--bl:"╚";--br:"╝";--across:"${'═' * 160}";--down:"${'║' * 24}";color:var(--field-mark)
}
.arcane-ui .au-terminal-field:has(:disabled)>[data-ascii-frame]{--tl:"┌─ × "}
.arcane-ui .au-terminal-field:has([aria-invalid=true])>[data-ascii-frame]{--tl:"┌─ ! ";color:var(--field-error)}
.arcane-ui .au-terminal-field>:is(input,textarea){max-width:100%;display:block}
.arcane-ui .au-picker>select{width:100%;display:block;white-space:nowrap;text-overflow:ellipsis;overflow:hidden}
.arcane-ui .au-picker::after{
  content:"";position:absolute;right:1rem;top:50%;width:.42rem;height:.42rem;
  border:solid var(--field-mark);border-width:0 1.5px 1.5px 0;transform:translateY(-70%) rotate(45deg);pointer-events:none
}
.arcane-ui [data-field=ascii] .au-picker::before,.arcane-ui [data-field=ascii] .au-picker::after{
  position:absolute;top:50%;transform:translateY(-50%);font-size:1.35rem;pointer-events:none;
  color:var(--field-mark);width:auto;height:auto;border:0
}
.arcane-ui [data-field=ascii] .au-picker::before{content:"[" / "";left:0}
.arcane-ui [data-field=ascii] .au-picker::after{content:"]" / "";right:0}
.arcane-ui [data-field=win95] .au-picker::after{
  width:1.15rem;height:calc(100% - 6px);right:3px;transform:translateY(-50%);
  background:var(--surface);border:none;box-shadow:inset 1px 1px #fff,inset -1px -1px #000;
  content:"▾" / "";display:grid;place-items:center
}
''';
