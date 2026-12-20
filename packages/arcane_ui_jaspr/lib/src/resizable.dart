part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _resizable(
  a.ResizableLayout layout,
  _Host host,
  a.ArcaneTheme theme,
) {
  final face = ResizeFace.resolve(theme);
  final across = layout.horizontal;
  final sized = face?.sizedPane(layout.config);
  return _el(
    'div',
    css: {
      if (face != null && face.bold) ...{
        'box-sizing': 'border-box',
        'border': '${_px(face.frame)} solid ${_color(face.edge)}',
        'background': _color(face.colors.card),
        if (face.panelShadow case final shadow?)
          'box-shadow':
              '${_px(shadow.offsetX)} ${_px(shadow.offsetY)} ${_color(shadow.color.value)}',
      },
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
          classes: across ? 'au-scroll-x' : null,
          attrs: {
            'role': 'region',
            'aria-label': layout.label(i),
            if (layout.sizes[i] == 0) 'inert': '' else 'tabindex': '0',
          },
          css: {
            'flex': sized == i
                ? '0 1 ${layout.sizes[i]}%'
                : sized != null
                ? '1 1 0px'
                : '${layout.sizes[i]} 1 0px',
            'min-height': '0',
            'min-width': '0',
            'overflow': 'auto',
            if (layout.sizes[i] == 0) 'visibility': 'hidden',
          },
          children: [host.render(panel.child)],
        ),
        if (i + 1 < layout.sizes.length) _SplitHandle(layout, i, face),
      ],
    ],
  );
}

class _SplitHandle extends h.StatefulComponent {
  final a.ResizableLayout layout;
  final int index;
  final ResizeFace? face;
  const _SplitHandle(this.layout, this.index, this.face);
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
    final face = component.face;
    final width = face?.width(layout.config) ?? layout.extent;
    final alignment = ResizeFace.alignment(layout, i);
    final overlap = (layout.extent - width) / 2;
    final columns = across ? 1 : 3;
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
        'position': 'relative',
        'z-index': '1',
        'flex': '0 0 ${_px(layout.extent)}',
        if (overlap > 0)
          (across ? 'margin-inline' : 'margin-block'):
              '${_px(-overlap * (1 + alignment))} ${_px(-overlap * (1 - alignment))}',
        'cursor': across ? 'col-resize' : 'row-resize',
        'touch-action': 'none',
        'display': 'grid',
        'place-items': 'center',
        if (alignment != 0)
          (across ? 'justify-items' : 'align-items'): alignment < 0
              ? 'start'
              : 'end',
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
          final space = face?.sizedPane(layout.config) != null
              ? length
              : length - width * (layout.sizes.length - 1);
          if (space > 0) {
            layout.resize(
              i,
              (next - last) * 100 / space * (across && rtl(node) ? -1 : 1),
            );
          }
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
        if (face != null)
          _el(
            'span',
            css: {
              'pointer-events': 'none',
              'box-sizing': 'border-box',
              'display': 'grid',
              'place-items': 'center',
              'width': across ? _px(width) : '100%',
              'height': across ? '100%' : _px(width),
              'background': _color(face.track(layout.config.showGrip)),
              if (face.leadingEdge > 0)
                (across ? 'border-inline-start' : 'border-block-start'):
                    '${_px(face.leadingEdge)} solid ${_color(face.outline)}',
            },
            children: [
              if (layout.config.showGrip && face.ascii)
                _el(
                  'span',
                  attrs: {'aria-hidden': 'true'},
                  css: {
                    'box-sizing': 'border-box',
                    'display': 'flex',
                    'align-items': 'center',
                    'justify-content': 'center',
                    'width': _px(across ? face.breadth : face.length),
                    'height': _px(across ? face.length : face.breadth),
                    // The original grip reserves a hidden column beside ⣿.
                    'padding-inline-end': '2px',
                    'background': _color(face.fill),
                    'color': _color(face.dot),
                    'font': '16px/1.6 ArcaneMono,Hack,monospace',
                  },
                  children: const [h.Component.text('⣿')],
                )
              else if (layout.config.showGrip)
                _el(
                  'span',
                  css: {
                    'box-sizing': 'border-box',
                    'display': 'grid',
                    'grid-template-columns': 'repeat($columns,2px)',
                    'place-content': 'center',
                    'gap': _px(face.spacing),
                    'width': _px(across ? face.breadth : face.length),
                    'height': _px(across ? face.length : face.breadth),
                    'background': _color(face.fill),
                    'border':
                        '${_px(face.stroke)} solid ${_color(face.outline)}',
                    'border-radius': _px(face.corner),
                    if (face.brutal)
                      'box-shadow': '2px 2px ${_color(face.edge)}',
                  },
                  children: [
                    for (var i = 0; i < 3; i++)
                      _el(
                        'span',
                        css: {
                          'width': '2px',
                          'height': '2px',
                          'background': _color(face.dot),
                          if (face.simple || face.neon) 'border-radius': '50%',
                        },
                      ),
                  ],
                ),
            ],
          )
        else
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
