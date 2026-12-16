import 'dart:js_interop';
import 'package:jaspr/client.dart';
import 'package:web/web.dart' as web;

// Pointer coordinates may be fractional at non-integral zoom levels.
// The MouseEvent bindings expose integer coordinates.
extension type _Pointer(JSObject _) implements JSObject {
  external double get clientX;
  external double get clientY;
}

/// A shared display clock. No frame requests when the last
/// subscriber goes off screen, motion is disabled or the document is hidden.
abstract final class AsciiMotion {
  static final _visible = <void Function(double)>{};
  static final _preference = web.window.matchMedia(
    '(prefers-reduced-motion: reduce)',
  );
  static int? _request;
  static final _frame = ((double now) {
    _request = null;
    for (final callback in _visible.toList()) {
      callback(now);
    }
    _schedule();
  }).toJS;

  static void _schedule() {
    if (_visible.isNotEmpty && enabled && !web.document.hidden) {
      _request ??= web.window.requestAnimationFrame(_frame);
    } else if (_request != null) {
      web.window.cancelAnimationFrame(_request!);
      _request = null;
    }
  }

  static bool? _enabled;
  static double _intensity = 1;
  static double? _lastIntensity;
  static double get intensity {
    initialize();
    return _intensity;
  }

  static set intensity(double value) {
    initialize();
    _intensity = value.clamp(.1, 1.0);
    try {
      web.window.localStorage.setItem('ascii-intensity', '$_intensity');
    } catch (_) {}
    _sync();
  }

  static final _listeners = <void Function()>{};
  static bool? _last, _lastReduced;
  static void Function() listen(void Function() notify) {
    initialize();
    _listeners.add(notify);
    return () => _listeners.remove(notify);
  }

  static final _change = ((web.Event event) => _sync()).toJS;
  static bool get reduced => _preference.matches;
  static void initialize() {
    if (_enabled != null) return;
    _enabled = true;
    try {
      _enabled = web.window.localStorage.getItem('ascii-motion') != 'off';
      final saved = double.tryParse(
        web.window.localStorage.getItem('ascii-intensity') ?? '',
      );
      if (saved != null) _intensity = saved.clamp(.1, 1.0);
    } catch (_) {}
    _preference.addEventListener('change', _change);
    web.document.addEventListener('visibilitychange', _change);
    _sync();
  }

  static bool get enabled {
    initialize();
    return _enabled! && !reduced;
  }

  static set enabled(bool value) {
    initialize();
    _enabled = value;
    try {
      web.window.localStorage.setItem('ascii-motion', value ? 'on' : 'off');
    } catch (_) {}
    _sync();
  }

  static void _sync() {
    if (_enabled == null) {
      initialize();
      return;
    }
    if (_last != enabled ||
        _lastReduced != reduced ||
        _lastIntensity != _intensity) {
      _lastIntensity = _intensity;
      web.document.documentElement?.setAttribute(
        'data-ascii-intensity',
        _intensity < .6 ? 'gentle' : 'normal',
      );
      _lastReduced = reduced;
      _last = enabled;
      for (final listener in _listeners.toList()) {
        listener();
      }
    }
    final run = enabled && !web.document.hidden;
    web.document.documentElement?.setAttribute(
      'data-ascii-motion',
      run ? 'on' : 'off',
    );
    _schedule();
  }

  static void Function() watch(
    BuildContext context,
    void Function() onTick, {
    void Function(double, double)? resize,
    void Function(double?, double?)? pointer,
  }) => watchFrames(
    context,
    (_) => onTick(),
    resize: resize,
    pointer: pointer,
    continuous: false,
  );

  static void Function() watchFrames(
    BuildContext context,
    void Function(double) onFrame, {
    bool continuous = true,
    void Function(double, double)? resize,
    void Function(double?, double?)? pointer,
  }) {
    web.Element? node;
    void locate(Element e) {
      if (node != null) return;
      if (e case RenderObjectElement(
        renderObject: final DomRenderElement render,
      )) {
        node = render.node;
      } else {
        e.visitChildElements(locate);
      }
    }

    context.visitChildElements(locate);
    final el = node;
    if (el == null) return () {};
    bool disposed = false;
    double last = 0;
    double? clientX, clientY;
    bool pending = false;
    void draw(double now) {
      if (disposed) return;
      // Coalesce raw pointer events. Measure at most once per displayed frame.
      final elapsed = now - last;
      final interval = !continuous
          ? 100
          : pending
          ? 1000 / 60
          : 50;
      if (elapsed < interval - 1) return;
      last = now;
      if (pending) {
        pending = false;
        if (clientX == null) {
          pointer?.call(null, null);
        } else {
          final rect = el.getBoundingClientRect();
          if (rect.width > 0 && rect.height > 0) {
            pointer?.call(
              (clientX! - rect.left) / rect.width,
              (clientY! - rect.top) / rect.height,
            );
          }
        }
      }
      onFrame(elapsed.clamp(0.0, 100.0));
    }

    final observer = web.IntersectionObserver(
      ((
            JSArray<web.IntersectionObserverEntry> entries,
            web.IntersectionObserver _,
          ) {
            if (disposed) return;
            if (entries.toDart.last.isIntersecting) {
              _visible.add(draw);
            } else {
              _visible.remove(draw);
            }
            _schedule();
          })
          .toJS,
    )..observe(el);
    final size = resize == null
        ? null
        : web.ResizeObserver(
            ((JSArray<web.ResizeObserverEntry> entries, web.ResizeObserver _) {
              if (disposed) return;
              final rect = entries.toDart.last.contentRect;
              if (rect.width > 0 && rect.height > 0) {
                resize(rect.width, rect.height);
              }
            }).toJS,
          );
    size?.observe(el);
    final move = ((_Pointer e) {
      if (!enabled) return;
      clientX = e.clientX;
      clientY = e.clientY;
      pending = true;
    }).toJS;
    final leave = ((web.Event e) {
      clientX = clientY = null;
      pending = true;
    }).toJS;
    if (pointer != null) {
      el.addEventListener('pointerdown', move);
      el.addEventListener('pointermove', move);
      el.addEventListener('pointerleave', leave);
      el.addEventListener('pointercancel', leave);
    }
    return () {
      disposed = true;
      observer.disconnect();
      size?.disconnect();
      el.removeEventListener('pointerdown', move);
      el.removeEventListener('pointermove', move);
      el.removeEventListener('pointerleave', leave);
      el.removeEventListener('pointercancel', leave);
      _visible.remove(draw);
      _schedule();
    };
  }
}
