part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

Map<String, String> _printSelectPanel(a.ArcaneTheme theme) => {
  ..._printMenuSkin(theme, bar: false, contextual: false).panel,
  'width': '192px',
  'max-height': '320px',
  'overflow-y': 'auto',
  // Keep both select and combobox rows aligned when a filter changes
  // whether the list needs a scrollbar.
  'scrollbar-gutter': 'stable',
  'overscroll-behavior': 'contain',
  'font-size': '1rem',
  'font-weight': '400',
  '--picker-fill': _color(theme.colors.roles!.muted),
};

Map<String, String> _printSelectOption(
  a.ArcaneTheme theme, {
  required bool selected,
  required bool disabled,
}) {
  final comic = theme.controls!.buttonStyle == a.ButtonStyleId.neucomic;
  final p = theme.colors.roles!;
  return {
    'display': 'flex',
    'align-items': 'center',
    'gap': '.75rem',
    'width': 'calc(100% - 8px)',
    'min-height': '0',
    'margin': '2px 4px',
    'padding': '.625rem .875rem',
    'font-family': 'Akzidenz-GroteskPro, sans-serif',
    'font-size': '.875rem',
    'line-height': comic ? '1.4' : 'normal',
    'font-weight': selected ? (comic ? '800' : '700') : '600',
    'text-align': 'start',
    'color': _color(p.foreground),
    'background': !selected
        ? 'transparent'
        : comic
        ? (p.isDark ? '#383d44' : '#e5dfd2')
        : 'var(--picker-fill)',
    'border':
        '2px solid ${selected ? 'var(--print-menu-edge)' : 'transparent'}',
    'border-radius': comic ? '1px' : '0',
    if (selected && !comic) ...{
      'transform': 'translate(-1px,-1px)',
      'box-shadow': 'var(--print-menu-lift)',
    },
    if (disabled) ...{'opacity': comic ? '.45' : '.5', 'cursor': 'not-allowed'},
  };
}

const _selectPopupCss = '''
.arcane-ui [data-select-trigger]{
  display:block;white-space:nowrap;text-overflow:ellipsis;overflow:hidden;cursor:pointer;
}
.arcane-ui [data-select-trigger]:disabled{cursor:not-allowed}
.arcane-ui [data-select-trigger][data-default-arrow]{white-space:normal;overflow-wrap:anywhere}
.arcane-ui [data-select-trigger][data-default-arrow]::after{
  content:"⌄" / "";position:absolute;inset-inline-end:.75rem;top:50%;transform:translateY(-50%)
}
.arcane-ui [data-print-picker] [role=option]:not(:disabled,[aria-disabled=true]):is(:hover,:focus-visible,[data-highlighted=true]){
  background:var(--picker-fill)!important;border-color:var(--print-menu-edge)!important;
  box-shadow:var(--print-menu-lift);transform:translate(-1px,-1px)
}
.arcane-ui [data-print-picker=neucomic] [role=option]:focus-visible{
  transform:none;outline:2px solid currentColor;outline-offset:0
}
.arcane-ui [data-print-picker=neubrutalism] [role=option]:focus-visible{
  outline:3px solid currentColor;outline-offset:0
}
@media(prefers-reduced-motion:no-preference){
  .arcane-ui [data-print-picker]{transform-origin:center top;animation:arcane-print-menu-enter var(--print-menu-enter,0s)}
  .arcane-ui [data-print-picker] [role=option]{transition:background-color var(--print-menu-state,0s) cubic-bezier(.2,.75,.25,1)}
}
''';

/// Share the dropdown's placement, focus, keyboard and theme handling. A
/// select keeps the field label and value, with listbox/option semantics.
class _SelectField {
  final a.ArcaneSelect model;
  final _Control control;
  final a.FieldFace? face;

  const _SelectField(this.model, this.control, this.face);

  bool get required => model.required || control.scope?.label?.required == true;
  bool get printStyle => face != null && (face!.comic || face!.brutal);
  bool get disabled => !model.enabled || control.disabled;

  // The illustrated themes give select options different typography and
  // checked backgrounds from command items, shared with their comboboxes.
  _MenuSkin printSkin(a.ArcaneTheme theme) => _MenuSkin(
    panel: _printSelectPanel(theme),
    separator: const {},
    indicators: (_, _) => const [],
    row: (item, checked, _) => _printSelectOption(
      theme,
      selected: checked == true,
      disabled: !item.enabled,
    ),
  );

  _Menu menu(_Host host, a.ArcaneTheme theme) {
    final selected = model.selection;
    final name =
        model.ariaLabel ??
        model.label ??
        control.scope?.label?.text ??
        'Options';
    return _Menu(
      a.ArcaneDropdownMenu(
        id: '${control.id}-listbox',
        trigger: model,
        triggerLabel: name,
        menuLabel: name,
        fullWidth: true,
        items: [
          for (final item in model.options)
            a.MenuItemRadio(
              label: item.label,
              value: item.value,
              group: control.id,
              selected: item.value == selected,
              disabled: disabled || item.disabled,
              onChanged: model.select,
            ),
        ],
      ),
      host,
      theme,
      field: this,
    );
  }

  h.Component trigger(
    a.ArcaneTheme theme,
    Map<String, String> attributes,
    Map<String, h.EventCallback> events,
    bool enabled,
    bool open,
    bool invalid,
  ) {
    final selected = model.options
        .where((item) => item.value == model.value)
        .firstOrNull;
    final field = face;
    return _el(
      'button',
      attrs: {
        ...attributes,
        ...control.attributes..remove('required'),
        'type': 'button',
        'role': 'combobox',
        'data-select-trigger': '',
        if (field == null) 'data-default-arrow': '',
        'aria-haspopup': 'listbox',
        'aria-expanded': '$open',
        'aria-label': ?model.ariaLabel,
        if (required) 'aria-required': 'true',
        if (invalid) 'aria-invalid': 'true',
        if (!enabled) 'disabled': '',
        'value': selected?.value ?? '',
      },
      css: {
        'text-align': 'start',
        if (field != null || model.fullWidth) 'width': '100%',
        if (field == null) ...{
          ..._controlStyle(theme, model.size.buttonSize),
          'position': 'relative',
          'font-weight': 'inherit',
          'padding-inline-end': '2rem',
        } else
          ..._fieldStyle(field),
      },
      events: events,
      children: [h.Component.text(selected?.label ?? model.placeholder ?? '')],
    );
  }

  // Only named or required fields need a form control. A hidden text field
  // participates in constraint validation, unlike an input of type hidden.
  h.Component formValue(a.VoidCallback invalid) => _el(
    'input',
    attrs: {
      'type': required ? 'text' : 'hidden',
      'hidden': '',
      'name': ?model.name,
      'value': model.selection ?? '',
      if (required) 'required': '',
      if (disabled) 'disabled': '',
    },
    events: {
      if (required)
        'invalid': (event) {
          event.preventDefault();
          final input = event.currentTarget as web.HTMLInputElement;
          final trigger = input.previousElementSibling as web.HTMLElement;
          invalid();
          trigger.focus();
        },
    },
  );
}
