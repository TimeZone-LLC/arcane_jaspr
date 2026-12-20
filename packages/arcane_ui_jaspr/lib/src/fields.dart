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
  'line-height': f.select && (f.neon || f.classic || f.brutal)
      ? 'normal'
      : '${f.lineHeight / f.fontSize}',
  if (f.minimal)
    // The original multiline editor keeps its larger inline minimum on touch.
    'min-height': f.multiline
        ? '4rem'
        : 'var(--minimalism-touch-height,${f.height / 16}rem)'
  else if (f.classic && !f.select && !f.multiline)
    'min-height': 'max(${f.height / 16}rem,var(--field-editor-min,0px))'
  else
    'min-height': '${f.height / 16}rem',
  // Native text layout centers the baseline differently at a fixed height.
  if (!f.multiline)
    'height': f.ascii && !f.select ? 'auto' : '${f.height / 16}rem',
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

String _raisedArrow(a.FieldFace face) => face.palette.isDark
    ? 'inset -1px -1px #1c1c1c,inset 1px 1px #8e8e8e'
    : 'inset -1px -1px #808080,inset 1px 1px #fff';

h.Component _fieldShell(a.FieldFace? f, h.Component field) {
  if (f == null || (!f.ascii && !f.select)) return field;
  return _el(
    'div',
    classes: f.select ? 'au-picker' : 'au-terminal-field',
    css: {
      'position': 'relative',
      if (f.classic) ...{
        '--arrow-face': _color(f.palette.card),
        '--arrow-shadow': _raisedArrow(f),
        '--arrow-ink': _color(f.ink),
      },
      if (f.ascii) 'padding-inline': f.select ? '1.25ch' : '.9rem',
      '--field-mark': _color(
        f.ascii ? f.palette.primary : f.palette.mutedForeground,
      ),
      '--field-error': _color(f.palette.destructive),
      if (f.ascii) '--field-active': _color(f.palette.secondaryForeground),
    },
    children: [
      field,
      if (!f.select) _frameEdges(),
      if (f.classic && f.select)
        _el('span', attrs: {'aria-hidden': 'true', 'data-win95-arrow': ''}),
      if (f.ascii && f.select)
        _el(
          'span',
          attrs: {'aria-hidden': 'true'},
          css: {
            'position': 'absolute',
            'right': '14px',
            'top': '50%',
            'transform': 'translateY(-50%)',
            'pointer-events': 'none',
            'color': 'var(--muted)',
            'font': '16px/1 ArcaneMono,monospace',
            'width': '1rem',
            'height': '1rem',
            'text-align': 'center',
          },
          children: const [h.Component.text('⌄')],
        ),
    ],
  );
}

final _fieldCss =
    '''
.arcane-ui [data-field]{max-width:100%;min-width:0}
/* Share remaining width evenly after reserving the intrinsic label width. */
.arcane-ui [data-orientation=horizontal]>.field-layout[data-auto-label]{display:flex}
@container (min-width:28rem){
  .arcane-ui [data-orientation=responsive]>.field-layout[data-auto-label]{display:flex}
}
.arcane-ui .field-layout[data-auto-label]>:first-child:not(:only-child){flex:auto;overflow-wrap:anywhere}
.arcane-ui .field-layout[data-auto-label]>:last-child{flex:1 1 0%;min-width:0}
.arcane-ui .field-layout[data-auto-label=neucomic]>:first-child:not(:only-child) label{letter-spacing:.055em}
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
.arcane-ui .field-layout [data-field=win95] input:not([data-digit]){--field-editor-min:2rem}
@media (pointer:coarse),(max-width:600px){
  .arcane-ui [data-field=win95] input:not([data-digit]){min-height:44px!important}
}
@media (pointer:coarse){
  /* Keep iOS from zooming focused editors. The original single-line
     controls use a fixed 20px line even when their touch text grows. */
  .arcane-ui :is([data-field=minimalism],[data-field=shadcn]) :is(input,textarea){
    font-size:1rem!important;line-height:1.25rem!important
  }
  .arcane-ui [data-field=neon] input{font-size:1rem!important}
  /* The shared cap assumes desktop font metrics. Let the browser measure
     the touch editor while its flexible wrapper reserves the action. */
  .arcane-ui [data-input-group]>div>div>div:has(>[data-field]>input){
    max-width:100%!important
  }
}
/* Keep fractional glyph advances when the Win95 editor shares a row with an action. */
.arcane-ui div:has(>[data-win95-input-action])>div:has(>[data-field=win95]){width:fit-content!important}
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
  --tl:"┌─┬";--tr:"┐";--bl:"└";--br:"┘";--down:"${'┊' * 24}";color:var(--muted)
}
.arcane-ui .au-terminal-field:focus-within>[data-ascii-frame]{
  --tl:"╔═╤";--tr:"╗";--bl:"╚";--br:"╝";--across:"${'═' * 160}";--down:"${'║' * 24}";color:var(--field-active)
}
.arcane-ui .au-terminal-field:has(:disabled)>[data-ascii-frame]{--tl:"┌─ × "}
.arcane-ui .au-terminal-field:has([aria-invalid=true])>[data-ascii-frame]{--tl:"┌─ ! ";color:var(--field-error)}
.arcane-ui .au-terminal-field>:is(input,textarea){max-width:100%;caret-color:var(--field-mark)}
.arcane-ui .au-terminal-field>input{display:inline-block}
.arcane-ui .au-terminal-field>textarea{display:block}
.arcane-ui .au-picker>select{width:100%;display:block;white-space:nowrap;text-overflow:ellipsis;overflow:hidden}
.arcane-ui .au-picker::after{
  content:"${a.ArcaneIcon.chevronDown().character}" / "";position:absolute;right:14px;top:50%;
  width:1rem;height:1rem;transform:translateY(-50%);pointer-events:none;
  font:1rem/1 ArcaneLucide;color:var(--field-mark)
}
.arcane-ui [data-field=ascii] .au-picker::after{font:inherit}
.arcane-ui [data-field=neucomic]>label{text-transform:uppercase;letter-spacing:.055em}
.arcane-ui [data-field=neubrutalism]:has(>.au-picker)>label{letter-spacing:.025em}
.arcane-ui [data-field=neubrutalism]:has(>input)>label{font-family:inherit!important}
.arcane-ui :is([data-field=neucomic],[data-field=neubrutalism]) .au-picker::after{
  content:"${a.ArcaneIcon.chevronDown().character}" / "";font:1rem/1 ArcaneLucide;
  width:1rem;height:1rem;border:0;color:var(--ink);transform:translateY(-50%)
}
.arcane-ui [data-field=neucomic] .au-picker::after{right:16px}
.arcane-ui [data-field=neubrutalism] .au-picker::after{right:17px}
.arcane-ui [data-field=ascii] .au-picker::before,.arcane-ui [data-field=ascii] .au-picker::after{
  position:absolute;top:50%;transform:translateY(-50%);font-size:1.35rem;line-height:1.6;pointer-events:none;
  color:var(--field-mark);width:auto;height:auto;border:0
}
.arcane-ui [data-field=ascii] .au-picker::before{content:"[" / "";left:0}
.arcane-ui [data-field=ascii] .au-picker::after{content:"]" / "";right:0}
.arcane-ui [data-field=ascii] .au-picker:is(:hover,:focus-within)::before{content:"›" / "";color:var(--field-active)}
.arcane-ui [data-field=win95] .au-picker::after{content:none}
.arcane-ui .au-picker > [data-win95-arrow]{
  position:absolute;top:2px;bottom:2px;right:2px;width:1.15rem;
  display:flex;align-items:center;justify-content:center;
  background:var(--arrow-face);box-shadow:var(--arrow-shadow);
  color:var(--arrow-ink);pointer-events:none
}
.arcane-ui [data-win95-arrow]::after{
  content:"";width:0;height:0;border:4px solid transparent;
  border-top:5px solid currentColor;border-bottom:none
}
''';

h.Component _pickerTrigger(
  a.ChoiceTrigger control,
  a.PickerFace face,
  Map<String, String> attrs,
  bool disabled, {
  String? popupId,
  a.VoidCallback? toggle,
}) {
  final f = face.field;
  final off = disabled || !control.enabled;
  final clear = face.clear;
  final winMenu = f.classic && !face.date;
  final terminalDate = f.ascii && face.date;
  final printDate = face.date && (f.comic || f.brutal);
  final shrink = face.inline || terminalDate;
  final marker = _el(
    'span',
    attrs: {'aria-hidden': 'true', if (winMenu) 'data-win95-arrow': ''},
    css: {
      'font-family': face.iconFont ? 'ArcaneLucide' : _family(f.font),
      'font-size': winMenu ? '10px' : _px(face.iconSize),
      'line-height': '1',
      'font-weight': 'normal',
      if (face.baselineIcon) 'display': 'inline-block',
      if (printDate) 'flex': 'none',
      if (face.iconOpacity != 1) 'opacity': '${face.iconOpacity}',
      'color': face.inline ? 'inherit' : _color(face.iconInk),
      if (f.ascii) ...{'width': _px(face.iconSize), 'text-align': 'center'},
      if (winMenu) ...{
        'display': 'grid',
        'place-items': 'center',
        'width': '1.15rem',
        'height': '1.65rem',
        'background': _color(f.palette.card),
        'box-shadow': _raisedArrow(f),
      } else if (f.classic) ...{
        'display': 'grid',
        'place-items': 'center',
        'width': '1.3rem',
        'height': '1.3rem',
      },
    },
    children: [if (!winMenu) h.Component.text(face.glyph)],
  );
  return _el(
    'div',
    css: {
      'display': 'flex',
      'flex-direction': face.inline ? 'row' : 'column',
      'align-items': face.inline ? 'baseline' : 'flex-start',
      'flex-wrap': 'wrap',
      'width': face.date && f.classic ? 'min(100%,192px)' : '100%',
      'gap': _px(face.gap),
    },
    children: [
      if (face.caption != null)
        _el(
          'span',
          css: {
            'font-family': _family(face.labelFont),
            'font-size': _px(face.labelSize),
            'line-height': '${face.labelLine / face.labelSize}',
            'font-weight': '${face.labelWeight}',
            'letter-spacing': _px(face.tracking),
            'color': _color(face.labelInk),
            if (face.uppercase) 'text-transform': 'uppercase',
          },
          children: [h.Component.text(face.caption!)],
        ),
      _el(
        'div',
        attrs: {if (f.ascii) 'data-field': 'ascii'},
        css: {
          'position': 'relative',
          'max-width': '100%',
          if (!shrink) 'width': '100%',
        },
        children: [
          _el(
            'button',
            classes: f.ascii ? 'au-picker' : null,
            attrs: {
              ...attrs,
              'type': 'button',
              'aria-haspopup': 'dialog',
              if (popupId != null) 'data-combobox-trigger': f.style.name,
              'aria-expanded': '${control.expanded}',
              'aria-label': control.accessibleName!,
              if (control.expanded)
                'aria-controls': ?(popupId ?? control.dialogId),
              if (off) 'disabled': '',
            },
            css: {
              ..._fieldStyle(f),
              'display': 'flex',
              'align-items': 'center',
              'justify-content': 'space-between',
              'width': '100%',
              'height': 'auto',
              if (!f.minimal) 'min-height': _px(face.height),
              if (f.ascii) ...{
                'position': 'relative',
                'line-height': '1.6',
                '--field-mark': _color(f.palette.primary),
                '--field-active': _color(f.palette.secondaryForeground),
              },
              'padding': f.ascii
                  ? '0 1.25ch'
                  : winMenu
                  ? '2px 2px 2px 6px'
                  : '0 ${_px(face.padding)}',
              'gap': f.ascii || face.inline
                  ? '0'
                  : winMenu
                  ? '4.8px'
                  : printDate
                  ? '12px'
                  : '8px',
              if (f.classic && face.date) 'line-height': '1.2',
              'font-size': _px(face.size),
              'font-weight': '${face.weight}',
              'background': _color(face.fill),
              if (popupId != null && (f.minimal || f.shadcn))
                '--picker-hover': f.palette.isDark
                    ? 'color-mix(in srgb,${_color(f.palette.input)} 50%,transparent)'
                    : _color(face.fill),
              '--field-edge': _color(face.edge),
              if (f.shadcn) 'box-shadow': '0 1px 2px #0000000d',
              if (f.brutal)
                'box-shadow':
                    'var(--field-shift) var(--field-shift) var(--field-shadow)',
              if (face.inline) ...{
                'appearance': 'auto',
                'color-scheme': f.palette.isDark ? 'dark' : 'light',
                'border': 'revert',
                'border-radius': 'revert',
                'background': 'revert',
                'font-family': 'Arial',
                'line-height': 'normal',
                'color': 'ButtonText',
              },
              'text-align': 'start',
            },
            events: {
              if (!off) 'click': (_) => (toggle ?? control.onPressed)?.call(),
            },
            children: [
              _el(
                'span',
                css: {
                  'flex': '1 1 auto',
                  if (printDate) ...{
                    'overflow': 'hidden',
                    'white-space': 'nowrap',
                    'text-overflow': 'ellipsis',
                  } else
                    'overflow-wrap': 'anywhere',
                },
                children: [h.Component.text(control.label!)],
              ),
              if (f.ascii) _el('span', css: {'width': '1ch'}),
              // Inline date icons follow the button text baseline.
              if (face.baselineIcon)
                _el('span', children: [marker])
              else
                marker,
            ],
          ),
          if (clear != null)
            _el(
              'button',
              attrs: {
                'type': 'button',
                'aria-label': 'Clear date',
                if (off) 'disabled': '',
              },
              css: {
                'position': 'absolute',
                'top': '0',
                'bottom': '0',
                'right': '0',
                'width': face.inline ? '16px' : '36px',
                'min-width': '0',
                'min-height': '0',
                'background': 'transparent',
                'border': 'none',
                'padding': '0',
              },
              events: {if (!off) 'click': (_) => clear()},
            ),
        ],
      ),
    ],
  );
}
