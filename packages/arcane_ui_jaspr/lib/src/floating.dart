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
    final theme = component.theme;
    final p = theme.colors;
    final style = !visible || surface.tooltip || p.roles == null
        ? null
        : theme.controls?.buttonStyle;
    final modern =
        style == a.ButtonStyleId.minimalism || style == a.ButtonStyleId.shadcn;
    final print =
        style == a.ButtonStyleId.neucomic ||
        style == a.ButtonStyleId.neubrutalism;
    final arrow = card.showArrow && (modern || print);
    final content = surface.content;
    final plain =
        content is a.Text &&
        content.color == null &&
        content.style?.color == null &&
        !content.muted;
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
              if (style != null) 'data-floating-style': style.name,
              if (style != null && plain) 'data-floating-ink': '',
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
              if (style != null)
                ..._floatingPanel(theme, style, card.maxWidth)
              else ...{
                'padding': surface.tooltip ? '6px 10px' : '12px',
                'border': '1px solid ${_color(p.muted)}',
                'border-radius': _px(component.theme.radius),
                'background': _color(p.surface),
                'color': _color(p.ink),
                'box-shadow': '0 6px 22px rgba(0,0,0,.14)',
              },
              if (arrow) 'overflow': 'visible',
              if (surface.tooltip || passThrough) 'pointer-events': 'none',
            },
            children: [
              if (arrow) ...[
                _el(
                  'span',
                  attrs: {'aria-hidden': 'true', 'data-floating-arrow': ''},
                ),
                // Keep long content scrollable without clipping the arrow.
                _el(
                  'div',
                  attrs: {'data-floating-body': ''},
                  css: {
                    'overflow': 'auto',
                    'max-height': 'calc(100dvh - 50px)',
                  },
                  children: [component.host.render(content)],
                ),
              ] else
                component.host.render(content),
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

// Popovers share the menu paper, palette and shadows. The content insets
// and wrapping widths belong to the floating surfaces.
Map<String, String> _floatingPanel(
  a.ArcaneTheme theme,
  a.ButtonStyleId style,
  double? limit,
) {
  final panel = switch (style) {
    a.ButtonStyleId.ascii || a.ButtonStyleId.win95 => _classicMenuSkin(
      theme,
      bar: false,
      contextual: false,
    ).panel,
    a.ButtonStyleId.neucomic || a.ButtonStyleId.neubrutalism => _printMenuSkin(
      theme,
      bar: false,
      contextual: false,
    ).panel,
    // Neon uses the solid context surface. Minimalism's context menu has
    // an input border, while its floating cards use the regular edge.
    _ => _modernMenuSkin(
      theme,
      bar: false,
      contextual: style == a.ButtonStyleId.neon,
    ).panel,
  };
  // Neon floating cards have opaque paper. The menu's backdrop blur
  // would filter the page beneath a fully opaque surface.
  panel.remove('backdrop-filter');
  panel.remove('-webkit-backdrop-filter');
  final maximum =
      'min(${limit ?? (style == a.ButtonStyleId.ascii ? 384 : 360)}px, calc(100vw - 16px))';
  final minimum = switch (style) {
    a.ButtonStyleId.win95 => 160,
    a.ButtonStyleId.neucomic || a.ButtonStyleId.neubrutalism => 220,
    a.ButtonStyleId.shadcn || a.ButtonStyleId.minimalism => 180,
    _ => 0,
  };
  return {
    ...panel,
    'width': 'max-content',
    'min-width': 'min(${minimum}px, $maximum)',
    'max-width': maximum,
    'font-size': '1rem',
    'line-height': panel['line-height'] ?? '1.6',
    if (style == a.ButtonStyleId.ascii) ...{
      'width': 'min(24rem, calc(100vw - 4.5rem + 1px))',
      'padding': '.5rem 1rem',
      'background': _color(theme.colors.roles!.background),
    },
    if (style == a.ButtonStyleId.minimalism ||
        style == a.ButtonStyleId.shadcn) ...{
      'width': limit == null ? '180px' : 'max-content',
      'padding': '1rem',
    },
    if (style == a.ButtonStyleId.neucomic ||
        style == a.ButtonStyleId.neubrutalism)
      'padding': '14px 16px',
    if (style == a.ButtonStyleId.win95 && limit == null)
      'width': 'var(--win-floating-width,max-content)',
  };
}

final _floatingCss =
    '''
.arcane-ui [data-floating-ink] > span:not([data-floating-arrow]),
.arcane-ui [data-floating-ink] > [data-floating-body] > span{color:inherit!important}
@media(max-width:35rem){
  .arcane-ui [data-floating-style=win95]{--win-floating-width:160px}
}
.arcane-ui [data-floating-style=ascii]::before,
.arcane-ui [data-floating-style=ascii]::after{
  display:block;white-space:pre;overflow:hidden;color:var(--menu-rule);user-select:none
}
.arcane-ui [data-floating-style=ascii]::before{content:"╭─ ✦ ${'─' * 48}" / ""}
.arcane-ui [data-floating-style=ascii]::after{content:"╰${'─' * 48}" / ""}
.arcane-ui [data-floating-arrow]{
  position:absolute;width:12px;height:12px;pointer-events:none;
  background:inherit;border:inherit;border-radius:2px;
  clip-path:polygon(0 0,100% 0,0 100%)
}
.arcane-ui :is([data-floating-style=neucomic],[data-floating-style=neubrutalism]) > [data-floating-arrow]{
  width:10px;height:10px;background:none;border-width:2px 0 0 2px;border-radius:0;clip-path:none
}
.arcane-ui [data-floating-edge=top] > [data-floating-arrow]{top:-6px;left:50%;transform:translateX(-50%) rotate(45deg)}
.arcane-ui [data-floating-edge=bottom] > [data-floating-arrow]{bottom:-6px;left:50%;transform:translateX(-50%) rotate(225deg)}
.arcane-ui [data-floating-edge=left] > [data-floating-arrow]{left:-6px;top:50%;transform:translateY(-50%) rotate(-45deg)}
.arcane-ui [data-floating-edge=right] > [data-floating-arrow]{right:-6px;top:50%;transform:translateY(-50%) rotate(135deg)}
@media(prefers-reduced-motion:no-preference){
  .arcane-ui :is([data-floating-style=neucomic],[data-floating-style=neubrutalism]){
    transform-origin:center top;
    animation:arcane-print-menu-enter var(--print-menu-enter,0s)
  }
  .arcane-ui [data-floating-style=neubrutalism][data-floating-edge=top]{--print-menu-distance:-6px!important}
  .arcane-ui [data-floating-edge=bottom]{transform-origin:center bottom}
  .arcane-ui [data-floating-style=neucomic][data-floating-edge=bottom]{--print-menu-distance:3px!important}
}
''';
