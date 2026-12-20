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
.arcane-ui .au-picker [data-select-trigger]{
  width:100%;display:block;white-space:nowrap;text-overflow:ellipsis;overflow:hidden;cursor:pointer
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

// Keep the native select as the labelled, validated form field. Only the
// popup and its keyboard focus are replaced by the print stylesheets.
class _SelectPopup extends h.StatefulComponent {
  final a.ArcaneSelect model;
  final _Control control;
  final a.ArcaneTheme theme;
  final h.Component Function(Map<String, String>, Map<String, h.EventCallback>)
  native;
  const _SelectPopup(this.model, this.control, this.theme, this.native);

  @override
  h.State<_SelectPopup> createState() => _SelectPopupState();
}

class _SelectPopupState extends h.State<_SelectPopup> {
  bool open = false;
  a.VoidCallback? detach;
  a.ArcaneSelect get model => component.model;
  bool get enabled => model.enabled && !component.control.disabled;
  String get id => '${component.control.id}-listbox';

  List<int> get indices => [
    for (final (index, item) in model.options.indexed)
      if (!item.disabled) index,
  ];

  @override
  void dispose() {
    detach?.call();
    super.dispose();
  }

  @override
  void didUpdateComponent(_SelectPopup previous) {
    super.didUpdateComponent(previous);
    if (open && (!enabled || indices.isEmpty)) {
      detach?.call();
      detach = null;
      open = false;
    }
  }

  void close({bool restore = true}) {
    if (!mounted || !open) return;
    detach?.call();
    detach = null;
    if (restore) browser.focusMenu(context, null);
    setState(() => open = false);
  }

  void show() {
    if (!enabled || open || indices.isEmpty) return;
    setState(() => open = true);
    context.binding.addPostFrameCallback(() {
      if (!mounted || !open) return;
      final cleanup = browser.anchorMenu(
        context,
        a.DropdownAlignment.left,
        () => close(restore: false),
      );
      if (!mounted || !open) {
        cleanup();
        return;
      }
      detach = cleanup;
      final index = model.options.indexWhere(
        (item) => !item.disabled && item.value == model.selection,
      );
      browser.focusMenu(context, index < 0 ? indices.first : index);
    });
  }

  void choose(int index, web.Event event) {
    if (!open || !enabled || model.options[index].disabled) return;
    final option = event.currentTarget as web.HTMLElement;
    final input =
        option.parentElement!.previousElementSibling as web.HTMLSelectElement;
    final value = model.options[index].value;
    close();
    if (input.value == value) return;
    input.value = value;
    input.dispatchEvent(web.Event('input', web.EventInit(bubbles: true)));
    input.dispatchEvent(web.Event('change', web.EventInit(bubbles: true)));
  }

  void navigate(web.KeyboardEvent event, int index) {
    if (event.ctrlKey || event.metaKey) return;
    final key = event.key;
    if (key == 'Tab') {
      close();
      return;
    }
    if (key == 'Escape') {
      event.preventDefault();
      event.stopPropagation();
      close();
      return;
    }
    final entries = indices;
    final at = entries.indexOf(index);
    int? next = switch (key) {
      'ArrowDown' => entries[(at + 1) % entries.length],
      'ArrowUp' => entries[(at - 1) % entries.length],
      'Home' => entries.first,
      'End' => entries.last,
      _ => null,
    };
    if (key.length == 1 && key != ' ') {
      for (var i = 1; i <= entries.length; i++) {
        final candidate = entries[(at + i) % entries.length];
        if (model.options[candidate].label.toLowerCase().startsWith(
          key.toLowerCase(),
        )) {
          next = candidate;
          break;
        }
      }
    }
    if (next == null) return;
    event.preventDefault();
    browser.focusMenu(context, next);
  }

  @override
  h.Component build(h.BuildContext context) {
    final theme = component.theme;
    return _el(
      'div',
      children: [
        component.native(
          {
            'data-select-trigger': '',
            'aria-haspopup': 'listbox',
            'aria-expanded': '$open',
            if (open) 'aria-controls': id,
          },
          {
            if (enabled) ...{
              'mousedown': (e) => e.preventDefault(),
              'click': (e) {
                e.preventDefault();
                if (open) {
                  close();
                } else {
                  show();
                }
              },
              'keydown': (event) {
                final e = event as web.KeyboardEvent;
                if (e.ctrlKey || e.metaKey) return;
                if (const [
                  'ArrowDown',
                  'ArrowUp',
                  'Enter',
                  ' ',
                  'F4',
                ].contains(e.key)) {
                  e.preventDefault();
                  if (!e.repeat) show();
                }
              },
            },
          },
        ),
        if (open)
          _el(
            'div',
            attrs: {
              'id': id,
              'role': 'listbox',
              'popover': 'manual',
              'aria-label': model.ariaLabel ?? model.label ?? 'Options',
              'data-select-popup': '',
              'data-menu-style': theme.controls!.buttonStyle!.name,
              'data-print-picker': theme.controls!.buttonStyle!.name,
            },
            css: {
              ..._printSelectPanel(theme),
              'position': 'fixed',
              'inset': 'auto',
              'margin': '0',
              'z-index': '1000',
            },
            children: [
              for (final (index, item) in model.options.indexed)
                _el(
                  'button',
                  key: h.ValueKey(item.value),
                  attrs: {
                    'type': 'button',
                    'role': 'option',
                    'tabindex': '-1',
                    'aria-selected': '${item.value == model.selection}',
                    'data-menu-index': '$index',
                    if (item.disabled) 'disabled': '',
                  },
                  css: _printSelectOption(
                    theme,
                    selected: item.value == model.selection,
                    disabled: item.disabled,
                  ),
                  events: {
                    'keydown': (e) => navigate(e as web.KeyboardEvent, index),
                    if (!item.disabled) 'click': (e) => choose(index, e),
                  },
                  children: [h.Component.text(item.label)],
                ),
            ],
          ),
      ],
    );
  }
}
