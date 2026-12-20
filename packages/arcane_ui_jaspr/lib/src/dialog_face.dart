part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// The shared Panel controls the lifetime, focus trap, dismissal and insets.
/// Keep its title, content, actions and frame separate on the web so each
/// family can position them without changing the app's action callbacks.
class _DialogFace {
  final a.ArcaneDialog dialog;
  final a.ArcaneTheme theme;
  final _Host host;
  const _DialogFace(this.dialog, this.theme, this.host);

  a.ButtonStyleId get style => theme.controls!.buttonStyle!;
  bool get center => dialog.placement == a.PanelPlacement.center;
  bool get ascii => style == a.ButtonStyleId.ascii;
  bool get classic => style == a.ButtonStyleId.win95;
  bool get neon => style == a.ButtonStyleId.neon;
  bool get minimal => style == a.ButtonStyleId.minimalism;
  bool get modern => minimal || style == a.ButtonStyleId.shadcn;
  bool get comic => style == a.ButtonStyleId.neucomic;
  bool get print => comic || style == a.ButtonStyleId.neubrutalism;

  Map<String, String> get attributes => {
    'data-panel-style': style.name,
    'data-panel-kind': center
        ? 'dialog'
        : dialog is a.ArcaneDrawer
        ? 'drawer'
        : 'sheet',
    if (dialog.alert) 'data-panel-prompt': '',
    if (modern) 'data-panel-modern': '',
    if (print) 'data-panel-print': '',
  };

  Map<String, String> get panelStyle {
    final p = theme.colors.roles!;
    final dark = p.isDark;
    final line = comic
        ? (dark ? '#111315' : '#171717')
        : (dark ? '#080808' : '#000');
    final paper = dark ? '#303136' : '#e9e2d3';
    final shade = dark ? '#55534d' : '#ded5c3';
    final ink = _color(p.foreground);
    final limit = dialog.alert && dialog.maxWidth == 500
        ? (modern ? 512.0 : 420.0)
        : dialog.maxWidth;
    final gutter = print
        ? 48
        : classic
        ? 12
        : 32;
    return {
      'font-family': 'inherit',
      'font-size': '1rem',
      'font-weight': '400',
      'line-height': comic
          ? '1.5'
          : print
          ? '1.7'
          : '1.6',
      'text-align': 'start',
      'color': ink,
      'background': _color(
        ascii || modern
            ? p.background
            : classic
            ? p.popover
            : p.card,
      ),
      'padding': classic
          ? '3px'
          : ascii && !center
          ? '1.4rem'
          : modern && dialog is! a.ArcaneDrawer
          ? '1.5rem'
          : !center
          ? '0'
          : comic
          ? 'clamp(24px,4vw,36px)'
          : '2rem',
      'border': print
          ? '3px solid $line'
          : modern
          ? '1px solid ${_color(minimal ? p.input : p.border)}'
          : 'none',
      'border-radius': style == a.ButtonStyleId.shadcn && center ? '8px' : '0',
      '--panel-edge': _color(p.border),
      '--panel-danger': _color(p.destructive),
      '--panel-primary': _color(p.primary),
      '--panel-handle': _color(modern ? p.muted : p.foreground),
      if (center) ...{
        'max-width': 'min(calc(100% - ${gutter}px),${_px(limit)})',
        if (neon) 'width': 'max-content',
      },
      if (modern &&
          dialog.placement.side &&
          dialog is a.ArcaneDrawer &&
          (dialog as a.ArcaneDrawer).width == null &&
          (dialog as a.ArcaneDrawer).size == a.DrawerSize.md)
        'width': '360px',
      if (modern)
        'box-shadow': minimal
            ? '0 12px 40px -24px color-mix(in srgb,$ink 30%,transparent)'
            : '0 10px 15px rgba(0,0,0,.1),0 4px 6px rgba(0,0,0,.05)',
      if (ascii) ...{
        'font-family': _artFont,
        '--panel-rule':
            'color-mix(in srgb,${_color(p.primary)} 56%,${_color(p.background)})',
        '--panel-backdrop':
            'color-mix(in srgb,${_color(p.background)} 90%,transparent)',
        '--panel-star': _color(p.warning),
        '--panel-violet': _color(p.secondaryForeground),
        if (!center) 'max-height': 'min(90dvh,100%)',
        if (dialog.placement.side) 'margin-block-start': '0',
      },
      if (classic) ...{
        'font-family': dark
            ? 'Akzidenz-GroteskPro, sans-serif'
            : _family('Pixelated MS Sans Serif'),
        '--panel-title': dark && p.primary == 0xff000080
            ? '#153779'
            : _color(p.primary),
        '--panel-backdrop': 'transparent',
        '--panel-rim': dark ? '#646464' : '#dfdfdf',
        '--panel-shadow': dark ? '#1c1c1c' : '#808080',
        'box-shadow':
            'inset -1px -1px #000,inset 1px 1px var(--panel-rim),'
            'inset -2px -2px var(--panel-shadow),inset 2px 2px var(--choice-highlight)',
      },
      if (print) ...{
        '--panel-backdrop': 'rgba(0,0,0,.55)',
        '--panel-line': line,
        '--panel-paper': paper,
        'box-shadow': comic
            ? '3px 3px $shade,4px 4px $line,7px 7px $paper,8px 8px $line'
            : dark
            ? '4px 4px $line'
            : '8px 8px $line',
      },
    };
  }

  h.Component get close => _el(
    'button',
    attrs: {'type': 'button', 'aria-label': 'Close', 'data-panel-close': ''},
    events: {'click': (_) => dialog.onClose?.call()},
    children: [h.Component.text(modern ? a.ArcaneIcon.x().character : '✕')],
  );

  List<h.Component> get children {
    final d = dialog;
    final sheet = d is a.ArcaneSheet ? d : null;
    final drawer = d is a.ArcaneDrawer ? d : null;
    final header = sheet?.header ?? drawer?.header;
    final footer = sheet?.footer ?? drawer?.footer;
    final dismiss =
        (d.showTitleCloseButton ?? d.showCloseButton) && d.onClose != null;
    final inlineClose = !center && !modern;
    final content = [?d.child, ...?d.children];
    return [
      if (ascii && center) _frameEdges(),
      if (d.showDragHandle && !d.placement.side)
        _el('div', attrs: {'data-sheet-handle': '', 'aria-hidden': 'true'}),
      if (header != null || (inlineClose && dismiss))
        _el(
          'div',
          attrs: {'data-panel-header': ''},
          children: [
            if (header != null) _el('div', children: [host.render(header)]),
            if (inlineClose && dismiss) close,
          ],
        ),
      if (d.title != null || sheet?.titleTrailing != null)
        _el(
          'div',
          attrs: {'data-panel-title': '', 'role': 'heading', 'aria-level': '2'},
          children: [
            if (d.title != null) h.Component.text(d.title!),
            if (sheet?.titleTrailing case final trailing?)
              host.render(trailing),
          ],
        ),
      if (sheet?.description case final description?)
        _el('div', children: [h.Component.text(description)]),
      if (content.isNotEmpty)
        _el(
          'div',
          attrs: {'data-panel-body': ''},
          children: [
            if (d.alert &&
                (ascii || classic) &&
                content.first is! a.ArcaneGlyph)
              _el(
                'span',
                attrs: {'data-panel-symbol': '', 'aria-hidden': 'true'},
                children: [
                  h.Component.text(ascii ? 'i' : a.ArcaneIcon.info().character),
                ],
              ),
            for (final item in content) host.render(item),
          ],
        ),
      if (d.actions?.isNotEmpty == true)
        _el(
          'div',
          attrs: {'data-panel-actions': ''},
          children: d.actions!.map(host.render).toList(),
        ),
      if (footer != null)
        _el(
          'div',
          attrs: {'data-panel-footer': ''},
          children: [host.render(footer)],
        ),
      if (dismiss && !inlineClose) close,
    ];
  }
}

final _dialogCss =
    '''
.arcane-ui dialog[data-panel-style]:not([data-arcane-transparent])::backdrop{background:var(--panel-backdrop,rgba(0,0,0,.5))}
.arcane-ui dialog[data-panel-style][open]{display:flex;flex-direction:column;overflow:auto}
.arcane-ui [data-panel-style] > *{flex-shrink:0}
.arcane-ui [data-panel-title]{font-family:inherit;font-size:1.25rem;font-weight:600;line-height:1.6;padding-right:2rem;margin-bottom:14px}
.arcane-ui [data-panel-actions]{display:flex;flex-wrap:wrap;justify-content:flex-end;gap:10px;margin-top:24px}
.arcane-ui [data-panel-body]{min-width:0;overflow-wrap:anywhere}
.arcane-ui [data-panel-style=neucomic] > [data-panel-body] > span,
.arcane-ui [data-panel-prompt] > [data-panel-body] > span:not([data-panel-symbol]){
  font-size:inherit!important;line-height:inherit!important
}
.arcane-ui [data-panel-prompt] > [data-panel-body]{display:flex;flex-direction:column;align-items:center;text-align:center;gap:20px;font-size:.9375rem;line-height:1.625}

.arcane-ui [data-panel-symbol]{display:grid;place-items:center;width:48px;height:48px;font:32px/1 ArcaneLucide!important}
.arcane-ui [data-panel-close]{
  --control-hover:none;--control-pressed:none;--control-lift:none;--control-push:none;
  --control-pressed-filter:none;--control-pressed-opacity:1
}
.arcane-ui button[data-panel-close]{display:inline-grid;place-items:center;min-height:0;position:absolute;right:16px;top:16px;width:32px;height:32px;background:transparent;border:0;border-radius:0;padding:0;color:inherit;font:700 18px/1 Arial}
.arcane-ui [data-panel-header]{display:flex;align-items:center;gap:12px;padding:20px 24px}
.arcane-ui [data-panel-header]>div{flex:1}
.arcane-ui [data-panel-header]>[data-panel-close]{position:static}
.arcane-ui [data-panel-kind]:not([data-panel-kind=dialog])>[data-panel-body]{padding:24px;flex-grow:1}
.arcane-ui [data-panel-footer]{padding:20px 24px}
.arcane-ui [data-panel-style]>[data-sheet-handle]{height:3px;width:40px;background:var(--panel-handle);margin:10px auto 6px}

.arcane-ui [data-panel-modern]{gap:1rem}
.arcane-ui [data-panel-modern][data-panel-kind=drawer]{gap:0}
.arcane-ui [data-panel-modern]>[data-panel-header]{padding:24px 48px 0 24px}
.arcane-ui [data-panel-modern]>[data-panel-title]{font:600 1.125rem/1 Akzidenz-GroteskPro,sans-serif;padding-right:24px;margin:0}
.arcane-ui [data-panel-modern]>[data-panel-actions]{gap:8px;margin:0}
.arcane-ui [data-panel-modern][data-panel-prompt]>[data-panel-body]{font-size:.875rem;gap:1rem}
.arcane-ui [data-panel-modern]>[data-panel-close]{font:16px/1 ArcaneLucide;width:16px;height:16px;opacity:.7}
.arcane-ui [data-panel-modern]>[data-panel-close]:hover{opacity:1}
.arcane-ui [data-panel-modern]>[data-sheet-handle]{height:8px;width:min(100px,100%);border-radius:10px;margin:0 auto}
.arcane-ui [data-panel-modern][data-panel-kind=sheet]>[data-panel-body]{padding:0}
.arcane-ui [data-panel-style=ascii]>[data-panel-title],
.arcane-ui [data-panel-style=neon]>[data-panel-title]{letter-spacing:.04em;overflow-wrap:anywhere}
.arcane-ui [data-panel-style=neon]>[data-panel-title]{font-family:ITCAvantGardeStd,sans-serif}
.arcane-ui [data-panel-style=neon][data-panel-kind=dialog]>[data-panel-close]{
  position:static;order:-1;width:auto;height:1.6rem;align-self:flex-start;
  font:400 13.3333px/1 Arial;color:inherit
}

.arcane-ui [data-panel-style=ascii]>[data-ascii-frame]{
  --tl:"╔═╡ ◆ ╞";--tr:"╗";--bl:"╚";--br:"╝";--across:"${'═' * 160}";--down:"${'║' * 96}";color:var(--panel-violet)
}
.arcane-ui [data-panel-style=ascii]>[data-panel-title]::before{content:"✦ " / "";color:var(--panel-star)}
.arcane-ui [data-panel-style=ascii]>[data-panel-close]{
  font:inherit;color:var(--panel-danger);width:44px;height:44px;display:flex;justify-content:center;align-items:center
}
.arcane-ui [data-panel-style=ascii]>[data-panel-close]::before{content:"[" / ""}
.arcane-ui [data-panel-style=ascii]>[data-panel-close]::after{content:"]" / ""}
.arcane-ui [data-panel-style=ascii] [data-panel-symbol]{font:32px/1 ArcaneMono!important}
.arcane-ui [data-panel-style=ascii]:not([data-panel-kind=dialog])::before,
.arcane-ui [data-panel-style=ascii]:not([data-panel-kind=dialog])::after{
  content:"╭─ ✦ ${'─' * 192}" / "";overflow:hidden;white-space:pre;color:var(--panel-rule);flex-shrink:0
}
.arcane-ui [data-panel-style=ascii]:not([data-panel-kind=dialog])::after{content:"╰${'─' * 192}" / ""}
.arcane-ui [data-panel-style=ascii] [data-panel-header] [data-panel-close]{font:inherit;width:auto;height:auto}

.arcane-ui [data-panel-style=win95]>[data-panel-title],
.arcane-ui [data-panel-style=win95]>[data-panel-header]{color:white;background:var(--panel-title);font-weight:700}
.arcane-ui [data-panel-style=win95]>[data-panel-title]{font-size:1rem;line-height:1.5;min-height:24px;display:flex;align-items:center;padding:0 24px 0 6px;margin-bottom:3px}
.arcane-ui [data-panel-style=win95]>[data-panel-header]{padding:2px 3px 2px 6px}
.arcane-ui [data-panel-style=win95]>[data-panel-actions]>button{min-width:min(100%,80px)!important}
.arcane-ui [data-panel-style=win95] [data-panel-header] [data-panel-close]{color:var(--ink)}
.arcane-ui [data-panel-style=win95] [data-panel-close]{width:16px;height:14px;top:5px;right:2px;font:700 12px/1 Arial;color:inherit;background:var(--surface);box-shadow:inset -1px -1px #000,inset 1px 1px var(--choice-highlight),inset -2px -2px var(--panel-shadow),inset 2px 2px var(--panel-rim)}
.arcane-ui [data-panel-style=win95] [data-panel-close]:active{box-shadow:inset 1px 1px #000,inset -1px -1px var(--choice-highlight)}
.arcane-ui [data-panel-style=win95]>[data-panel-body]{padding:12px 14px}
.arcane-ui [data-panel-style=win95]>[data-panel-actions]{padding:8px 14px 12px;gap:6px;margin:0}
.arcane-ui [data-panel-style=win95][data-panel-prompt]>[data-panel-body]{flex-direction:row;text-align:start;gap:12px}
.arcane-ui [data-panel-style=win95] [data-panel-symbol]{width:32px;flex:none}
.arcane-ui [data-panel-style=win95]>[data-sheet-handle]{width:44px;height:5px;box-shadow:inset 1px 1px var(--panel-shadow),inset -1px -1px var(--choice-highlight);background:var(--surface)}

.arcane-ui [data-panel-print]>[data-panel-title]{font:600 1.25rem/1.15 "Space Grotesk",sans-serif;letter-spacing:.04em}
.arcane-ui [data-panel-print][data-panel-kind=dialog]>[data-panel-body]{margin:0 -6px;padding:6px}
.arcane-ui [data-panel-print]>[data-panel-close]{top:14px;right:14px}
.arcane-ui [data-panel-print] [data-panel-close]:hover{color:var(--panel-primary);transform:rotate(8deg)}
.arcane-ui [data-panel-print]>[data-panel-header]{border-bottom:2px solid var(--panel-line)}
.arcane-ui [data-panel-print] [data-panel-header] [data-panel-close]{width:44px;height:44px}
.arcane-ui [data-panel-style=neucomic]>[data-panel-title]{
  width:fit-content;max-width:calc(100% - 36px);margin:0 0 20px;padding:6px 12px;
  border:2px solid var(--panel-line);background:var(--panel-paper);box-shadow:2px 2px var(--panel-line);
  transform:rotate(-.8deg);transform-origin:left center;font:400 clamp(1.8rem,4vw,2.3rem)/1.1 Bangers,sans-serif;letter-spacing:.015em
}
.arcane-ui [data-panel-style=neucomic] [data-panel-close]{width:36px;height:36px;border-radius:50%}
.arcane-ui [data-panel-style=neucomic]>[data-panel-header]>div{font:400 1.85rem/1.1 Bangers,sans-serif;letter-spacing:.015em}
.arcane-ui [data-panel-style=neucomic]>[data-panel-header]{border-bottom:1px solid var(--panel-edge)}
.arcane-ui [data-panel-style=neucomic]:not([data-panel-prompt])>[data-panel-body]{font-size:.9375rem;line-height:1.65}
.arcane-ui [data-panel-style=neucomic]>[data-panel-actions]{margin-top:28px;padding-top:20px;border-top:1px solid var(--panel-edge)}
@media(max-width:30rem){
  .arcane-ui [data-panel-style=ascii]>[data-panel-actions]>button{padding-inline:1.5ch!important}
  .arcane-ui [data-panel-style=ascii][data-panel-kind=dialog]{padding:20px!important}
  .arcane-ui [data-panel-style=ascii]>[data-panel-close]{top:8px;right:8px}
}
@media(max-width:600px){
  .arcane-ui [data-panel-style=neubrutalism][data-panel-kind=dialog]{padding:16px!important}
  .arcane-ui [data-panel-style=neucomic][data-panel-kind=dialog]{padding:24px 20px!important}
  .arcane-ui [data-panel-style=neucomic] [data-panel-close]{width:44px;height:44px}
  .arcane-ui [data-panel-style=neucomic]>[data-panel-actions]>*{flex:1 1 auto}
}
@media(pointer:coarse),(max-width:600px){
  .arcane-ui [data-panel-style=neucomic]>[data-panel-actions]>button{min-height:44px!important}
  .arcane-ui [data-panel-style=ascii] [data-panel-header]>[data-panel-close],
  .arcane-ui [data-panel-style=neon] [data-panel-close]{position:relative;inset:auto}
  .arcane-ui [data-panel-style=neon][data-panel-kind=dialog]>[data-panel-close]{position:relative;inset:auto}
  .arcane-ui [data-panel-modern] [data-panel-close]::after,
  .arcane-ui [data-panel-style=neon] [data-panel-close]::after,
  .arcane-ui [data-panel-style=ascii] [data-panel-header] [data-panel-close]::after{
    content:"";position:absolute;left:50%;top:50%;width:44px;height:44px;transform:translate(-50%,-50%)
  }
  .arcane-ui [data-panel-style=win95]>[data-panel-actions]>button{flex:1 1 auto}
  .arcane-ui [data-panel-style=win95]>[data-panel-title]{min-height:48px;padding-right:52px}
  .arcane-ui [data-panel-style=win95] [data-panel-close]{width:44px;height:44px;top:2px}
  .arcane-ui [data-panel-style=win95]>[data-panel-body]{padding:10px}
  .arcane-ui [data-panel-style=win95]>[data-panel-actions]{padding:6px 10px 10px}
}
''';
