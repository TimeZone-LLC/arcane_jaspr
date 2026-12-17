part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _resizable(a.ResizableLayout layout, _Host host) {
  final across = layout.horizontal;
  return _el(
    'div',
    css: {
      'display': 'flex',
      'flex-direction': across ? 'row' : 'column',
      'height': _px(layout.config.height),
      'width': '100%',
      'min-width': '0',
    },
    children: [
      for (final (i, panel) in layout.config.panels.indexed) ...[
        _el(
          'div',
          attrs: {
            'role': 'region',
            'aria-label': layout.label(i),
            if (layout.sizes[i] == 0) 'inert': '' else 'tabindex': '0',
          },
          css: {
            'flex': '${layout.sizes[i]} 1 0px',
            'min-height': '0',
            'min-width': '0',
            'overflow': 'auto',
            if (layout.sizes[i] == 0) 'visibility': 'hidden',
          },
          children: [host.render(panel.child)],
        ),
        if (i + 1 < layout.sizes.length) _SplitHandle(layout, i),
      ],
    ],
  );
}

class _SplitHandle extends h.StatefulComponent {
  final a.ResizableLayout layout;
  final int index;
  const _SplitHandle(this.layout, this.index);
  @override
  h.State<_SplitHandle> createState() => _SplitHandleState();
}

class _SplitHandleState extends h.State<_SplitHandle> {
  int? pointer;
  double last = 0;
  bool get across => component.layout.horizontal;
  double coordinate(web.PointerEvent e) => browser.resizeCoordinate(e, across);
  bool rtl(web.Element node) =>
      web.window.getComputedStyle(node).direction == 'rtl';

  @override
  h.Component build(h.BuildContext context) {
    final layout = component.layout;
    final i = component.index;
    final (low, high) = layout.limits(i);
    final thickness = _px(layout.config.handleSize);
    return _el(
      'div',
      attrs: {
        'role': 'separator',
        'tabindex': '0',
        'aria-label': 'Resize ${layout.label(i)}',
        'aria-orientation': across ? 'vertical' : 'horizontal',
        'aria-valuemin': '$low',
        'aria-valuemax': '$high',
        'aria-valuenow': '${layout.sizes[i]}',
        'aria-valuetext': '${layout.sizes[i].round()}%',
      },
      css: {
        'flex': '0 0 min(${_px(layout.extent)}, ${100 / layout.sizes.length}%)',
        'cursor': across ? 'col-resize' : 'row-resize',
        'touch-action': 'none',
        'display': 'grid',
        'place-items': 'center',
        'user-select': 'none',
        'min-height': '0',
        'min-width': '0',
      },
      events: {
        'keydown': (event) {
          final e = event as web.KeyboardEvent;
          if (e.repeat && e.key == 'Enter') return;
          if (layout.keyPress(
            i,
            e.key,
            rtl: rtl(e.currentTarget as web.Element),
          )) {
            e.preventDefault();
          }
        },
        'pointerdown': (event) {
          final e = event as web.PointerEvent;
          if (pointer != null || e.button != 0) return;
          pointer = e.pointerId;
          last = coordinate(e);
          (e.currentTarget as web.Element).setPointerCapture(e.pointerId);
        },
        'pointermove': (event) {
          final e = event as web.PointerEvent;
          if (pointer != e.pointerId) return;
          final node = e.currentTarget as web.Element;
          final parent = node.parentElement!;
          final length = (across ? parent.clientWidth : parent.clientHeight)
              .toDouble();
          final next = coordinate(e);
          layout.drag(i, next - last, length, rtl: rtl(node));
          last = next;
        },
        for (final event in [
          'pointerup',
          'pointercancel',
          'lostpointercapture',
        ])
          event: (value) {
            if ((value as web.PointerEvent).pointerId == pointer) {
              pointer = null;
            }
          },
        if (layout.collapsible(i)) 'dblclick': (_) => layout.toggle(i),
      },
      children: [
        _el(
          'span',
          css: {
            'width': across ? thickness : '36px',
            'height': across ? '36px' : thickness,
            'max-width': '100%',
            'max-height': '100%',
            'background': layout.config.showGrip
                ? 'var(--ink)'
                : 'var(--muted)',
            'pointer-events': 'none',
          },
        ),
      ],
    );
  }
}
