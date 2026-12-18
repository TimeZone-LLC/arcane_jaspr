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
  late final value = ValueNotifier<int>(motion.value);

  @override
  void onTick(Duration now) {
    if (!moving) return;
    final elapsed = now - (last ?? now);
    last = now;
    final settled = motion.settled;
    if (motion.advance(widget.counter, elapsed)) value.value = motion.value;
    // Sample changes only rebuild the display. Keep visibility and semantics
    // unchanged until there is a new settled reading to announce.
    if (settled != motion.settled) setState(() {});
    deferSample(motion.delay);
  }

  @override
  void dispose() {
    value.dispose();
    super.dispose();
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
        child: ValueListenableBuilder<int>(
          valueListenable: value,
          builder: (context, sample, child) =>
              widget.render(counter.display(moving ? sample : motion.settled)),
        ),
      ),
    );
  }
}
