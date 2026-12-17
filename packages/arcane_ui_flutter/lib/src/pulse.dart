import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/visible_animation.dart';
import 'package:flutter/material.dart';

Widget motionPulse(
  BuildContext context,
  a.ArcaneTheme theme,
  bool enabled,
  Widget child, {
  bool scale = false,
}) {
  if (!enabled ||
      theme.reducedMotion ||
      MediaQuery.disableAnimationsOf(context)) {
    return child;
  }
  return VisibleTickerMode(child: _Pulse(child, scale));
}

class _Pulse extends StatefulWidget {
  final Widget child;
  final bool scale;
  const _Pulse(this.child, this.scale);
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
    lowerBound: widget.scale ? .85 : .5,
    upperBound: 1,
    value: 1,
  )..repeat(reverse: true);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.scale
      ? ScaleTransition(scale: controller, child: widget.child)
      : FadeTransition(opacity: controller, child: widget.child);
}
