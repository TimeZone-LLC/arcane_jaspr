import 'dart:async';
import 'dart:ui' show FlutterView;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

mixin VisibleAnimation<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  late final Ticker _ticker = createTicker((elapsed) {
    final now = SchedulerBinding.instance.currentFrameTimeStamp;
    _origin ??= now - elapsed;
    onTick(now - _origin!);
  });
  Timer? _wake;
  Duration? _origin;
  int firstFrame = -1;

  // An active ticker requests a whole engine frame even if its callback
  // returns immediately. Only request vsync when the next sample is due.
  void deferSample(Duration delay) {
    if (!_ticker.isActive || delay <= Duration.zero) return;
    _ticker.stop();
    _wake = Timer(delay, () {
      _wake = null;
      if (mounted && moving) _ticker.start();
    });
  }

  // A replacement animation may need a sample before an old timer is due.
  void resumeSampling() {
    if (_wake == null) return;
    _wake!.cancel();
    _wake = null;
    if (moving) _ticker.start();
  }

  void onTick(Duration now);
  bool get tickerActive => _ticker.isActive || _wake != null;
  Duration? last;
  bool moving = false;

  Widget watchVisibility(Widget child) {
    // A muted ticker still accumulates elapsed time. Cancel the wakeup
    // and restart the sample clock when the enclosing route becomes active.
    final enabled = moving && TickerMode.valuesOf(context).enabled;
    if (!enabled) _setVisible(false);
    return _VisibilityBoundary(
      onChanged: enabled ? _setVisible : null,
      child: child,
    );
  }

  void _setVisible(bool visible) {
    if (!mounted) return;
    if (moving && visible) {
      if (!tickerActive) {
        _origin = null;
        firstFrame =
            WidgetsBinding.instance.platformDispatcher.frameData.frameNumber;
        last = null;
        _ticker.start();
      }
    } else {
      stopSampling();
    }
  }

  // Stop inside the final tick so Flutter does not request an empty frame
  // before the finished widget gets a chance to rebuild.
  void stopSampling() {
    _wake?.cancel();
    _wake = null;
    if (_ticker.isActive) _ticker.stop();
  }

  @override
  void dispose() {
    _wake?.cancel();
    _ticker.dispose();
    super.dispose();
  }
}

/// Suspend controllers owned by Flutter, including indeterminate progress.
class VisibleTickerMode extends StatefulWidget {
  final Widget child;
  const VisibleTickerMode({required this.child, super.key});

  @override
  State<VisibleTickerMode> createState() => _VisibleTickerModeState();
}

class _VisibleTickerModeState extends State<VisibleTickerMode> {
  bool visible = false;

  void _setVisible(bool value) {
    if (mounted && visible != value) setState(() => visible = value);
  }

  @override
  Widget build(BuildContext context) => _VisibilityBoundary(
    onChanged: _setVisible,
    child: TickerMode(enabled: visible, child: widget.child),
  );
}

class _VisibilityBoundary extends SingleChildRenderObjectWidget {
  final ValueChanged<bool>? onChanged;
  const _VisibilityBoundary({required this.onChanged, required super.child});

  @override
  _RenderVisibilityBoundary createRenderObject(BuildContext context) =>
      _RenderVisibilityBoundary(View.of(context), onChanged);

  @override
  void updateRenderObject(BuildContext context, _RenderVisibilityBoundary box) {
    box.view = View.of(context);
    box.onChanged = onChanged;
  }
}

/// A retained child can move or disappear without rebuilding or scrolling.
/// Its own layer reports both composition and removal from the painted tree.
class _RenderVisibilityBoundary extends RenderProxyBox {
  FlutterView view;
  ValueChanged<bool>? _onChanged;
  VoidCallback? _cancel;
  final _transform = Matrix4.identity();
  bool _pending = false;
  bool _visible = false;

  _RenderVisibilityBoundary(this.view, this._onChanged);

  @override
  bool get isRepaintBoundary => true;

  set onChanged(ValueChanged<bool>? value) {
    if (_onChanged == value) return;
    _onChanged = value;
    _visible = false;
    if (value == null) {
      _cancel?.call();
      _cancel = null;
    } else {
      markNeedsPaint();
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_onChanged != null) {
      _cancel ??= context.addCompositionCallback(_composed);
    }
    super.paint(context, offset);
  }

  void _composed(Layer layer) {
    // A repaint can detach and reattach a layer within the same frame.
    if (_pending) return;
    _pending = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _pending = false;
      if (_onChanged == null || !attached) return;
      final visible = layer.attached && _inView(layer as OffsetLayer);
      if (_visible == visible) return;
      _visible = visible;
      _onChanged!(visible);
    });
  }

  bool _inView(OffsetLayer layer) {
    var bounds = paintBounds.shift(layer.offset);
    Layer child = layer;
    while (child.parent != null) {
      final parent = child.parent!;
      if (parent is OpacityLayer && parent.alpha == 0) return false;
      final clip = parent.describeClipBounds();
      if (clip != null) {
        bounds = bounds.intersect(clip);
        if (bounds.isEmpty) return false;
      }
      _transform.setIdentity();
      parent.applyTransform(child, _transform);
      bounds = MatrixUtils.transformRect(_transform, bounds);
      child = parent;
    }
    return !bounds.isEmpty && bounds.overlaps(Offset.zero & view.physicalSize);
  }

  @override
  void dispose() {
    _cancel?.call();
    _onChanged = null;
    super.dispose();
  }
}
