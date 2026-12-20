part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Keep the shared filtering, disabled states and callbacks. Only the
/// presentation changes from a modal on native to an anchored list on web.
class _Combobox extends h.StatefulComponent {
  final ComboboxControl control;
  final _Host host;
  final a.ArcaneTheme theme;
  const _Combobox(this.control, this.host, this.theme);

  @override
  h.State<_Combobox> createState() => _ComboboxState();
}

class _ComboboxState extends h.State<_Combobox> {
  late final fallback = component.host.groupName();
  a.VoidCallback? detach;
  a.ArcaneDialog get panel => component.control.panel;
  String get id => panel.id ?? fallback;
  void close() => panel.onClose?.call();

  void attach() {
    context.binding.addPostFrameCallback(() {
      if (!mounted || !panel.isOpen || detach != null) return;
      detach = browser.anchorMenu(
        context,
        a.DropdownAlignment.left,
        close,
        onEscape: () {
          close();
          browser.focusMenu(context, null);
        },
      );
    });
  }

  @override
  void initState() {
    super.initState();
    if (panel.isOpen) attach();
  }

  @override
  void didUpdateComponent(_Combobox oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!panel.isOpen) {
      detach?.call();
      detach = null;
    } else if (!oldComponent.control.panel.isOpen) {
      attach();
    }
  }

  @override
  void dispose() {
    detach?.call();
    super.dispose();
  }

  void navigate(web.Event event) {
    final key = event as web.KeyboardEvent;
    if (key.isComposing ||
        key.ctrlKey ||
        key.altKey ||
        key.metaKey ||
        key.shiftKey) {
      return;
    }
    final target = key.target as web.Element;
    final input = target.matches('input[type=search]');
    if (!input && !target.matches('[role=option]')) return;
    final items = (key.currentTarget as web.Element).querySelectorAll(
      '[role=option]:enabled',
    );
    if (input && key.key == 'Enter') {
      key.preventDefault();
      (items.item(0) as web.HTMLElement?)?.click();
      return;
    }
    if (items.length == 0) return;
    var index = -1;
    for (var i = 0; i < items.length; i++) {
      if (items.item(i) == target) index = i;
    }
    final next = switch (key.key) {
      'ArrowDown' => (index + 1) % items.length,
      'ArrowUp' => index <= 0 ? items.length - 1 : index - 1,
      'Home' when !input => 0,
      'End' when !input => items.length - 1,
      _ => null,
    };
    if (next == null) return;
    key.preventDefault();
    (items.item(next) as web.HTMLElement).focus();
  }

  @override
  h.Component build(h.BuildContext context) {
    final control = component.control;
    final trigger = control.trigger;
    final face = trigger.face!;
    final host = component.host;
    final scope = a.ArcaneFieldScope.forControl(
      _context(context, host),
      trigger,
    );
    return _el(
      'div',
      css: {'min-width': '0'},
      children: [
        _pickerTrigger(
          trigger,
          face,
          _fieldAttributes(scope, trigger.id),
          scope?.disabled == true,
          popupId: id,
          toggle: panel.isOpen ? close : trigger.onPressed,
        ),
        for (final extra in control.children)
          if (extra != trigger && extra != panel) host.render(extra),
        if (panel.isOpen) popup(face.field),
      ],
    );
  }

  h.Component popup(a.FieldFace field) {
    final theme = component.theme;
    final style = theme.controls!.buttonStyle!;
    final p = theme.colors.roles!;
    final host = component.host;
    final ascii = field.ascii;
    final classic = field.classic;
    final print = field.comic || field.brutal;
    final modern = field.minimal || field.shadcn;
    final skin = ascii || classic
        ? _classicMenuSkin(theme, bar: false, contextual: false)
        : _modernMenuSkin(theme, bar: false, contextual: false);
    final content = panel.children!;
    final footer = component.control.footer;
    final search = content.firstOrNull;
    final label = panel.title ?? panel.defaultLabel;
    final list = '$id-options';
    final (padding, radius) = switch (style) {
      a.ButtonStyleId.ascii => ('.35rem .75rem', '0'),
      a.ButtonStyleId.win95 => ('.3rem .5rem', '0'),
      a.ButtonStyleId.neon => ('.45rem .6rem', '4px'),
      _ => ('.375rem .5rem', field.shadcn ? '6px' : '0'),
    };
    h.Component option(a.Button item) {
      final selected = item.pressed == true;
      return _el(
        'button',
        attrs: {
          'type': 'button',
          'role': 'option',
          'aria-selected': '$selected',
          'tabindex': '-1',
          if (!item.enabled) 'disabled': '',
        },
        css: print
            ? _printSelectOption(
                theme,
                selected: selected,
                disabled: !item.enabled,
              )
            : {
                'display': 'flex',
                'align-items': 'center',
                'text-align': 'start',
                'width': ascii ? 'fit-content' : '100%',
                'max-width': '100%',
                'font-family': field.minimal ? 'Hack,monospace' : 'inherit',
                'font-weight': ascii && selected ? '700' : '400',
                'font-size': modern ? '.875rem' : '1rem',
                'line-height': modern
                    ? '1.25rem'
                    : classic
                    ? 'normal'
                    : '1.6',
                'gap': ascii ? '1ch' : '8px',
                'min-height': ascii ? '44px' : '0',
                'border': 'none',
                'border-radius': radius,
                'padding': padding,
                'background': selected ? skin.hover! : 'transparent',
                'color': selected ? skin.hoverInk! : 'inherit',
              },
        events: {
          if (item.enabled)
            'click': (_) {
              browser.focusMenu(context, null);
              item.onPressed?.call();
            },
        },
        children: [
          if (item.icon case final icon?) host.render(icon),
          _el(
            'span',
            css: {
              'overflow': 'hidden',
              'text-overflow': 'ellipsis',
              'white-space': 'nowrap',
              'flex': '1',
            },
            children: [h.Component.text(item.label!)],
          ),
          if (modern && selected)
            _el(
              'span',
              attrs: {'aria-hidden': 'true'},
              css: {'font': '12px/1 ArcaneLucide', 'flex-shrink': '0'},
              children: [h.Component.text(a.ArcaneIcon.check().character)],
            ),
        ],
      );
    }

    return _el(
      'div',
      attrs: {
        'id': id,
        'role': 'dialog',
        'aria-label': label,
        'popover': 'manual',
        'tabindex': '-1',
        'data-combobox-popup': '',
        'data-menu-style': style.name,
      },
      events: {'keydown': navigate},
      css: {
        if (print) ..._printSelectPanel(theme) else ...skin.panel,
        'position': 'fixed',
        'inset': 'auto',
        'margin': '0',
        'overflow': 'auto',
        'box-sizing': 'border-box',
        'max-width': 'calc(100vw - 16px)',
        'min-width': '0',
        if (modern) 'padding': '0',
        if (!ascii && !classic) 'font-family': 'Akzidenz-GroteskPro,sans-serif',
        '--option-fill': skin.hover!,
        '--option-ink': skin.hoverInk!,
        '--option-border': _color(p.border),
        '--option-mark': _color(p.primary),
        '--option-focus': _color(ascii ? p.secondaryForeground : field.ring),
      },
      children: [
        if (ascii) _asciiMenuRule('top'),
        if (search is a.TextInput && search != footer)
          _el(
            'div',
            attrs: {'data-combo-search': ''},
            children: [
              _el(
                'input',
                attrs: {
                  'type': 'search',
                  'aria-label': search.label!,
                  'placeholder': search.label!,
                  'aria-controls': list,
                  'autocomplete': 'off',
                  'value': ?search.value,
                },
                css: {
                  'font-family': field.minimal ? 'Hack,monospace' : 'inherit',
                  'font-size': modern ? '.875rem' : '1rem',
                  'font-weight': field.comic ? '500' : '400',
                  'line-height': field.comic || ascii
                      ? '1.5'
                      : field.neon
                      ? '1.6'
                      : 'normal',
                  'color': _color(p.foreground),
                  'background': modern
                      ? 'transparent'
                      : classic
                      ? _color(p.input)
                      : ascii
                      ? _color(p.background)
                      : field.brutal && !field.comic
                      ? _color(p.muted)
                      : _color(p.card),
                  'border': ascii || classic
                      ? 'none'
                      : print
                      ? '2px solid ${_color(field.border)}'
                      : '1px solid ${_color(field.neon ? field.border : p.input)}',
                  'border-radius': radius,
                  'padding': modern
                      ? '4px 8px'
                      : print
                      ? '8px 12px'
                      : ascii
                      ? '.8rem .4rem'
                      : classic
                      ? '.3rem .4rem'
                      : '0 12px',
                  if (classic) 'box-shadow': _fieldStyle(field)['box-shadow']!,
                },
                events: {
                  'input': (event) => search.onChanged?.call(
                    (event.target as web.HTMLInputElement).value,
                  ),
                },
              ),
            ],
          ),
        _el(
          'div',
          attrs: {
            'id': list,
            'role': 'listbox',
            'aria-label': label,
            if (print) 'data-print-picker': style.name,
          },
          css: {
            'padding': ascii || classic
                ? '0'
                : modern
                ? '4px'
                : '8px',
          },
          children: [
            for (final item in content)
              if (item != footer && !(item == search && item is a.TextInput))
                if (item is a.Button &&
                    item.pressed != null &&
                    item.label != null)
                  option(item)
                else
                  host.render(item),
          ],
        ),
        if (footer != null) host.render(footer),
        if (ascii) _asciiMenuRule('bottom'),
      ],
    );
  }
}

const _comboboxCss = '''
.arcane-ui [data-combobox-trigger]{
  --control-hover:none;--control-pressed:none;--control-lift:none;--control-push:none;
  --control-pressed-filter:none;--control-pressed-opacity:1
}
.arcane-ui :is([data-combobox-trigger=shadcn],[data-combobox-trigger=minimalism]):enabled:hover{
  background:var(--picker-hover)!important
}
.arcane-ui [data-combobox-trigger=ascii]:enabled:hover{color:var(--field-mark)!important}
.arcane-ui [data-field=ascii] .au-picker[data-combobox-trigger][aria-expanded=true]::before{content:"⌄" / "";color:var(--field-active)}
.arcane-ui [data-combobox-trigger=neon]:enabled:hover{--field-state-edge:var(--field-focus)}
.arcane-ui [data-combobox-trigger=neon]:enabled:focus,
.arcane-ui :is([data-combobox-trigger=minimalism],[data-combobox-trigger=shadcn])[aria-expanded=true]{
  --field-state-edge:var(--field-active)
}
.arcane-ui [data-combobox-trigger=win95]:focus{outline:1px dotted currentColor;outline-offset:-3px}
.arcane-ui [data-combobox-trigger=neucomic]:focus{outline:2px solid currentColor;outline-offset:3px}
.arcane-ui [data-combobox-trigger=neucomic][aria-expanded=true]{outline:1px solid currentColor;outline-offset:2px}
.arcane-ui [data-combobox-trigger=neubrutalism]:is(:focus,[aria-expanded=true]){
  outline:3px solid currentColor;outline-offset:2px;
  box-shadow:var(--field-raised) var(--field-raised) var(--field-shadow)!important
}
@media(prefers-reduced-motion:no-preference){
  .arcane-ui [data-combobox-trigger=neubrutalism]:is(:focus,[aria-expanded=true]){transform:translate(-1px,-1px)}
}
.arcane-ui [data-combobox-popup] [role=option]{
  --control-lift:none;--control-push:none;--control-hover:none;--control-pressed:none;
  --control-pressed-opacity:1;--control-pressed-filter:none;transition:none
}
.arcane-ui [data-combobox-popup]:not([data-menu-style=neon]) [role=listbox]:not([data-print-picker]) [role=option]:enabled:is(:hover,:focus-visible){
  background:var(--option-fill)!important;color:var(--option-ink)!important
}
.arcane-ui [data-combobox-popup][data-menu-style=ascii] [role=option]:is(:hover,:focus-visible,[aria-selected=true]){
  text-decoration:underline;text-underline-offset:.28em
}
.arcane-ui [data-combo-search]{display:flex;align-items:center;padding:8px;border-bottom:1px solid var(--option-border)}
.arcane-ui [data-combo-search] input{min-width:0;width:100%;box-sizing:border-box;min-height:0;height:auto;appearance:none}
.arcane-ui [data-combo-search] input:focus{outline:2px solid var(--option-focus);outline-offset:2px}
.arcane-ui [data-menu-style=shadcn] [data-combo-search] input:focus{outline:none}
.arcane-ui [data-menu-style=win95] [data-combo-search] input:focus{outline:1px dotted currentColor;outline-offset:-4px}
.arcane-ui [data-menu-style=neubrutalism] [data-combo-search] input:focus{outline-width:3px}
.arcane-ui [data-menu-style=ascii] [data-combo-search]{padding:0 1.25ch;border:0;position:relative}
.arcane-ui [data-menu-style=ascii] [data-combo-search]::before,
.arcane-ui [data-menu-style=ascii] [data-combo-search]::after{position:absolute;color:var(--option-mark);font:inherit;font-size:1.35rem;pointer-events:none}
.arcane-ui [data-menu-style=ascii] [data-combo-search]::before{content:"[" / "";left:0}
.arcane-ui [data-menu-style=ascii] [data-combo-search]::after{content:"]" / "";right:0}
.arcane-ui [data-menu-style=ascii] [data-combo-search] input{min-height:3.2rem}
.arcane-ui [data-menu-style=neon] [data-combo-search]{padding:.35rem;border:0}
.arcane-ui [data-menu-style=neon] [data-combo-search] input{height:40px}
.arcane-ui [data-menu-style=win95] [data-combo-search]{padding:2px;border:0}
.arcane-ui :is([data-menu-style=neucomic],[data-menu-style=neubrutalism]) [data-combo-search]{padding:10px;border-bottom:2px solid var(--option-border)}
.arcane-ui [data-menu-style=neucomic] [data-combo-search]{border-bottom-width:1px}
@media(pointer:coarse),(max-width:600px){
  .arcane-ui [data-combobox-trigger=win95],
  .arcane-ui [data-combobox-popup][data-menu-style=win95] [role=option]{min-height:44px!important}
}
''';
