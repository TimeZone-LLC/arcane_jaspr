part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

class _Gesture extends h.StatefulComponent {
  final a.OnGesture gesture;
  final h.Component child;
  final bool disabled;
  const _Gesture(this.gesture, this.child, this.disabled);
  @override
  h.State<_Gesture> createState() => _GestureState();
}

class _GestureState extends h.State<_Gesture> {
  Timer? hold;
  int? pointer;
  double x = 0, y = 0;

  void cancel() {
    hold?.cancel();
    pointer = null;
  }

  @override
  void didUpdateComponent(_Gesture previous) {
    super.didUpdateComponent(previous);
    if (component.disabled || previous.gesture.type != component.gesture.type) {
      cancel();
    }
  }

  @override
  void dispose() {
    cancel();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    final gesture = component.gesture;
    final type = gesture.type;
    return _el(
      'div',
      attrs: {
        'role': 'button',
        if (!component.disabled) 'tabindex': '0' else 'aria-disabled': 'true',
      },
      css: {
        'cursor': component.disabled ? 'default' : 'pointer',
        'user-select': 'none',
      },
      events: component.disabled
          ? {}
          : {
              'keydown': (event) {
                final key = event as web.KeyboardEvent;
                if (key.target != key.currentTarget ||
                    key.repeat ||
                    key.isComposing) {
                  return;
                }
                if (key.key == 'Enter' ||
                    key.key == ' ' ||
                    (type == a.GestureType.secondaryPress &&
                        (key.key == 'ContextMenu' ||
                            (key.key == 'F10' && key.shiftKey)))) {
                  event.preventDefault();
                  gesture.action();
                }
              },
              if (type == a.GestureType.longPress) ...{
                'pointerdown': (event) {
                  cancel();
                  final down = event as web.PointerEvent;
                  if (down.button != 0 || !down.isPrimary) return;
                  pointer = down.pointerId;
                  x = browser.resizeCoordinate(down, true);
                  y = browser.resizeCoordinate(down, false);
                  hold = Timer(const Duration(milliseconds: 500), () {
                    cancel();
                    if (mounted && !component.disabled) {
                      component.gesture.action();
                    }
                  });
                },
                'pointermove': (event) {
                  final move = event as web.PointerEvent;
                  if (pointer == move.pointerId &&
                      ((browser.resizeCoordinate(move, true) - x).abs() > 10 ||
                          (browser.resizeCoordinate(move, false) - y).abs() >
                              10)) {
                    cancel();
                  }
                },
                for (final name in [
                  'pointerup',
                  'pointercancel',
                  'pointerleave',
                  'lostpointercapture',
                ])
                  name: (_) => cancel(),
                'contextmenu': (event) => event.preventDefault(),
              } else
                switch (type) {
                  a.GestureType.secondaryPress => 'contextmenu',
                  a.GestureType.doublePress => 'dblclick',
                  _ => 'click',
                }: (event) {
                  if (type == a.GestureType.secondaryPress) {
                    event.preventDefault();
                  }
                  gesture.action();
                },
            },
      children: [component.child],
    );
  }
}
