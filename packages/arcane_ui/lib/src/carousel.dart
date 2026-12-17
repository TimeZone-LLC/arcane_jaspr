import 'dart:async';
import 'dart:math' as math;

import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// A free-scrolling row. Each card gets finite width even on a small screen.
class CardCarousel extends StatelessWidget {
  final List<Widget> children;
  final double gap;
  final EdgeInsets? padding;
  final double? height;
  const CardCarousel({
    this.children = const [],
    this.gap = 16,
    this.padding,
    this.height,
    super.key,
  }) : assert(gap >= 0),
       assert(height == null || height > 0);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, bounds) => Container(
      padding: padding,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: gap,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final child in children)
              if (height == null &&
                  child is Card &&
                  !child.fillWidth &&
                  CardFace.resolve(context.theme, child) != null)
                Container(
                  key: child.key,
                  constraints: BoxConstraints(
                    maxWidth: math.min(320, bounds.maxWidth * .85),
                  ),
                  child: child,
                )
              else
                SizedBox(
                  width: math.min(320, bounds.maxWidth * .85),
                  height: height,
                  child: height == null
                      ? child
                      : SingleChildScrollView(child: child),
                ),
          ],
        ),
      ),
    ),
  );
}

class ArcaneNavigableCarousel extends StatefulWidget {
  final List<Widget> children;
  final double gap;
  final bool showArrows, showIndicators;
  final int visibleItems;
  final double? height;
  final String label;
  const ArcaneNavigableCarousel({
    required this.children,
    this.gap = 16,
    this.showArrows = true,
    this.showIndicators = true,
    this.visibleItems = 1,
    this.height,
    this.label = 'Carousel',
    super.key,
  }) : assert(gap >= 0),
       assert(visibleItems > 0),
       assert(height == null || height > 0);
  int get interval => 0;
  int get resumeDelay => 0;
  bool get loop => false;
  @override
  State<ArcaneNavigableCarousel> createState() => _CarouselState();
}

class ArcaneHeroCarousel extends ArcaneNavigableCarousel {
  final int autoPlayInterval;
  const ArcaneHeroCarousel({
    required super.children,
    this.autoPlayInterval = 5000,
    super.showArrows,
    super.showIndicators,
    super.height = 400,
    super.label = 'Highlights',
    super.key,
  }) : assert(autoPlayInterval >= 0);
  @override
  int get interval => autoPlayInterval;
  @override
  bool get loop => true;
}

/// Rotate through a single copy of the items. The duration describes one
/// complete cycle in seconds, and the delay is the pause after manual input.
class ArcaneInfiniteCarousel extends ArcaneNavigableCarousel {
  final int animationDuration;
  @override
  final int resumeDelay;
  const ArcaneInfiniteCarousel({
    required super.children,
    super.gap = 24,
    this.animationDuration = 60,
    this.resumeDelay = 5,
    super.label = 'Featured items',
    super.key,
  }) : assert(animationDuration >= 0),
       assert(resumeDelay >= 0),
       super(visibleItems: 3, showIndicators: false);
  @override
  int get interval => animationDuration == 0
      ? 0
      : math.max(
          1000,
          (1000 * animationDuration / math.max(1, children.length)).round(),
        );
  @override
  bool get loop => true;
}

/// The position is in card widths including the gap. Both hosts advance the
/// same model using their own frame clocks, without cloning interactive cards.
class CarouselMotion {
  double _position = 0;
  double _delay = 0;
  bool _dragging = false;
  double get position => _position;
  int nearest(int length) => length == 0 ? 0 : _position.round() % length;
  bool get dragging => _dragging;

  void jump(int target, int length, int resumeDelay) {
    _position = length < 2 ? 0 : (target % length).toDouble();
    _delay = resumeDelay.toDouble();
    _dragging = false;
  }

  void advance(double seconds, int length, int cycleSeconds) {
    if (_dragging || seconds <= 0 || length < 2 || cycleSeconds <= 0) return;
    final wait = math.min(seconds, _delay);
    _delay -= wait;
    _position = (_position + (seconds - wait) * length / cycleSeconds) % length;
  }

  void beginDrag() => _dragging = true;

  void drag(double delta, int length) {
    if (_dragging && length > 1) _position = (_position + delta) % length;
  }

  void endDrag(int length, int resumeDelay) {
    if (_dragging) jump(_position.round(), length, resumeDelay);
  }

  // The exiting item stays on the leading side until fully out of view.
  double slot(int item, int length) =>
      (item - _position.floor()) % length - (_position - _position.floor());
}

class CarouselTrack extends Widget {
  final ArcaneInfiniteCarousel config;
  final CarouselMotion motion;
  final int visible;
  final bool playing;
  final VoidCallback onPageChanged;
  const CarouselTrack({
    required this.config,
    required this.motion,
    required this.visible,
    required this.playing,
    required this.onPageChanged,
    super.key,
  });

  int get length => config.children.length;
  bool get scrollable => length > visible;
  double stride(double width) => (width + config.gap) / visible;
  double slot(int item) => motion.slot(item, length);
  bool interactive(int item) =>
      (item - motion.nearest(length)) % length < visible;

  void advance(double seconds) {
    if (!playing || !scrollable) return;
    final before = motion.nearest(length);
    motion.advance(seconds, length, config.animationDuration);
    if (before != motion.nearest(length)) onPageChanged();
  }

  void drag(double dx, double width, {required bool rtl}) {
    if (!scrollable || width <= 0) return;
    final before = motion.nearest(length);
    motion.drag((rtl ? dx : -dx) / stride(width), length);
    if (before != motion.nearest(length)) onPageChanged();
  }

  void release() {
    final before = motion.nearest(length);
    motion.endDrag(length, config.resumeDelay);
    if (before != motion.nearest(length)) onPageChanged();
  }
}

class _CarouselState extends State<ArcaneNavigableCarousel> {
  int index = 0;
  final motion = CarouselMotion();
  bool paused = false, hover = false, focus = false;
  Timer? timer;
  (int, int, int)? scheduled;

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(ArcaneNavigableCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    index = index.clamp(0, math.max(0, widget.children.length - 1));
    if (oldWidget.children.length != widget.children.length) {
      motion.jump(
        motion
            .nearest(oldWidget.children.length)
            .clamp(0, math.max(0, widget.children.length - 1)),
        widget.children.length,
        0,
      );
    }
  }

  void move(int target, int count, {bool automatic = false}) {
    if (!mounted || count <= 1) return;
    timer?.cancel();
    if (widget is ArcaneInfiniteCarousel) {
      setState(() => motion.jump(target, count, widget.resumeDelay));
      return;
    }
    setState(
      () => index = widget.loop ? target % count : target.clamp(0, count - 1),
    );
    if (!automatic && widget.resumeDelay > 0 && widget.interval > 0) {
      timer = Timer(Duration(seconds: widget.resumeDelay), () {
        if (mounted) setState(() {});
      });
    }
  }

  void watch(bool over, bool focused) {
    if (!mounted || (over == hover && focused == focus)) return;
    hover = over;
    focus = focused;
    if (widget is! ArcaneInfiniteCarousel && (hover || focus)) {
      timer?.cancel();
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduce = context.theme.reducedMotion;
    return LayoutBuilder(
      builder: (context, bounds) {
        final n = widget.children.length;
        final visible = math.min(
          widget.visibleItems,
          math.max(
            1,
            bounds.maxWidth.isFinite
                ? ((bounds.maxWidth + widget.gap) / (220 + widget.gap)).floor()
                : widget.visibleItems,
          ),
        );
        final count = n == 0
            ? 0
            : widget.loop && visible < n
            ? n
            : math.max(1, n - visible + 1);
        final config = widget;
        final continuous = config is ArcaneInfiniteCarousel;
        if (continuous && count <= 1) motion.jump(0, count, 0);
        final start = (continuous ? motion.nearest(n) : index)
            .clamp(0, math.max(0, count - 1))
            .toInt();
        final schedule = (start, count, widget.interval);
        if (scheduled != schedule) {
          if (scheduled?.$2 != count || scheduled?.$3 != widget.interval) {
            timer?.cancel();
          }
          scheduled = schedule;
        }
        final autoplay = widget.interval > 0 && count > 1 && !reduce;
        if (continuous ||
            !autoplay ||
            paused ||
            hover ||
            focus ||
            context.isServer) {
          timer?.cancel();
        } else if (!(timer?.isActive ?? false)) {
          timer = Timer(
            Duration(milliseconds: widget.interval),
            () => move(start + 1, count, automatic: true),
          );
        }
        if (n == 0) return const SizedBox.shrink();
        final slides = continuous
            ? CarouselTrack(
                config: config,
                motion: motion,
                visible: math.min(n, visible),
                playing:
                    autoplay &&
                    !paused &&
                    !hover &&
                    !focus &&
                    !context.isServer,
                onPageChanged: () {
                  if (mounted) setState(() {});
                },
              )
            : Row(
                spacing: widget.gap,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < math.min(n, visible); i++)
                    Expanded(
                      key: ValueKey((start + i) % n),
                      child: widget.children[(start + i) % n],
                    ),
                ],
              );
        return CarouselRegion(
          label: widget.label,
          onHover: (over) => watch(over, focus),
          onFocus: (focused) => watch(hover, focused),
          child: Collection(
            children: [
              if (widget.height == null)
                slides
              else
                SizedBox(
                  height: widget.height,
                  child: SingleChildScrollView(child: slides),
                ),
              if (count > 1)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (widget.showArrows ||
                        !widget.showIndicators ||
                        count > 7)
                      Button.outline(
                        icon: ArcaneIcon.chevronLeft(),
                        semanticLabel: 'Previous slide',
                        onPressed: widget.loop || start > 0
                            ? () => move(start - 1, count)
                            : null,
                      ),
                    if (widget.showIndicators && count <= 7)
                      for (var i = 0; i < count; i++)
                        Button(
                          label: '${i + 1}',
                          semanticLabel: 'Slide ${i + 1} of $count',
                          pressed: i == start,
                          variant: i == start
                              ? ButtonVariant.primary
                              : ButtonVariant.ghost,
                          onPressed: () => move(i, count),
                        )
                    else
                      Text('${start + 1} of $count'),
                    if (widget.showArrows ||
                        !widget.showIndicators ||
                        count > 7)
                      Button.outline(
                        icon: ArcaneIcon.chevronRight(),
                        semanticLabel: 'Next slide',
                        onPressed: widget.loop || start + 1 < count
                            ? () => move(start + 1, count)
                            : null,
                      ),
                    if (autoplay)
                      Button.ghost(
                        label: paused ? 'Play slides' : 'Pause slides',
                        onPressed: () => setState(() => paused = !paused),
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class CarouselRegion extends Widget {
  final String label;
  final Widget child;
  final ValueChanged<bool> onHover, onFocus;
  const CarouselRegion({
    required this.label,
    required this.child,
    required this.onHover,
    required this.onFocus,
    super.key,
  });
}

class ArcaneCarouselSection extends StatelessWidget {
  final String? label, subtitle;
  final String title;
  final Widget carousel;
  final Color? backgroundColor;
  final EdgeInsets padding;
  const ArcaneCarouselSection({
    this.label,
    required this.title,
    this.subtitle,
    required this.carousel,
    this.backgroundColor,
    this.padding = const EdgeInsets.all(24),
    super.key,
  });
  @override
  Widget build(BuildContext context) => Container(
    color: backgroundColor ?? Color(context.theme.colors.surface),
    padding: padding,
    child: Collection(
      children: [
        if (label != null) Text.bodySmall(label!),
        Text.heading2(title),
        if (subtitle != null) Text(subtitle!),
        carousel,
      ],
    ),
  );
}
