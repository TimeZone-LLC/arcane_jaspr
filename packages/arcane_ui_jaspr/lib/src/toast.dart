part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

class _Toast extends h.StatefulComponent {
  final a.ToastSurface model;
  final h.Component content;
  final bool reducedMotion;
  const _Toast(this.model, this.content, this.reducedMotion);
  @override
  h.State<_Toast> createState() => _ToastState();
}

class _ToastState extends h.State<_Toast> {
  web.HTMLElement? previous, focusRegion;

  @override
  void initState() {
    super.initState();
    if (const bool.fromEnvironment('dart.library.js_interop')) {
      context.binding.addPostFrameCallback(() {
        if (mounted) component.model.onPresent();
      });
    }
  }

  @override
  void dispose() {
    final target = previous;
    if (target != null && target.isConnected) {
      // If an action moved focus to a dialog, leave the new focus alone.
      if (web.document.activeElement == web.document.body ||
          focusRegion?.contains(web.document.activeElement) == true) {
        target.focus();
      }
    }
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    final model = component.model;
    final position = model.position;
    final top = position.isTop;
    final area = _ViewInsets.of(context);
    final above =
        'calc(${_px(area.top)} + max(12px, env(safe-area-inset-top)))';
    final below =
        'calc(${_px(area.bottom)} + max(12px, env(safe-area-inset-bottom)))';
    final align = _toastAlignment(position);
    final dismiss = model.content.dismiss;
    return _el(
      'div',
      attrs: {
        'data-toast': position.name,
        'data-state': model.isExiting ? 'closed' : 'open',
        if (model.isHovered) 'data-hovered': 'true',
        if (model.isExiting) 'inert': '',
        if (model.id != null)
          if (model.stacked) 'data-toast-id': model.id! else 'id': model.id!,
      },
      css: model.stacked
          ? {
              'width': 'min(380px, 100%)',
              'align-self': align,
              'flex': 'none',
              'pointer-events': 'none',
            }
          : {
              'display': 'flex',
              'justify-content': align,
              'position': 'fixed',
              'z-index': '990',
              'left': 'max(12px, env(safe-area-inset-left))',
              'right': 'max(12px, env(safe-area-inset-right))',
              if (top) 'top': above else 'bottom': below,
              'pointer-events': 'none',
            },
      children: [
        _el(
          'div',
          attrs: {if (model.passThrough) 'data-arcane-pass-through': ''},
          css: {
            'pointer-events': model.passThrough || model.isExiting
                ? 'none'
                : 'auto',
            'opacity': model.isExiting ? '0' : '1',
            if (!component.reducedMotion) 'transition': 'opacity 200ms ease',
            'width': 'min(380px, 100%)',
            if (!model.stacked) 'max-height': 'calc(100dvh - $above - $below)',
            if (!model.stacked) 'overflow': 'auto',
            'overflow-wrap': 'anywhere',
          },
          events: {
            'mouseenter': (_) => model.onHover(true),
            'mouseleave': (_) => model.onHover(false),
            'focusin': (e) {
              final parent = e.currentTarget as web.HTMLElement;
              final source = browser.relatedFocus(e as web.FocusEvent);
              if (source != null && !parent.contains(source)) {
                previous = source;
                focusRegion = parent;
              }
              model.onFocus(true);
            },
            'focusout': (e) {
              final target = browser.relatedFocus(e as web.FocusEvent);
              if (target != null &&
                  (e.currentTarget as web.HTMLElement).contains(target)) {
                return;
              }
              if (target != null) previous = null;
              model.onFocus(false);
            },
            if (dismiss != null)
              'keydown': (e) {
                if ((e as web.KeyboardEvent).key == 'Escape') {
                  e.preventDefault();
                  e.stopPropagation();
                  dismiss();
                }
              },
          },
          children: [
            component.content,
            if (model.passThrough) _passThroughControls(),
          ],
        ),
      ],
    );
  }
}

String _toastAlignment(a.ToastPosition position) => switch (position) {
  a.ToastPosition.topLeft || a.ToastPosition.bottomLeft => 'flex-start',
  a.ToastPosition.topRight || a.ToastPosition.bottomRight => 'flex-end',
  _ => 'center',
};

h.Component _toastStack(a.ToastStack stack, _Host host, _ViewInsets area) {
  final top = stack.edge(true);
  final bottom = stack.edge(false);
  final split = top.isNotEmpty && bottom.isNotEmpty;
  final edge = _px(stack.edgeOffset);
  final offset = _px(stack.offset);
  final gap = _px(stack.gap);
  final above = 'calc(${_px(area.top)} + max($edge, env(safe-area-inset-top)))';
  final below =
      'calc(${_px(area.bottom)} + max($edge, env(safe-area-inset-bottom)))';
  final room = '100dvh - $above - $below';
  h.Component region(bool upper, List<a.ArcaneToast> entries) => _el(
    'div',
    key: h.ValueKey(upper),
    attrs: {'data-toast-stack': upper ? 'top' : 'bottom'},
    css: {
      'position': 'fixed',
      'display': 'flex',
      'flex-direction': 'column',
      'gap': gap,
      'z-index': '990',
      'left': 'max($offset, env(safe-area-inset-left))',
      'right': 'max($offset, env(safe-area-inset-right))',
      if (upper) 'top': above else 'bottom': below,
      'max-height': split ? 'calc(($room - $gap) / 2)' : 'calc($room)',
      'pointer-events': 'none',
      'overflow-y': 'auto',
    },
    children: entries.map(host.render).toList(),
  );
  return _el(
    'div',
    css: {'display': 'contents'},
    children: [
      if (top.isNotEmpty) region(true, top),
      if (bottom.isNotEmpty) region(false, bottom),
    ],
  );
}
