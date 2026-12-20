part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

class _DatePopup extends h.StatefulComponent {
  final DatePickerControl control;
  final _Host host;
  final a.ArcaneTheme theme;
  const _DatePopup(this.control, this.host, this.theme);

  @override
  h.State<_DatePopup> createState() => _DatePopupState();
}

class _DatePopupState extends h.State<_DatePopup> {
  late final fallback = component.host.groupName();
  a.ArcaneDialog get panel => component.control.panel;
  a.VoidCallback? detach;
  bool outside = false;

  void attach() {
    context.binding.addPostFrameCallback(() {
      if (!mounted || !panel.isOpen || detach != null) return;
      detach = browser.anchorMenu(context, a.DropdownAlignment.left, () {
        outside = true;
        panel.onClose?.call();
      }, onEscape: () => panel.onClose?.call());
    });
  }

  @override
  void initState() {
    super.initState();
    if (panel.isOpen) attach();
  }

  @override
  void didUpdateComponent(_DatePopup oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!panel.isOpen) {
      detach?.call();
      detach = null;
      // Restore focus on selection or Escape, without stealing focus from
      // the target of an outside click. Range starts keep the panel open.
      if (oldComponent.control.panel.isOpen && !outside) {
        browser.focusMenu(context, null);
      }
    } else if (!oldComponent.control.panel.isOpen) {
      outside = false;
      attach();
    }
  }

  @override
  void dispose() {
    detach?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    final control = component.control;
    final host = component.host;
    final trigger = control.trigger;
    final face = trigger.face!;
    final field = face.field;
    final id = panel.id ?? fallback;
    final scope = a.ArcaneFieldScope.forControl(
      _context(context, host),
      trigger,
    );
    return _el(
      'div',
      css: {
        if (field.minimal || field.shadcn) ...{
          '--date-hover': _color(field.palette.accent),
          '--date-hover-ink': _color(field.palette.accentForeground),
        },
      },
      children: [
        _pickerTrigger(trigger, face, {
          ..._fieldAttributes(scope, trigger.id),
          'data-date-trigger': field.style.name,
          if (panel.isOpen) 'aria-controls': id,
        }, scope?.disabled == true),
        for (final extra in control.children)
          if (extra != trigger && extra != panel) host.render(extra),
        if (panel.isOpen)
          _el(
            'div',
            attrs: {
              'id': id,
              'role': 'dialog',
              'aria-label': panel.title ?? panel.defaultLabel,
              'popover': 'manual',
              'tabindex': '-1',
              'data-date-popup': field.style.name,
              if (field.brutal || field.comic)
                'data-menu-style': field.style.name,
            },
            css: _dateSurface(field, component.theme),
            children: [host.render(CalendarPopup(child: panel.child!))],
          ),
      ],
    );
  }
}

Map<String, String> _dateSurface(a.FieldFace field, a.ArcaneTheme theme) {
  final palette = field.palette;
  final dark = palette.isDark;
  final print = field.comic || field.brutal;
  final width = switch (field.style) {
    a.ButtonStyleId.ascii => 'min(18rem, 88vw)',
    a.ButtonStyleId.win95 => dark ? '280px' : '289px',
    a.ButtonStyleId.neon => 'min(320px, var(--date-width))',
    a.ButtonStyleId.neucomic => 'clamp(211px, var(--date-width), 306px)',
    a.ButtonStyleId.neubrutalism => 'clamp(203px, var(--date-width), 312px)',
    _ => 'clamp(219px, var(--date-width), 302px)',
  };
  return {
    if (print)
      ..._printMenuSkin(theme, bar: false, contextual: false).panel
    else if (field.classic || field.ascii) ...{
      ..._classicMenuSkin(theme, bar: false, contextual: false).panel,
      'background': _color(field.ascii ? palette.background : palette.card),
    } else ...{
      'border': 'none',
      'color': _color(palette.foreground),
      'background': field.neon ? _color(palette.background) : 'transparent',
      if (!field.neon)
        'box-shadow': _modernMenuSkin(
          theme,
          bar: false,
          contextual: false,
        ).panel['box-shadow']!,
      'border-radius': field.shadcn ? '8px' : '0',
    },
    'width': width,
    'padding': field.ascii
        ? '1rem'
        : field.classic
        ? '3px'
        : '0',
  };
}

const _datePopupCss = '''
/* A date field and its clear target share one face. Preserve the field
   under a held pointer, including the native Neon button bevel. */
.arcane-ui [data-date-trigger],.arcane-ui [data-date-trigger] + button{
  --control-hover:none;--control-pressed:none;--control-lift:none;--control-push:none;
  --control-pressed-filter:none;--control-pressed-opacity:1
}
.arcane-ui :is([data-date-trigger=shadcn],[data-date-trigger=minimalism]):enabled:hover{
  background:var(--date-hover)!important;color:var(--date-hover-ink)!important
}
.arcane-ui [data-date-trigger=ascii]:enabled:hover{color:var(--field-mark)!important}
.arcane-ui [data-date-trigger=win95]:focus{outline:1px dotted currentColor;outline-offset:-3px}
.arcane-ui [data-date-trigger=neucomic]:focus{outline:2px solid currentColor;outline-offset:3px}
.arcane-ui [data-date-trigger=neubrutalism]:focus{
  outline:3px solid currentColor;outline-offset:2px;
  box-shadow:var(--field-raised) var(--field-raised) var(--field-shadow)!important
}
@media(prefers-reduced-motion:no-preference){
  .arcane-ui [data-date-trigger=neubrutalism]:focus{transform:translate(-1px,-1px)}
}
.arcane-ui [data-date-popup] {
  position:fixed;inset:auto;margin:0;overflow:auto;overscroll-behavior:contain;
  max-width:calc(100vw - 16px);box-sizing:border-box;scrollbar-width:thin
}
''';
