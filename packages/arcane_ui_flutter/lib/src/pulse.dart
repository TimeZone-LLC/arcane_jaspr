import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/visible_animation.dart';
import 'package:flutter/material.dart';

Widget motionPulse(
  BuildContext context,
  a.ArcaneTheme theme,
  bool enabled,
  Widget child, {
  bool scale = false,
  double start = 1,
  double end = .5,
  int steps = 0,
  Curve curve = Curves.easeInOut,
  Duration duration = const Duration(seconds: 1),
}) {
  if (!enabled ||
      theme.reducedMotion ||
      MediaQuery.disableAnimationsOf(context)) {
    return child;
  }
  return VisibleTickerMode(
    child: _Pulse(
      child,
      scale,
      start,
      scale ? .85 : end,
      steps,
      duration,
      curve,
    ),
  );
}

class _Pulse extends StatefulWidget {
  final Widget child;
  final bool scale;
  final double start, end;
  final Duration duration;
  final int steps;
  final Curve curve;
  const _Pulse(
    this.child,
    this.scale,
    this.start,
    this.end,
    this.steps,
    this.duration,
    this.curve,
  );
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..repeat(reverse: true);

  @override
  void didUpdateWidget(_Pulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      controller.duration = widget.duration;
      controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = widget.scale
        ? Curves.linear
        : widget.steps > 0
        ? _Steps(widget.steps)
        : widget.curve;
    final value = controller
        .drive(CurveTween(curve: curve))
        .drive(Tween<double>(begin: widget.start, end: widget.end));
    return widget.scale
        ? ScaleTransition(scale: value, child: widget.child)
        : FadeTransition(opacity: value, child: widget.child);
  }
}

class _Steps extends Curve {
  final int count;
  const _Steps(this.count);
  @override
  double transformInternal(double t) => (t * count).floor() / count;
}
