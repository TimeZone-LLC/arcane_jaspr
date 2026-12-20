part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _otpSlots(
  a.OtpSlots slots,
  _Host host,
  a.ArcaneTheme theme,
  a.ArcaneFieldScope? scope,
) => _WithId(host, (fallback) {
  final config = slots.config;
  final control = _Control(scope, fallback, config.error);
  final disabled = control.disabled || config.disabled;
  final size = a.ComponentSize.values.byName(config.size.name).buttonSize;
  final face = size == a.ButtonSize.md ? theme.fieldFace(size) : null;
  final compact = face != null && (face.minimal || face.shadcn);
  final shrinkDigits = face != null && (face.comic || face.brutal || compact);
  final width = math.max(44.0, theme.controlHeight(size));

  void focus(web.HTMLInputElement field, int index) {
    final root = field.closest('[data-code-fields]');
    final next =
        root?.querySelector('[data-digit="$index"]') as web.HTMLInputElement?;
    if (next == null || next.matches(':disabled')) return;
    next.focus();
    next.select();
  }

  h.Component digit(int i) {
    void apply(web.HTMLInputElement field, String raw) {
      if (disabled || field.matches(':disabled') || field.readOnly) return;
      final result = slots.edit(i, raw);
      if (result == null) return;
      if (field.value != result.value) field.value = result.value;
      if (result.focus case final index?) focus(field, index);
    }

    // Write the value only after hydration. The server never serializes
    // the user's digits, even when the editor is configured for clear text.
    return _Editable(
      slots.values[i],
      key: h.ValueKey(i),
      hydrateValue: true,
      controlled: true,
      _el(
        'span',
        css: {
          if (shrinkDigits) ...{
            // Wrap before the borders and a scaled digit consume the slot.
            'width': _px(face.digitWidth),
            'flex': face.brutal ? '1 1 1.2rem' : '1 1 1.25rem',
            'max-width': 'max(${_px(face.digitWidth)}, 1.25rem)',
            'min-width': '0',
          },
        },
        children: [
          _el(
            'input',
            attrs: {
              ...control.attributes,
              if (i > 0) 'id': '${control.id}-$i',
              'data-digit': '$i',
              'aria-label': slots.name(i, scope?.label?.text),
              'type': config.obscure ? 'password' : 'tel',
              'inputmode': 'numeric',
              'autocomplete': i == 0 ? 'one-time-code' : 'off',
              'pattern': '[0-9]',
              if (disabled) 'disabled': '',
              if (config.readOnly) 'readonly': '',
            },
            css: {
              'text-align': 'center',
              if (face == null) ...{
                ..._controlStyle(theme, size),
                'width': 'max(${_px(width)}, 2em)',
                'min-height': _px(width),
                'padding-inline': '2px',
              } else ...{
                ..._fieldStyle(face),
                'display': 'block',
                'box-sizing': 'border-box',
                'width': shrinkDigits
                    ? '100%'
                    : face.ascii
                    ? '2.5ch'
                    : 'max(${_px(face.digitWidth)}, 1.5em)',
                'min-height': 'max(${_px(face.digitHeight)}, 1.5em)',
                if (!face.ascii) 'height': _px(face.digitHeight),
                'padding': '0',
                'font-family': _family(face.digitFont),
                'font-size': '${face.digitSize / 16}rem',
                'font-weight': '${face.digitWeight}',
                if (face.brutal || face.classic) 'line-height': 'normal',
                if (face.ascii) 'line-height': '1.6',
                'color': _color(face.digitInk(slots.values[i].isNotEmpty)),
                'background': _color(
                  face.digitFill(slots.values[i].isNotEmpty),
                ),
                if (face.brutal && slots.values[i].isNotEmpty) ...{
                  'translate':
                      '${_px(face.digitOffset(true))} ${_px(face.digitOffset(true))}',
                  '--field-edge': _color(face.shadowColor),
                  '--field-active': _color(face.shadowColor),
                },
                if (face.ascii) 'text-decoration': 'underline',
              },
            },
            events: {
              'focus': (e) => (e.target as web.HTMLInputElement).select(),
              'click': (e) {
                final field = e.target as web.HTMLInputElement;
                // WebKit positions the caret after the touch click finishes.
                Timer.run(() {
                  if (field.isConnected && field.matches(':focus')) {
                    field.select();
                  }
                });
              },
              'input': (e) {
                if ((e as web.InputEvent).isComposing) return;
                final field = e.target as web.HTMLInputElement;
                apply(field, field.value);
              },
              'paste': (e) {
                final raw = (e as web.ClipboardEvent).clipboardData?.getData(
                  'text/plain',
                );
                if (raw == null) return;
                e.preventDefault();
                if (raw.contains(RegExp('[0-9]'))) {
                  apply(e.target as web.HTMLInputElement, raw);
                }
              },
              'keydown': (e) {
                final key = e as web.KeyboardEvent;
                if (key.isComposing ||
                    key.ctrlKey ||
                    key.altKey ||
                    key.metaKey) {
                  return;
                }
                final field = key.target as web.HTMLInputElement;
                if (disabled || field.matches(':disabled')) return;
                if (field.value.isNotEmpty &&
                    !field.readOnly &&
                    (key.key == 'Backspace' ||
                        key.key == 'Delete' ||
                        RegExp(r'^[0-9]$').hasMatch(key.key))) {
                  field.select();
                }
                final delta = switch (key.key) {
                  'ArrowLeft' => -1,
                  'ArrowRight' => 1,
                  'Backspace' when field.value.isEmpty && !field.readOnly => -1,
                  _ => 0,
                };
                if (delta == 0) return;
                e.preventDefault();
                focus(field, (i + delta).clamp(0, config.length - 1));
              },
            },
          ),
        ],
      ),
    );
  }

  return control.wrap(
    config.label,
    _el(
      'div',
      attrs: {
        'data-code-fields': '',
        if (face != null) 'data-field': face.style.name,
        'role': 'group',
        'aria-label': config.label ?? scope?.label?.text ?? 'Verification code',
      },
      css: {
        'display': 'flex',
        'flex-wrap': 'wrap',
        if (shrinkDigits && !compact)
          'gap': 'clamp(4px, 1vw, ${_px(face.digitGap)})'
        else
          'gap': face?.ascii == true ? '.6ch' : _px(face?.digitGap ?? 6),
        'align-items': 'center',
      },
      children: [
        for (var i = 0; i < config.length; i++) ...[
          if (i == config.separatorPosition && config.separator != null)
            _el(
              'span',
              attrs: {'aria-hidden': 'true'},
              children: [h.Component.text(config.separator!)],
            ),
          digit(i),
        ],
      ],
    ),
  );
});
