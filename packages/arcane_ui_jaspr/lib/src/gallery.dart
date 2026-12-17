part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

class _GalleryGrip extends h.StatefulComponent {
  final a.GalleryGrip grip;
  final _Host host;
  const _GalleryGrip(this.grip, this.host);
  @override
  h.State<_GalleryGrip> createState() => _GripState();
}

class _GripState extends h.State<_GalleryGrip> {
  int? pointer;
  double x = 0, y = 0;
  @override
  h.Component build(h.BuildContext context) => _el(
    'div',
    attrs: {'aria-hidden': 'true', 'data-gallery-grip': ''},
    css: {
      'touch-action': 'none',
      'cursor': 'grab',
      'user-select': 'none',
      'display': 'grid',
      'place-items': 'center',
      'width': '44px',
      'height': '44px',
    },
    events: {
      'pointerdown': (event) {
        final down = event as web.PointerEvent;
        if (pointer != null || down.button != 0) return;
        (down.currentTarget as web.Element).setPointerCapture(down.pointerId);
        pointer = down.pointerId;
        x = browser.resizeCoordinate(down, true);
        y = browser.resizeCoordinate(down, false);
      },
      for (final type in ['pointerup', 'lostpointercapture', 'pointercancel'])
        type: (event) {
          final up = event as web.PointerEvent;
          if (up.pointerId != pointer) return;
          pointer = null;
          if (type != 'pointerup') return;
          component.grip.release(
            browser.resizeCoordinate(up, true) - x,
            browser.resizeCoordinate(up, false) - y,
            rtl:
                web.window
                    .getComputedStyle(up.currentTarget as web.Element)
                    .direction ==
                'rtl',
          );
        },
    },
    children: [component.host.render(a.ArcaneIcon.grip())],
  );
}

class _GalleryBoard extends h.StatefulComponent {
  final a.GalleryBoard board;
  final _Host host;
  const _GalleryBoard(this.board, this.host);
  @override
  h.State<_GalleryBoard> createState() => _BoardState();
}

class _BoardState extends h.State<_GalleryBoard> {
  a.GalleryBoard get board => component.board;
  a.VoidCallback? stop;
  List<double>? heights;
  bool rtl = false;
  int? pointer;
  double x = 0, y = 0;

  void observe() {
    if (!mounted) return;
    stop?.call();
    stop = browser.observeGallery(context, (sizes, reversed) {
      if (!mounted || sizes.length != board.keys.length) return;
      setState(() {
        heights = sizes;
        rtl = reversed;
      });
    });
  }

  @override
  void initState() {
    super.initState();
    context.binding.addPostFrameCallback(observe);
  }

  @override
  void didUpdateComponent(_GalleryBoard oldComponent) {
    super.didUpdateComponent(oldComponent);
    final old = oldComponent.board.keys;
    if (old.length != board.keys.length ||
        old.indexed.any((e) => e.$2 != board.keys[e.$1])) {
      heights = null;
      pointer = null;
      stop?.call();
      stop = null;
      context.binding.addPostFrameCallback(observe);
    }
  }

  @override
  void dispose() {
    stop?.call();
    super.dispose();
  }

  h.Component handle(int i) => _el(
    'div',
    css: {'touch-action': 'none', 'user-select': 'none'},
    events: {
      'keydown': (event) {
        final key = event as web.KeyboardEvent;
        if (board.keyPress(i, key.key, shift: key.shiftKey)) {
          key.preventDefault();
          key.stopPropagation();
        }
      },
      'pointerdown': (event) {
        final down = event as web.PointerEvent;
        if (!down.isPrimary || down.button != 0 || pointer != null) return;
        final button =
            (down.currentTarget as web.Element).querySelector('button')!
                as web.HTMLElement;
        button.focus();
        button.setPointerCapture(down.pointerId);
        pointer = down.pointerId;
        x = browser.resizeCoordinate(down, true);
        y = browser.resizeCoordinate(down, false);
        board.begin(i);
      },
      'pointermove': (event) {
        final move = event as web.PointerEvent;
        if (pointer != move.pointerId) return;
        if (board.drag(
          i,
          browser.resizeCoordinate(move, true) - x,
          browser.resizeCoordinate(move, false) - y,
        )) {
          // Transfer the click target off the button only after a real drag.
          (move.currentTarget as web.Element).setPointerCapture(move.pointerId);
        }
      },
      for (final type in ['pointerup', 'pointercancel', 'lostpointercapture'])
        type: (event) {
          final up = event as web.PointerEvent;
          if (pointer != up.pointerId) return;
          if (type == 'lostpointercapture' && up.target != up.currentTarget) {
            return;
          }
          pointer = null;
          board.end(i, cancel: type != 'pointerup');
        },
    },
    children: [component.host.render(board.handle(i))],
  );

  @override
  h.Component build(h.BuildContext context) {
    final sizes = heights;
    final geometry = sizes == null ? null : board.arrange(sizes, rtl: rtl);
    board.interaction.geometry = geometry;
    final active = board.interaction.active;
    final index = active == null ? -1 : board.keys.indexOf(active);
    final preview =
        geometry != null &&
            index >= 0 &&
            board.outline &&
            board.interaction.preview != null
        ? board.preview(geometry, index)
        : null;
    return _el(
      'div',
      attrs: {'data-gallery-board': ''},
      css: {
        'position': 'relative',
        'isolation': 'isolate',
        if (geometry == null) ...{
          'display': 'grid',
          'align-items': 'start',
          'grid-template-columns':
              'repeat(auto-fit,minmax(min(100%,${_px(board.config.columnWidth)}),1fr))',
          'gap': _px(a.GalleryBoard.gap),
          'padding': _px(board.inset),
        } else
          'height': _px(geometry.height),
      },
      children: [
        for (var i = 0; i < board.keys.length; i++) tile(i, geometry),
        if (preview != null)
          _el(
            'div',
            attrs: {'aria-hidden': 'true', 'data-gallery-outline': ''},
            css: {
              'pointer-events': 'none',
              'position': 'absolute',
              'top': _px(preview.y),
              'left': _px(preview.x),
              'height': _px(geometry!.heights[index]),
              'width': _px(board.extent),
              'border': '2px solid currentColor',
              'z-index': '${board.keys.length + 2}',
            },
          ),
        _el(
          'div',
          attrs: {'role': 'status'},
          css: {
            'position': 'absolute',
            'width': '1px',
            'height': '1px',
            'overflow': 'hidden',
            'clip-path': 'inset(50%)',
          },
          children: [h.Component.text(board.interaction.message)],
        ),
      ],
    );
  }

  h.Component tile(int i, a.GalleryGeometry? geometry) {
    final point = geometry == null ? null : board.painted(geometry, i);
    final moving = board.interaction.active == board.keys[i] && !board.outline;
    return _el(
      'div',
      key: h.ValueKey(board.keys[i]),
      attrs: {'data-gallery-tile': ''},
      css: {
        'min-width': '0',
        if (point != null) ...{
          'position': 'absolute',
          'width': _px(board.extent),
          'left': _px(point.x),
          'top': _px(point.y),
          'z-index': '${moving ? board.keys.length + 1 : board.layer(i)}',
        },
      },
      children: [handle(i), component.host.render(board.tile(i, board.extent))],
    );
  }
}
