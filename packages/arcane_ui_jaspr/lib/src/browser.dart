import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:jaspr/client.dart' as h;
import 'package:web/web.dart' as web;

// Pointer coordinates can be fractional under zoom and on scaled displays.
extension type _Pointer(JSObject _) implements JSObject {
  external double get clientX;
  external double get clientY;
}

class BrowserHistory implements RouteHistory {
  bool ready = false;
  @override
  Uri get location {
    final hash = web.window.location.hash;
    return !ready || hash.length < 2
        ? Uri(path: '/')
        : Uri.tryParse(hash.substring(1)) ?? Uri(path: '/');
  }

  @override
  Stream<Uri> get changes async* {
    // Match the static document first. Apply a deep link after initial hydration.
    await Future<void>.delayed(Duration.zero);
    ready = true;
    if (location.path != '/') yield location;
    yield* web.window.onPopState.map((_) => location);
  }

  @override
  void write(Uri location, {required bool replace}) {
    if (replace) {
      web.window.history.replaceState(null, '', '#$location');
    } else {
      web.window.history.pushState(null, '', '#$location');
    }
  }

  @override
  void back() => web.window.history.back();
}

RouteHistory history() => BrowserHistory();
Future<bool> confirm(String title, String message) async =>
    web.window.confirm('$title\n$message');
void notify(String message) {
  final el = web.HTMLDivElement()
    ..textContent = message
    ..setAttribute('role', 'status');
  el.style.cssText = 'position:fixed;bottom:16px;left:16px;right:16px;background:black;color:white;padding:16px;z-index:999;';
  web.document.body?.append(el);
  Timer(const Duration(seconds: 3), () => el.remove());
}

Future<Result<SharedFile>> _pick({
  bool photo = false,
  bool camera = false,
}) async {
  final input = web.HTMLInputElement()..type = 'file';
  if (photo) input.accept = 'image/*';
  if (camera) input.setAttribute('capture', 'environment');
  final result = Completer<Result<SharedFile>>();
  void cancel() =>
      result.complete(const Result.problem(ServiceStatus.cancelled));
  input.onChange.first.then((_) {
    if (result.isCompleted) return;
    final file = input.files?.item(0);
    if (file == null) {
      cancel();
      return;
    }
    Stream<List<int>> read() async* {
      for (int i = 0; i < file.size; i += 65536) {
        final chunk = await file.slice(i, i + 65536).arrayBuffer().toDart;
        yield chunk.toDart.asUint8List();
      }
    }

    result.complete(
      Result.success(
        SharedFile(
          file.name,
          file.size,
          read,
          mimeType: file.type,
          handle: file,
        ),
      ),
    );
  });
  input.addEventListener(
    'cancel',
    (() {
      if (!result.isCompleted) cancel();
    }).toJS,
  );
  input.click();
  return result.future;
}

Future<Result<T>> _attempt<T>(FutureOr<T> Function() action) async {
  try {
    return Result.success(await action());
  } catch (e) {
    final message = e.toString();
    if (message.contains('AbortError')) {
      return Result.problem(ServiceStatus.cancelled, e);
    }
    if (message.contains('NotAllowedError') ||
        message.contains('SecurityError')) {
      return Result.problem(ServiceStatus.permissionDenied, e);
    }
    return Result.problem(ServiceStatus.failure, e);
  }
}

extension type _Editable(web.Element _) implements web.Element {
  external String get value;
  external set value(String text);
  external String get defaultValue;
}

void writeValue(
  h.BuildContext context,
  String value, {
  bool onlyIfEmpty = false,
}) {
  final root = _element(context);
  final target = root != null && root.matches('input,textarea')
      ? root
      : root?.querySelector('input,textarea');
  if (target == null) return;
  final field = _Editable(target);
  // Avoid resetting selection or an in-progress IME composition.
  if (onlyIfEmpty && field.value.isNotEmpty) return;
  if (field.value != value) field.value = value;
}

void preserveInputs(h.BuildContext c) {
  final pending = <_Editable, String>{};
  final types = TextInputType.values.map(
    (type) => '.arcane-ui input[type=${type.name}]',
  );
  final inputs = web.document.querySelectorAll(
    [...types, '.arcane-ui textarea'].join(','),
  );
  for (var i = 0; i < inputs.length; i++) {
    final input = _Editable(inputs.item(i)! as web.Element);
    if (input.value != input.defaultValue) pending[input] = input.value;
  }
  if (pending.isEmpty) return;
  c.binding.addPostFrameCallback(() {
    for (final entry in pending.entries) {
      if (!entry.key.isConnected) continue;
      entry.key.value = entry.value;
      entry.key.dispatchEvent(web.InputEvent('input'));
    }
  });
}

PlatformServices services() {
  final nav = web.window.navigator;
  final s = PlatformServices(
    lifecycle: web.document.onVisibilityChange.map(
      (_) => web.document.hidden ? AppLifecycle.hidden : AppLifecycle.active,
    ),
  );
  if (const bool.fromEnvironment('ARCANE_SNAPSHOT')) {
    s.register(
      Operation.restoreSnapshot,
      (key) =>
          _attempt(() => web.window.sessionStorage.getItem('arcane.dev.$key')),
    );
    s.register(
      Operation.writeSnapshot,
      (entry) => _attempt<void>(
        () => web.window.sessionStorage.setItem(
          'arcane.dev.${entry.key}',
          entry.value,
        ),
      ),
    );
  }
  s.register(Operation.photo, (_) => _pick(photo: true));
  s.register(
    Operation.validateImage,
    (bytes) => _attempt<void>(() async {
      // Use the same source as Image.memory, including its CSP requirements.
      final image = web.HTMLImageElement()
        ..src = 'data:image/png;base64,${base64Encode(bytes)}';
      await image.decode().toDart;
    }),
  );
  s.register(Operation.pick, (_) => _pick());
  if (web.window.isSecureContext && web.HTMLInputElement().has('capture')) {
    s.register(Operation.camera, (_) => _pick(photo: true, camera: true));
  }
  s.register(
    Operation.save,
    (file) => _attempt<void>(() async {
      final data = await file.bytes();
      final name = safeName(file.name);
      final url = web.URL.createObjectURL(web.Blob([data.toJS].toJS));
      final link = web.HTMLAnchorElement()
        ..download = name
        ..href = url;
      link.click();
      Timer(const Duration(seconds: 1), () => web.URL.revokeObjectURL(url));
    }),
  );
  if (web.window.isSecureContext && web.window.has('caches')) {
    JSString key(String name) =>
        '/__arcane_files__/${Uri.encodeComponent(safeName(name))}'.toJS;
    s.register(
      Operation.store,
      (file) => _attempt<void>(() async {
        final cache = await web.window.caches.open('arcane.files').toDart;
        final response = web.Response((await file.bytes()).toJS);
        await cache.put(key(file.name), response).toDart;
      }),
    );
    s.register(
      Operation.load,
      (name) => _attempt(() async {
        final cache = await web.window.caches.open('arcane.files').toDart;
        final response = await cache.match(key(name)).toDart;
        if (response == null) throw StateError('No saved file named $name');
        final bytes = (await response.arrayBuffer().toDart).toDart
            .asUint8List();
        return SharedFile.memory(name, bytes);
      }),
    );
  }
  s.register(
    Operation.read,
    (key) => _attempt(() => web.window.localStorage.getItem('arcane.$key')),
  );
  s.register(
    Operation.write,
    (entry) => _attempt<void>(
      () => web.window.localStorage.setItem('arcane.${entry.key}', entry.value),
    ),
  );
  if (web.window.isSecureContext && nav.has('clipboard')) {
    s.register(
      Operation.copy,
      (text) => _attempt<void>(() async {
        await nav.clipboard.writeText(text).toDart;
      }),
    );
    s.register(
      Operation.paste,
      (_) => _attempt<String>(
        () async => (await nav.clipboard.readText().toDart).toDart,
      ),
    );
  }
  if (nav.has('share')) {
    s.register(
      Operation.share,
      (text) => _attempt<void>(() async {
        await nav.share(web.ShareData(text: text)).toDart;
      }),
    );
  }
  s.register(
    Operation.open,
    (url) => _attempt<void>(() {
      if (!['https', 'http', 'mailto'].contains(url.scheme)) {
        throw ArgumentError.value(url);
      }
      web.window.open(url.toString(), '_blank', 'noopener,noreferrer');
    }),
  );
  s.register(Operation.online, (_) => Result.success(nav.onLine));
  s.register(Operation.device, (_) => Result.success(nav.userAgent));
  return s;
}

web.Element? _element(h.BuildContext c) {
  web.Element? found;
  void find(h.Element element) {
    if (found != null) return;
    if (element case h.RenderObjectElement(
      renderObject: final h.DomRenderElement render,
    )) {
      found = render.node;
    } else {
      element.visitChildElements(find);
    }
  }

  c.visitChildElements(find);
  return found;
}

// During pinch zoom the visual viewport shrinks without a keyboard.
// Keep the layout at its original scale so users can pan across it.
({double top, double bottom}) _occlusion() {
  final view = web.window.visualViewport;
  final height = web.window.innerHeight.toDouble();
  if (view == null || view.scale != 1 || view.height <= 0) {
    return (top: 0, bottom: 0);
  }
  final hidden = (height - view.height).clamp(0.0, height).toDouble();
  final top = view.offsetTop.clamp(0.0, hidden).toDouble();
  return (top: top, bottom: hidden - top);
}

VoidCallback watchAppearance(ValueChanged<SystemAppearance> onChange) {
  final dark = web.window.matchMedia('(prefers-color-scheme: dark)');
  final contrast = web.window.matchMedia('(prefers-contrast: more)');
  final forced = web.window.matchMedia('(forced-colors: active)');
  final motion = web.window.matchMedia('(prefers-reduced-motion: reduce)');
  final queries = [dark, contrast, forced, motion];
  void read() => onChange((
    brightness: dark.matches ? Brightness.dark : Brightness.light,
    highContrast: contrast.matches || forced.matches,
    reduceMotion: motion.matches,
  ));
  final listener = read.toJS;
  for (final query in queries) {
    query.addEventListener('change', listener);
  }
  read();
  return () {
    for (final query in queries) {
      query.removeEventListener('change', listener);
    }
  };
}

VoidCallback watchViewport(void Function(double top, double bottom) onChange) {
  void update() {
    final area = _occlusion();
    onChange(area.top, area.bottom);
  }

  final view = web.window.visualViewport;
  final callback = update.toJS;
  web.window.addEventListener('resize', callback);
  view?.addEventListener('resize', callback);
  view?.addEventListener('scroll', callback);
  update();
  return () {
    web.window.removeEventListener('resize', callback);
    view?.removeEventListener('resize', callback);
    view?.removeEventListener('scroll', callback);
  };
}

VoidCallback observe(h.BuildContext c, ValueChanged<BoxConstraints> resize) {
  final node = _element(c);
  if (node == null) return () {};
  void update() {
    final area = _occlusion();
    final height = web.window.innerHeight.toDouble();
    final size =
        double.tryParse(
          web.window
              .getComputedStyle(web.document.documentElement!)
              .fontSize
              .replaceAll('px', ''),
        ) ??
        16;
    resize(
      BoxConstraints(
        viewportWidth: web.window.innerWidth.toDouble(),
        maxWidth: node.getBoundingClientRect().width.toDouble(),
        maxHeight: height,
        keyboardInset: area.top + area.bottom,
        textScale: size / 16,
      ),
    );
  }

  // A responsive rebuild can change this node's height. Run it outside
  // ResizeObserver delivery so WebKit can finish the current layout pass.
  int? frame;
  final observer = web.ResizeObserver(
    (() {
      frame ??= web.window.requestAnimationFrame(
        ((num _) {
          frame = null;
          update();
        }).toJS,
      );
    }).toJS,
  )..observe(node);
  final callback = update.toJS;
  web.window.addEventListener('resize', callback);
  web.window.visualViewport?.addEventListener('resize', callback);
  return () {
    observer.disconnect();
    if (frame != null) web.window.cancelAnimationFrame(frame!);
    web.window.removeEventListener('resize', callback);
    web.window.visualViewport?.removeEventListener('resize', callback);
  };
}

// Edge contact counts as intersecting in the DOM, even when the entire
// element is clipped. Request another notification at the first visible area.
web.IntersectionObserver _watchArea(
  web.Element node,
  ValueChanged<bool> update,
) => web.IntersectionObserver(
  ((
        JSArray<web.IntersectionObserverEntry> entries,
        web.IntersectionObserver _,
      ) {
        final entry = entries.toDart.last;
        final rect = entry.intersectionRect;
        update(entry.isIntersecting && rect.width > 0 && rect.height > 0);
      })
      .toJS,
  web.IntersectionObserverInit(threshold: 0.000001.toJS),
)..observe(node);

VoidCallback watchCssAnimation(
  h.BuildContext context,
  ValueChanged<bool> update,
) {
  final node = _element(context);
  if (node == null) return () {};
  // The moving part of a progress bar can leave a partially clipped track.
  // Watch the stationary track so the bar can always return.
  final target = node.classList.contains('busy-bar')
      ? node.parentElement ?? node
      : node;
  final stop = _observeMotion(target, update);
  return () {
    stop();
    // Detached elements receive no further render pass. Clear the marker
    // on the animated node even when its parent was the observed track.
    node.removeAttribute('data-motion-visible');
  };
}

VoidCallback _observeMotion(web.Element node, ValueChanged<bool> update) {
  var visible = false, disposed = false;
  void sync() {
    if (!disposed) update(visible && !web.document.hidden);
  }

  final observer = _watchArea(node, (value) {
    visible = value;
    sync();
  });
  final listener = sync.toJS;
  web.document.addEventListener('visibilitychange', listener);
  return () {
    disposed = true;
    observer.disconnect();
    web.document.removeEventListener('visibilitychange', listener);
  };
}

VoidCallback watchMotionVisibility(
  h.BuildContext context,
  ValueChanged<bool> update, {
  VoidCallback? onReduced,
}) {
  final node = _element(context);
  if (node == null) return () {};
  final stop = _observeMotion(node, update);
  if (onReduced == null) return stop;
  final preference = web.window.matchMedia('(prefers-reduced-motion: reduce)');
  void check() {
    if (preference.matches) onReduced();
  }

  check();
  final listener = check.toJS;
  preference.addEventListener('change', listener);
  return () {
    stop();
    preference.removeEventListener('change', listener);
  };
}

VoidCallback animate(
  h.BuildContext c,
  AsciiField Function() field,
  AsciiMotionSettings Function() motionSettings,
) {
  final node = _element(c);
  if (node == null) return () {};
  final prefers = web.window.matchMedia('(prefers-reduced-motion: reduce)');
  var visible = false, disposed = false;
  double? x, y;
  (double, double)? pendingPointer;
  var tick = 0.0, sample = 0.0;
  var effect = field().effect;
  double? last, pointerExit;
  var nextSample = 0.0;
  var invalidated = true;
  final sampling = AsciiSampling();
  final cost = Stopwatch();
  int? previousWorkUs;
  int? frame;
  Timer? timer;
  late final JSFunction onFrame;
  void requestFrame() {
    timer = null;
    if (frame == null && visible && !disposed && !web.document.hidden) {
      frame = web.window.requestAnimationFrame(onFrame);
    }
  }

  void scheduleSample() {
    // Request the display frame shortly before the next 50 ms deadline.
    // Input and configuration changes can interrupt this sleep.
    final wait = (nextSample - web.window.performance.now() - 6).floor();
    if (wait > 0) {
      timer = Timer(Duration(milliseconds: wait), requestFrame);
    } else {
      requestFrame();
    }
  }

  void suspend() {
    timer?.cancel();
    if (frame != null) web.window.cancelAnimationFrame(frame!);
    frame = null;
    last = null;
    previousWorkUs = null;
    node.removeAttribute('data-animating');
  }

  final controller = field().controller;
  var transition = AsciiTransition();
  AsciiGrid? grid;
  final canvas = web.HTMLCanvasElement();
  final measure = canvas.context2D
    ..font = '12px ${web.window.getComputedStyle(node).fontFamily}';
  var cell = measure.measureText('M').width;
  web.DOMRect? backdrop;
  void draw(num time) {
    frame = null;
    if (disposed || !visible || web.document.hidden) return;
    final w = field();
    final settings = motionSettings();
    final moving = w.speed > 0 && settings.enabled && !prefers.matches;
    if (effect != w.effect) {
      // Every scene has its own origin. Keep the previous grid for the
      // reveal, but don't carry elapsed time across a scene change.
      effect = w.effect;
      tick = sample = 0;
      last = null;
    }
    final due = last == null || time >= nextSample - 1;
    if (moving && !invalidated && !due) {
      scheduleSample();
      return;
    }
    // A standalone field remains an interactive canvas when its clock
    // stops. A decorative backdrop must stay still behind its controls.
    if ((!moving && pointerExit != null) ||
        ((!settings.enabled || prefers.matches) && w.child != null)) {
      pointerExit = null;
      pendingPointer = null;
      x = y = null;
    }
    // Multiple pointer events can arrive in one display frame. Measure the
    // scene once, using the newest coordinates and the current layout.
    if (pendingPointer case (final clientX, final clientY)) {
      pendingPointer = null;
      final box = node.getBoundingClientRect();
      if (box.width > 0 && box.height > 0) {
        x = (clientX - box.left) / box.width;
        y = (clientY - box.top) / box.height;
      }
    }
    // Decay a moving brush over 270 ms, as in the original field. The
    // event and frame clocks have the same origin but can differ by a frame.
    final fade = pointerExit == null
        ? 1.0
        : (1 - (time - pointerExit!) / 270).clamp(0.0, 1.0);
    if (fade == 0) {
      x = y = pointerExit = null;
    }
    node.toggleAttribute('data-animating', moving);
    final interval = time - (last ?? time);
    final delta = interval.clamp(0, 100).toDouble();
    // Measure lateness against the deadline, excluding intentional sleep.
    final work = previousWorkUs;
    previousWorkUs = null;
    if (!moving) {
      sampling.reset();
    } else if (last != null && work != null) {
      final late = time - nextSample > 25;
      sampling.record(slow: work > 5000 || late, fast: work < 2000 && !late);
    }
    final speed = w.speed * settings.intensity;
    if (moving) tick += delta * speed / 100;
    // Local brushes can redraw at display cadence. Keep their underlying
    // geometry on the original 50 ms steps, even on a late display frame.
    final local =
        w.effect == AsciiEffect.nebula ||
        w.interaction != AsciiInteraction.scene;
    final step = speed * .5;
    if (due) {
      sample = local && step > 0 ? ((tick / step) + .02).floor() * step : tick;
      // Match the original ambient clock. On a 30 Hz display a 50 ms
      // interval spans two frames. Reusing the old deadline would alternate
      // two frames and one, causing the scene to judder after a late draw.
      nextSample = time.toDouble() + 50;
    }
    last = moving ? time.toDouble() : null;
    invalidated = false;
    cost
      ..reset()
      ..start();
    if (sampling.compact && node.getAttribute('data-sampling') != 'compact') {
      node.setAttribute('data-sampling', 'compact');
    } else if (!sampling.compact && node.hasAttribute('data-sampling')) {
      node.removeAttribute('data-sampling');
    }
    final scale = sampling.compact ? 1.4 : 1.0;
    final int cols, rows;
    if (w.usesFittedGrid) {
      final box = backdrop ??= node.getBoundingClientRect();
      (cols, rows) = AsciiField.backdropGrid(
        box.width.toDouble(),
        box.height.toDouble(),
        sampling.compact ? .7 : 1,
      );
      // A parent rebuild may replace the inline style without resizing the
      // field. Restore only missing or changed values, including when paused.
      final style = (node as web.HTMLElement).style;
      if (style.getPropertyValue('--scene-cols') != '$cols') {
        style.setProperty('--scene-cols', '$cols');
      }
      if (style.getPropertyValue('--scene-rows') != '$rows') {
        style.setProperty('--scene-rows', '$rows');
      }
    } else {
      cols = (node.clientWidth / (cell * scale)).floor().clamp(8, 160);
      rows = (node.clientHeight / (12 * scale)).floor().clamp(4, 56);
    }
    if (grid?.width != cols || grid?.height != rows || grid?.seed != w.seed) {
      grid = AsciiGrid(cols, rows, seed: w.seed);
      transition = AsciiTransition();
    }
    transition.update(grid!, w.effect, delta, moving: moving);
    controller?.attach(grid!);
    final planes = grid!.layers(
      w.effect,
      sample,
      motionPhase: tick,
      glyphs: w.glyphs,
      interaction: w.interaction,
      density: w.density,
      pointerStrength: fade * w.strength * settings.intensity,
      previous: transition.previous,
      progress: transition.progress,
      protectCenter: w.child != null,
      pointerX: x,
      pointerY: y,
    );
    for (final (index, layer) in planes.indexed) {
      final plane = node.children.item(index);
      if (plane == null) continue;
      final text = layer.isEmpty ? ' ' : layer;
      if (plane.textContent != text) plane.textContent = text;
    }
    cost.stop();
    if (moving) {
      previousWorkUs = cost.elapsedMicroseconds;
      scheduleSample();
    }
  }

  onFrame = draw.toJS;
  void wake() {
    invalidated = true;
    timer?.cancel();
    requestFrame();
  }

  // A font swap can change the column count without resizing the scene.
  unawaited(
    web.document.fonts.ready.toDart.then((_) {
      if (disposed) return;
      final width = measure.measureText('M').width;
      if (width == cell) return;
      cell = width;
      wake();
    }),
  );
  final observe = _watchArea(node, (value) {
    visible = value;
    if (visible) {
      wake();
    } else {
      suspend();
    }
  });
  final resize = web.ResizeObserver(
    (() {
      backdrop = null;
      wake();
    }).toJS,
  )..observe(node);
  final motion = (() {
    suspend();
    wake();
  }).toJS;
  web.document.addEventListener('visibilitychange', motion);
  prefers.addEventListener('change', motion);
  // Overlay controls are siblings of the glyph planes. Listen on their
  // common parent so pointer movement over the title reaches the field.
  final target = field().child == null ? node : node.parentElement ?? node;
  final moves = ((_Pointer e) {
    if (field().strength <= 0) return;
    if (field().child != null &&
        (!motionSettings().enabled || prefers.matches)) {
      return;
    }
    pointerExit = null;
    pendingPointer = (e.clientX, e.clientY);
    wake();
  }).toJS;
  target.addEventListener('pointermove', moves);
  target.addEventListener('pointerdown', moves);
  void clearPointer() {
    if ((pendingPointer == null && x == null) || pointerExit != null) return;
    pendingPointer = null;
    pointerExit = web.window.performance.now();
    wake();
  }

  final exits = clearPointer.toJS;
  // A mouse can still hover after release. Touch capture can end without
  // a move or leave, so discard the pending position on lift as well.
  final release = ((web.PointerEvent event) {
    if (event.pointerType != 'mouse') clearPointer();
  }).toJS;
  target.addEventListener('pointerup', release);
  target.addEventListener('pointerleave', exits);
  target.addEventListener('pointercancel', exits);
  // A paused scene still redraws when the host changes its effect.
  final config =
      web.MutationObserver(
        (() {
          wake();
        }).toJS,
      )..observe(
        node,
        web.MutationObserverInit(
          attributes: true,
          attributeFilter: [
            'data-scene'.toJS,
            if (field().usesFittedGrid) 'style'.toJS,
          ].toJS,
        ),
      );
  return () {
    suspend();
    controller?.detach(grid);
    disposed = true;
    observe.disconnect();
    resize.disconnect();
    config.disconnect();
    target.removeEventListener('pointermove', moves);
    target.removeEventListener('pointerdown', moves);
    target.removeEventListener('pointerup', release);
    target.removeEventListener('pointerleave', exits);
    target.removeEventListener('pointercancel', exits);
    prefers.removeEventListener('change', motion);
    web.document.removeEventListener('visibilitychange', motion);
  };
}

class PanelController {
  web.HTMLDialogElement? _dialog;
  web.HTMLElement? _trigger;
  Panel? _panel;
  late final _outside = ((web.Event event) {
    final panel = _panel;
    final target = event.target;
    if (panel != null &&
        !panel.focusTrap &&
        panel.barrierDismissible &&
        target.isA<web.Node>() &&
        !_dialog!.contains(target as web.Node)) {
      panel.onClose?.call();
    }
  }).toJS;

  void sync(h.BuildContext context, Panel panel) {
    final dialog = _element(context) as web.HTMLDialogElement?;
    if (dialog == null) return;
    // Jaspr may reconcile away the browser-managed open attribute.
    if (_dialog == dialog && !dialog.open) dialog.open = true;
    if (!panel.isOpen) {
      close(panel);
      return;
    }
    final previous = _panel;
    _panel = panel;
    if (previous == null) {
      _dialog = dialog;
      final active = web.document.activeElement;
      if (active != null && active.isA<web.HTMLElement>()) {
        _trigger = active as web.HTMLElement;
        // Own restoration even if restoreFocus changes while open.
        _trigger!.blur();
      }
    } else if (previous.focusTrap == panel.focusTrap) {
      return;
    } else {
      dialog.close();
      web.document.removeEventListener('click', _outside, true.toJS);
    }
    if (panel.focusTrap) {
      dialog.showModal();
    } else {
      dialog.show();
      web.document.addEventListener('click', _outside, true.toJS);
    }
  }

  void close(Panel panel) {
    final dialog = _dialog;
    if (dialog == null) return;
    web.document.removeEventListener('click', _outside, true.toJS);
    final active = web.document.activeElement;
    final restore =
        panel.restoreFocus &&
        (active == web.document.body || dialog.contains(active));
    dialog.close();
    if (restore && _trigger?.isConnected == true) _trigger!.focus();
    _dialog = null;
    _trigger = null;
    _panel = null;
  }
}

VoidCallback sampleSignal(
  h.BuildContext context,
  ValueChanged<double> advance, {
  int minIntervalMs = 100,
  VoidCallback? onReduced,
}) {
  final node = _element(context);
  if (node == null) return () {};
  final reduced = web.window.matchMedia('(prefers-reduced-motion: reduce)');
  var visible = false, disposed = false;
  int? frame;
  num? last;
  void tick(num timestamp) {
    frame = null;
    if (disposed || !visible || web.document.hidden || reduced.matches) return;
    last ??= timestamp;
    final delta = timestamp - last!;
    if (delta >= minIntervalMs) {
      last = timestamp;
      advance(delta.clamp(0, 250) / 1000);
    }
    if (!disposed) frame = web.window.requestAnimationFrame(tick.toJS);
  }

  void sync() {
    if (disposed || !visible || web.document.hidden || reduced.matches) {
      if (frame != null) web.window.cancelAnimationFrame(frame!);
      last = null;
      frame = null;
      if (!disposed && reduced.matches) onReduced?.call();
    } else {
      frame ??= web.window.requestAnimationFrame(tick.toJS);
    }
  }

  final observer = _watchArea(node, (value) {
    visible = value;
    sync();
  });
  final listener = sync.toJS;
  reduced.addEventListener('change', listener);
  web.document.addEventListener('visibilitychange', listener);
  return () {
    disposed = true;
    sync();
    reduced.removeEventListener('change', listener);
    web.document.removeEventListener('visibilitychange', listener);
    observer.disconnect();
  };
}

h.Component multilineText(String value) => h.Component.text(value);

void focusMenu(h.BuildContext context, int? index) {
  final selector = index == null
      ? '[aria-haspopup=menu],[data-nav-trigger],select[aria-haspopup=listbox],[data-combobox-trigger],[data-date-trigger]'
      : '[data-menu-index="$index"]';
  final root = _element(context);
  final target = root?.querySelector(selector) as web.HTMLElement?;
  if (target == null) return;
  final popup =
      root?.querySelector('[data-menu-fit-trigger]') as web.HTMLElement?;
  if (popup == null) {
    target.focus();
    return;
  }
  // Keep the document and any scrollable drawer at their existing offsets.
  target.focus(web.FocusOptions(preventScroll: true));
  if (index == null) return;
  final row = target.getBoundingClientRect();
  final bounds = popup.getBoundingClientRect();
  if (row.top < bounds.top) {
    popup.scrollTop += row.top - bounds.top;
  } else if (row.bottom > bounds.bottom) {
    popup.scrollTop += row.bottom - bounds.bottom;
  }
}

({double x, double y})? menuOrigin(web.MouseEvent event) {
  final pointer = _Pointer(event);
  if (pointer.clientX == 0 && pointer.clientY == 0 && event.button == 0) {
    return null;
  }
  final rect = (event.currentTarget as web.HTMLElement).getBoundingClientRect();
  return (x: pointer.clientX - rect.left, y: pointer.clientY - rect.top);
}

/// The popover remains in the themed subtree while painting above clipping
/// ancestors. Track scroll containers as well as viewport and content changes.
VoidCallback anchorMenu(
  h.BuildContext context,
  DropdownAlignment alignment,
  VoidCallback dismiss, {
  ({double x, double y})? origin,
  ArcaneHoverCard? floating,
  VoidCallback? onEscape,
}) {
  final root = _element(context)!;
  final popup = root.lastElementChild as web.HTMLElement;
  final fitTrigger = popup.hasAttribute('data-menu-fit-trigger');
  final combo = popup.hasAttribute('data-combobox-popup');
  final date = popup.getAttribute('data-date-popup');
  final select = popup.hasAttribute('data-select-popup');
  final button =
      (date != null
              ? root.querySelector('[data-date-trigger]')
              : combo
              ? root.querySelector('[data-combobox-trigger]')
              : root.firstElementChild)
          as web.HTMLElement;
  if (button.matches(':disabled,fieldset:disabled *')) {
    dismiss();
    return () {};
  }
  bool disposed = false;
  void place() {
    if (disposed || !popup.isConnected) return;
    final rect = button.getBoundingClientRect();
    final width = web.window.innerWidth;
    final area = _occlusion();
    final height = web.window.innerHeight - area.top - area.bottom;
    final triggerTop = rect.top - area.top;
    final triggerBottom = rect.bottom - area.top;
    if (triggerBottom < 0 ||
        triggerTop > height ||
        rect.left > width ||
        rect.right < 0) {
      dismiss();
      return;
    }
    if (floating != null) {
      popup.style.maxHeight = '${(height - 16).clamp(0, height)}px';
      final point = placeFloating(
        anchor: (
          left: rect.left,
          top: triggerTop,
          width: rect.width,
          height: rect.height,
        ),
        viewportWidth: width.toDouble(),
        viewportHeight: height.toDouble(),
        width: popup.offsetWidth.toDouble(),
        height: popup.offsetHeight.toDouble(),
        position: floating.position,
        offset: floating.offset.toDouble(),
        rtl: web.window.getComputedStyle(button).direction == 'rtl',
      );
      popup.setAttribute(
        'data-floating-edge',
        point.top + popup.offsetHeight <= triggerTop
            ? 'bottom'
            : point.top >= triggerBottom
            ? 'top'
            : point.left + popup.offsetWidth <= rect.left
            ? 'right'
            : 'left',
      );
      popup.style.left = '${point.left}px';
      popup.style.top = '${area.top + point.top}px';
      return;
    }
    final style = popup.getAttribute('data-menu-style');
    // Keep a lifted print button's popover at its resting anchor.
    final resting =
        popup.hasAttribute('data-menu-anchor-width') &&
            (style == 'neubrutalism' || style == 'neucomic')
        ? root.getBoundingClientRect()
        : null;
    final anchorTop = resting != null
        ? resting.top - area.top
        : triggerTop + (origin?.y ?? 0);
    final anchorBottom = resting != null
        ? resting.bottom - area.top
        : origin == null
        ? triggerBottom
        : anchorTop;
    final bar = popup.hasAttribute('data-menubar-panel');
    if (date != null) {
      popup.style.setProperty(
        '--date-width',
        '${root.getBoundingClientRect().width}px',
      );
    }
    final gap = date != null
        ? switch (date) {
            'win95' => 2,
            'neucomic' || 'neubrutalism' => 16,
            _ => 8,
          }
        : popup.hasAttribute('data-context-panel')
        ? 0
        : switch ((style, bar)) {
            ('win95', true) => 1,
            ('ascii', false) ||
            ('win95', false) ||
            ('neucomic' || 'neubrutalism', true) => 0,
            ('ascii' || 'minimalism' || 'shadcn', true) ||
            ('neon' || 'neucomic' || 'neubrutalism', _) => 8,
            _ => 4,
          };
    final inset = bar && (style == 'minimalism' || style == 'shadcn') ? 4 : 0;
    if (fitTrigger) {
      popup.style.setProperty('--menu-trigger-width', '${rect.width}px');
    } else if (select || combo) {
      final minimum = select ? 192 : 0;
      popup.style.width =
          '${rect.width.ceil().clamp(minimum, width < minimum + 16 ? minimum : width - 16)}px';
    } else if (popup.hasAttribute('data-menu-anchor-width')) {
      // The original sizes a dropdown to its enclosing control, rounding
      // fractional columns outwards. A popover is outside normal flow.
      final anchor = root.getBoundingClientRect().width.ceil();
      popup.style.width =
          '${anchor.clamp(160, width < 176 ? 160 : width - 16)}px';
    }
    final availableAbove = anchorTop - gap - 8;
    final availableBelow = height - anchorBottom - gap - 8;
    final above =
        availableBelow < popup.scrollHeight && availableAbove > availableBelow;
    final available = above ? availableAbove : availableBelow;
    final limit = (combo || select) && height > 336 ? 320 : height - 16;
    popup.style.maxHeight = '${available.clamp(48, limit < 48 ? 48 : limit)}px';
    final left = origin != null
        ? rect.left + origin.x
        : switch (alignment) {
            DropdownAlignment.left => (resting?.left ?? rect.left) - inset,
            DropdownAlignment.center =>
              rect.left + (rect.width - popup.offsetWidth) / 2,
            DropdownAlignment.right => rect.right - popup.offsetWidth,
          };
    final top = above
        ? anchorTop - popup.offsetHeight - gap
        : anchorBottom + gap;
    popup.style.left =
        '${left.clamp(8, (width - popup.offsetWidth - 8).clamp(8, double.infinity))}px';
    popup.style.top =
        '${area.top + top.clamp(8, (height - popup.offsetHeight - 8).clamp(8, double.infinity))}px';
  }

  if (popup.hasProperty('showPopover'.toJS).toDart &&
      !popup.matches(':popover-open')) {
    popup.showPopover();
  }
  if (fitTrigger) place();
  if (date != null || combo) {
    place();
    final target = date == null
        ? popup.querySelector('input:enabled, [role=option]:enabled')
        : popup.querySelector('[data-calendar][aria-pressed=true]:enabled') ??
              popup.querySelector('[data-calendar][aria-pressed]:enabled');
    (target as web.HTMLElement? ?? popup).focus(
      web.FocusOptions(preventScroll: true),
    );
  }
  int? placementFrame;
  final observer = web.ResizeObserver(
    (JSArray<web.ResizeObserverEntry> _, web.ResizeObserver _) {
      if (!combo && date == null) {
        place();
        return;
      }
      // Filtering can flip the popup and change its height. Avoid resizing
      // the observed element inside WebKit's current layout pass.
      placementFrame ??= web.window.requestAnimationFrame(
        ((num _) {
          placementFrame = null;
          place();
        }).toJS,
      );
    }.toJS,
  );
  observer.observe(button);
  observer.observe(popup);
  if (date != null || popup.hasAttribute('data-menu-anchor-width')) {
    observer.observe(root);
  }
  final fieldsets = web.MutationObserver(
    (() {
      if (!disposed && button.matches(':disabled,fieldset:disabled *')) {
        dismiss();
      }
    }).toJS,
  );
  for (
    var group = button.closest('fieldset');
    group != null;
    group = group.parentElement?.closest('fieldset')
  ) {
    fieldsets.observe(
      group,
      web.MutationObserverInit(
        attributes: true,
        attributeFilter: ['disabled'.toJS].toJS,
      ),
    );
  }
  final move = ((web.Event event) {
    if (event.target != popup) place();
  }).toJS;
  final outside = ((web.Event event) {
    if ((floating?.closeOnOutsideClick ?? true) &&
        !root.contains(event.target as web.Node?)) {
      dismiss();
      if (fitTrigger && event.type == 'pointerdown') {
        // Give an outside control its ordinary focus. A click on blank
        // space would otherwise leave keyboard navigation at the body.
        web.window.requestAnimationFrame(
          ((num _) {
            if (button.isConnected &&
                web.document.activeElement == web.document.body) {
              button.focus(web.FocusOptions(preventScroll: true));
            }
          }).toJS,
        );
      }
    }
  }).toJS;
  final escape = ((web.KeyboardEvent event) {
    if (!disposed &&
        !event.defaultPrevented &&
        event.key == 'Escape' &&
        onEscape != null) {
      event.preventDefault();
      onEscape();
    }
  }).toJS;
  if (onEscape != null) web.document.addEventListener('keydown', escape);
  web.document.addEventListener('pointerdown', outside, true.toJS);
  web.document.addEventListener('focusin', outside, true.toJS);
  web.document.addEventListener('scroll', move, true.toJS);
  final stopViewport = watchViewport((_, _) => place());
  return () {
    disposed = true;
    observer.disconnect();
    if (placementFrame != null) {
      web.window.cancelAnimationFrame(placementFrame!);
    }
    fieldsets.disconnect();
    if (onEscape != null) web.document.removeEventListener('keydown', escape);
    web.document.removeEventListener('pointerdown', outside, true.toJS);
    web.document.removeEventListener('focusin', outside, true.toJS);
    web.document.removeEventListener('scroll', move, true.toJS);
    stopViewport();
  };
}

web.HTMLElement? relatedFocus(web.FocusEvent event) {
  final target = event.relatedTarget;
  return target != null && target.isA<web.HTMLElement>()
      ? target as web.HTMLElement
      : null;
}

bool imageComplete(h.BuildContext context) {
  final node = _element(context);
  if (node == null) return false;
  final image = node.isA<web.HTMLImageElement>()
      ? node
      : node.querySelector('img');
  return image != null && (image as web.HTMLImageElement).complete;
}

bool brokenAvatar(h.BuildContext context) {
  final node = _element(context);
  if (node == null || !node.isA<web.HTMLImageElement>()) return false;
  final image = node as web.HTMLImageElement;
  return image.complete && image.naturalWidth == 0;
}

double resizeCoordinate(web.PointerEvent event, bool horizontal) =>
    horizontal ? _Pointer(event).clientX : _Pointer(event).clientY;

double? setVirtualOffset(h.BuildContext context, double offset) {
  final node = _element(context);
  if (node == null) return null;
  node.scrollTop = offset;
  // The browser can round a fractional offset to a device pixel.
  return node.scrollTop.toDouble();
}

VoidCallback rememberScroll(h.BuildContext context, String id) {
  final node = _element(context);
  if (node == null) return () {};
  final key = 'arcane:scroll:$id';
  try {
    final storage = web.window.sessionStorage;
    void persist() {
      try {
        storage.setItem(key, node.scrollTop.toString());
      } on Object {
        // Storage can become unavailable while the view stays open.
      }
    }

    // The element can receive input before the first post-frame callback.
    // Do not rewind an already scrolled rail to the old session offset.
    if (node.scrollTop != 0) {
      persist();
    } else {
      final offset = double.tryParse(storage.getItem(key) ?? '');
      if (offset != null && offset.isFinite && offset >= 0) {
        node.scrollTop = offset;
      }
    }
    final save = ((web.Event _) => persist()).toJS;
    node.addEventListener('scroll', save);
    return () => node.removeEventListener('scroll', save);
  } on Object {
    // Private browsing can disallow session storage.
    return () {};
  }
}

void focusFloating(h.BuildContext context, bool popup) {
  final root = _element(context);
  final selector = popup ? '[popover]' : 'button,[tabindex]';
  (root?.querySelector(selector) as web.HTMLElement?)?.focus();
}

void paintCarousel(h.BuildContext context, CarouselTrack track) {
  final node = _element(context);
  if (node == null || node.children.length != track.length) return;
  final direction = web.window.getComputedStyle(node).direction == 'rtl'
      ? -1
      : 1;
  for (var i = 0; i < track.length; i++) {
    final child = node.children.item(i)! as web.HTMLElement;
    final delta = direction * (track.slot(i) - i);
    child.style.transform =
        'translateX(calc((100% + ${track.config.gap}px) * $delta))';
    final inert = !track.interactive(i);
    if (child.inert != inert) child.inert = inert;
  }
}

VoidCallback observeGallery(
  h.BuildContext context,
  void Function(List<double>, bool) resize,
) {
  final node = _element(context);
  if (node == null) return () {};
  final tiles = node.querySelectorAll(':scope > [data-gallery-tile]');
  void measure() {
    final heights = [
      for (var i = 0; i < tiles.length; i++)
        (tiles.item(i)! as web.Element)
            .getBoundingClientRect()
            .height
            .toDouble(),
    ];
    if (heights.every((h) => h > 0)) {
      resize(heights, web.window.getComputedStyle(node).direction == 'rtl');
    }
  }

  final observer = web.ResizeObserver(measure.toJS);
  for (var i = 0; i < tiles.length; i++) {
    observer.observe(tiles.item(i)! as web.Element);
  }
  final direction = web.MutationObserver(measure.toJS);
  for (web.Element? e = node; e != null; e = e.parentElement) {
    direction.observe(
      e,
      web.MutationObserverInit(
        attributes: true,
        attributeFilter: ['dir'.toJS].toJS,
      ),
    );
  }
  return () {
    observer.disconnect();
    direction.disconnect();
  };
}

void syncTableCheckbox(h.BuildContext context, bool? value) {
  final input =
      _element(context)?.querySelector('input') as web.HTMLInputElement?;
  if (input != null) {
    input.checked = value == true;
    input.indeterminate = value == null;
  }
}

void reveal(h.BuildContext context) => _element(context)?.scrollIntoView();
