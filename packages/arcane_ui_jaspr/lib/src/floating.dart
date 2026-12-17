part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

class _Floating extends h.StatefulComponent {
  final a.FloatingSurface surface;
  final _Host host;
  final a.ArcaneTheme theme;
  final bool disabled;
  const _Floating(this.surface, this.host, this.theme, this.disabled);
  @override
  h.State<_Floating> createState() => _FloatingState();
}

class _FloatingState extends h.State<_Floating> {
  late final fallback = component.host.groupName();
  a.VoidCallback? detach;
  a.FloatingSurface get surface => component.surface;
  bool get visible => surface.open && !component.disabled;
  a.ArcaneHoverCard get card => surface.card;

  @override
  void initState() {
    super.initState();
    if (visible) place();
  }

  void place({bool focus = false}) {
    context.binding.addPostFrameCallback(() {
      if (!mounted || !visible || detach != null) return;
      final release = browser.anchorMenu(
        context,
        a.DropdownAlignment.center,
        () => surface.dismiss(),
        floating: card,
        onEscape: card.closeOnEscape
            ? () {
                surface.dismiss();
                if (!surface.hover) browser.focusFloating(context, false);
              }
            : null,
      );
      if (!mounted || !visible) {
        release();
        return;
      }
      detach = release;
      if (focus && card.triggerType == a.FloatingTrigger.click) {
        browser.focusFloating(context, true);
      }
    });
  }

  @override
  void didUpdateComponent(_Floating oldComponent) {
    super.didUpdateComponent(oldComponent);
    final old = oldComponent.surface;
    if (!visible ||
        old.card.position != card.position ||
        old.card.triggerType != card.triggerType ||
        old.card.trigger.runtimeType != card.trigger.runtimeType ||
        old.card.offset != card.offset ||
        old.card.closeOnEscape != card.closeOnEscape ||
        old.card.closeOnOutsideClick != card.closeOnOutsideClick) {
      detach?.call();
      detach = null;
    }
    if (visible && detach == null) {
      place(focus: !old.open || oldComponent.disabled);
    }
  }

  @override
  void dispose() {
    detach?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    final id = card.id ?? fallback;
    final source = surface.trigger;
    final passThrough = surface.passThrough && !surface.tooltip;
    bool enabled(web.Event event) =>
        !(event.currentTarget as web.Element).matches('fieldset:disabled *');
    final attrs = {
      if (!surface.hover) ...{
        'aria-expanded': '$visible',
        'aria-haspopup': 'dialog',
        if (visible) 'aria-controls': id,
      } else if (visible)
        'aria-describedby': id,
    };
    final trigger = source is a.Button
        ? _button(
            source,
            component.theme,
            component.host,
            formContext: _context(context, component.host),
            attributes: attrs,
            disabled: component.disabled,
          )
        : _el(
            'div',
            attrs: {
              ...attrs,
              if (source is! a.IconButton && !component.disabled)
                'tabindex': '0',
            },
            children: [component.host.render(source)],
          );
    final p = component.theme.colors;
    return _el(
      'div',
      css: {'width': 'fit-content', 'max-width': '100%'},
      events: {
        if (surface.hover && !component.disabled) ...{
          'pointerenter': (event) {
            if (!enabled(event)) return;
            if ((event as web.PointerEvent).pointerType == 'mouse') {
              surface.enter(true);
            }
          },
          'pointerleave': (event) {
            if (!enabled(event)) return;
            if ((event as web.PointerEvent).pointerType == 'mouse') {
              surface.enter(false);
            }
          },
          'focusin': (e) {
            if (!enabled(e)) return;
            final previous = browser.relatedFocus(e as web.FocusEvent);
            final root = e.currentTarget as web.Element;
            if ((previous == null || !root.contains(previous)) &&
                (e.target as web.Element).matches(':focus-visible')) {
              surface.focus(true);
            }
          },
          'focusout': (e) {
            if (!enabled(e)) return;
            final next = browser.relatedFocus(e as web.FocusEvent);
            if (next == null ||
                !(e.currentTarget as web.Element).contains(next)) {
              surface.focus(false);
            }
          },
          if (card.closeOnPress || card.onPress != null)
            'pointerdown': (e) {
              if (enabled(e)) (surface.press ?? surface.dismiss)();
            },
        },
      },
      children: [
        trigger,
        if (visible)
          _el(
            'div',
            attrs: {
              'id': id,
              'popover': 'manual',
              if (passThrough) 'data-arcane-pass-through': '',
              'role': surface.hover ? 'tooltip' : 'dialog',
              if (!surface.hover) ...{
                'tabindex': '-1',
                'aria-label': source is a.Button
                    ? source.accessibleName ?? 'Details'
                    : 'Details',
              },
            },
            css: {
              'position': 'fixed',
              'inset': 'auto',
              'margin': '0',
              'z-index': '1000',
              'overflow': 'auto',
              'box-sizing': 'border-box',
              'width': 'max-content',
              'max-width':
                  'min(${card.maxWidth ?? (card.isTextTooltip ? 250 : 360)}px, calc(100vw - 16px))',
              'max-height': 'calc(100dvh - 16px)',
              'padding': surface.tooltip ? '6px 10px' : '12px',
              'border': '1px solid ${_color(p.muted)}',
              'border-radius': _px(component.theme.radius),
              'background': _color(p.surface),
              'color': _color(p.ink),
              'box-shadow': '0 6px 22px rgba(0,0,0,.14)',
              if (surface.tooltip || passThrough) 'pointer-events': 'none',
            },
            children: [
              component.host.render(surface.content),
              // Bare ArcaneApp trees can render a popup without theme CSS.
              if (passThrough) _passThroughControls(),
            ],
          ),
      ],
    );
  }
}

h.Component _passThroughControls() => _el(
  'style',
  children: [
    const h.Component.text(
      '[data-arcane-pass-through] :is(a[href],button,input,select,textarea,summary,[tabindex]:not([tabindex="-1"])){pointer-events:auto}',
    ),
  ],
);
