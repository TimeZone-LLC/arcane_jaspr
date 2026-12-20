part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

// A themed card row shrinks to each label's longest word before scrolling.
// A max-content scroll child would keep every label on a single line.
h.Component _cardCarousel(a.CardCarousel carousel, _Host host) => _el(
  'div',
  attrs: {'data-card-carousel': ''},
  css: {
    'display': 'flex',
    'width': '100%',
    'gap': _px(carousel.gap),
    'overflow-x': 'auto',
    'overflow-y': 'hidden',
    'scrollbar-width': 'none',
    if (carousel.padding case final padding?) 'padding': _insets(padding),
  },
  children: [for (final child in carousel.children) host.render(child)],
);

const _cardCarouselCss = '''
.arcane-ui [data-card-carousel]>[data-card-style]:not([data-card-style=ascii]){
  min-width:auto;overflow-wrap:normal;grid-template-columns:minmax(min-content,auto)
}
.arcane-ui [data-card-carousel]>[data-card-style=ascii]{overflow-wrap:normal}
.arcane-ui [data-card-carousel]::-webkit-scrollbar{display:none}
''';

class _Carousel extends h.StatefulComponent {
  final a.CarouselTrack track;
  final _Host host;
  const _Carousel(this.track, this.host);
  @override
  h.State<_Carousel> createState() => _CarouselState();
}

class _CarouselState extends h.State<_Carousel> {
  a.VoidCallback? stop;
  int? pointer;
  double last = 0;
  a.CarouselTrack get track => component.track;

  void sync() {
    if (!mounted) return;
    browser.paintCarousel(context, track);
    if (!track.playing) {
      stop?.call();
      stop = null;
    } else {
      stop ??= browser.sampleSignal(context, (seconds) {
        if (!mounted || pointer != null) return;
        final before = track.motion.position;
        track.advance(seconds);
        if (before != track.motion.position) {
          browser.paintCarousel(context, track);
        }
      }, minIntervalMs: 0);
    }
  }

  @override
  void initState() {
    super.initState();
    context.binding.addPostFrameCallback(sync);
  }

  @override
  void didUpdateComponent(_Carousel oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!track.scrollable) pointer = null;
    context.binding.addPostFrameCallback(sync);
  }

  @override
  void dispose() {
    stop?.call();
    super.dispose();
  }

  void end(web.Event event) {
    final up = event as web.PointerEvent;
    if (up.pointerId != pointer) return;
    pointer = null;
    if (!track.motion.dragging) return;
    track.release();
    browser.paintCarousel(context, track);
  }

  @override
  h.Component build(h.BuildContext context) {
    final gap = track.config.gap;
    final columns = track.visible;
    // Use one grid cell to measure the tallest slide. The inline offsets
    // place the initial row before hydration, then only transforms change.
    return _el(
      'div',
      classes: switch (track.config.key) {
        a.ValueKey<String>(:final value) =>
          component.host.carouselTrackClasses[value],
        _ => null,
      },
      attrs: {'data-carousel-track': ''},
      css: {
        'display': 'grid',
        'grid-template-columns': 'minmax(0, 1fr)',
        'overflow': 'clip',
        'touch-action': 'pan-y pinch-zoom',
        if (track.scrollable) ...{'cursor': 'grab', 'user-select': 'none'},
      },
      events: {
        'dragstart': (event) {
          if (track.scrollable) event.preventDefault();
        },
        'pointerdown': (event) {
          final down = event as web.PointerEvent;
          if (!track.scrollable ||
              pointer != null ||
              down.button != 0 ||
              !down.isPrimary) {
            return;
          }
          pointer = down.pointerId;
          last = browser.resizeCoordinate(down, true);
        },
        'pointermove': (event) {
          final move = event as web.PointerEvent;
          if (move.pointerId != pointer) return;
          final x = browser.resizeCoordinate(move, true);
          final node = move.currentTarget as web.Element;
          if (!track.motion.dragging) {
            if ((x - last).abs() < 5) return;
            node.setPointerCapture(move.pointerId);
            track.motion.beginDrag();
          }
          track.drag(
            x - last,
            node.getBoundingClientRect().width.toDouble(),
            rtl: web.window.getComputedStyle(node).direction == 'rtl',
          );
          last = x;
          browser.paintCarousel(context, track);
        },
        'pointerleave': (event) {
          if (!track.motion.dragging) end(event);
        },
        'pointerup': end,
        'pointercancel': end,
        // Touch starts with implicit capture on the card. Its loss bubbles
        // here when the track takes over a drag and must not end the gesture.
        'lostpointercapture': (event) {
          if (event.target == event.currentTarget) end(event);
        },
      },
      children: [
        for (final (i, child) in track.config.children.indexed)
          _el(
            'div',
            key: h.ValueKey(child.key ?? i),
            attrs: {
              'role': 'group',
              'aria-roledescription': 'slide',
              'aria-label': '${i + 1} of ${track.length}',
              if (!track.interactive(i)) 'inert': '',
            },
            css: {
              'grid-area': '1 / 1',
              'position': 'relative',
              'min-width': '0',
              'width':
                  'calc(${100 / columns}% - ${gap * (columns - 1) / columns}px)',
              'inset-inline-start':
                  'calc(${100 * i / columns}% + ${gap * i / columns}px)',
            },
            children: [component.host.render(child)],
          ),
      ],
    );
  }
}
