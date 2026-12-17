part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

class _SlotCounter extends h.StatefulComponent {
  final a.ArcaneSlotCounter counter;
  final a.ArcaneTheme theme;
  final _Host host;
  const _SlotCounter(this.counter, this.theme, this.host, {super.key});
  @override
  h.State<_SlotCounter> createState() => _SlotCounterState();
}

class _SlotCounterState extends h.State<_SlotCounter> {
  late final motion = a.SlotCounterMotion(component.counter);
  a.VoidCallback? stop;
  bool get playing =>
      component.counter.playing && !component.theme.reducedMotion;

  void sync() {
    if (!h.kIsWeb) return;
    if (!playing) {
      stop?.call();
      stop = null;
    } else if (stop == null) {
      context.binding.addPostFrameCallback(() {
        if (!mounted || !playing) return;
        stop ??= browser.sampleSignal(context, (seconds) {
          final elapsed = Duration(milliseconds: (seconds * 1000).round());
          if (mounted && motion.advance(component.counter, elapsed)) {
            setState(() {});
          }
        }, minIntervalMs: component.counter.spinIntervalMs.clamp(1, 100));
      });
    }
  }

  @override
  void initState() {
    super.initState();
    sync();
  }

  @override
  void didUpdateComponent(_SlotCounter oldComponent) {
    super.didUpdateComponent(oldComponent);
    sync();
  }

  @override
  void dispose() {
    stop?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    final counter = component.counter;
    return _el(
      'div',
      attrs: {'role': 'img', 'aria-label': counter.description(motion.settled)},
      children: [
        component.host.render(
          counter.display(playing ? motion.value : motion.settled),
        ),
      ],
    );
  }
}
