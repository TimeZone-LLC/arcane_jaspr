import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/visible_animation.dart';
import 'package:flutter/widgets.dart';

class NativeSlotCounter extends StatefulWidget {
  final a.ArcaneSlotCounter counter;
  final a.ArcaneTheme theme;
  final Widget Function(a.Widget) render;
  const NativeSlotCounter(this.counter, this.theme, this.render, {super.key});
  @override
  State<NativeSlotCounter> createState() => _CounterState();
}

class _CounterState extends State<NativeSlotCounter>
    with SingleTickerProviderStateMixin, VisibleAnimation<NativeSlotCounter> {
  late final motion = a.SlotCounterMotion(widget.counter);

  @override
  void onTick(Duration now) {
    if (!moving) return;
    final elapsed = now - (last ?? now);
    last = now;
    if (motion.advance(widget.counter, elapsed)) setState(() {});
    deferSample(motion.delay);
  }

  @override
  Widget build(BuildContext context) {
    final counter = widget.counter;
    moving =
        counter.playing &&
        !widget.theme.reducedMotion &&
        !MediaQuery.disableAnimationsOf(context);
    return watchVisibility(
      Semantics(
        label: counter.description(motion.settled),
        excludeSemantics: true,
        child: widget.render(
          counter.display(moving ? motion.value : motion.settled),
        ),
      ),
    );
  }
}
