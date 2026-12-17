import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/visible_animation.dart';
import 'package:flutter/material.dart';

class NativeCarouselTrack extends StatefulWidget {
  final a.CarouselTrack track;
  final List<Widget> slides;
  const NativeCarouselTrack(this.track, this.slides, {super.key});

  @override
  State<NativeCarouselTrack> createState() => _TrackState();
}

class _TrackState extends State<NativeCarouselTrack>
    with SingleTickerProviderStateMixin, VisibleAnimation<NativeCarouselTrack> {
  @override
  void onTick(Duration now) {
    final elapsed = now - (last ?? now);
    last = now;
    final track = widget.track;
    if (!track.playing || track.motion.dragging || elapsed == Duration.zero) {
      return;
    }
    final before = track.motion.position;
    track.advance(elapsed.inMicroseconds / Duration.microsecondsPerSecond);
    if (before != track.motion.position) setState(() {});
  }

  void release() {
    if (mounted && widget.track.motion.dragging) setState(widget.track.release);
  }

  @override
  Widget build(BuildContext context) {
    final track = widget.track;
    moving = track.playing && !MediaQuery.disableAnimationsOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return watchVisibility(
      LayoutBuilder(
        builder: (context, bounds) {
          final width = bounds.hasBoundedWidth ? bounds.maxWidth : 320.0;
          final stride = track.stride(width);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: track.scrollable
                ? (_) => track.motion.beginDrag()
                : null,
            onHorizontalDragUpdate: track.scrollable
                ? (event) => setState(
                    () => track.drag(event.delta.dx, width, rtl: rtl),
                  )
                : null,
            onHorizontalDragEnd: track.scrollable ? (_) => release() : null,
            onHorizontalDragCancel: track.scrollable ? release : null,
            child: ClipRect(
              child: SizedBox(
                width: width,
                child: Stack(
                  alignment: AlignmentDirectional.topStart,
                  children: [
                    for (final (i, slide) in widget.slides.indexed)
                      Transform.translate(
                        key: slide.key ?? ValueKey(i),
                        offset: Offset(
                          (rtl ? -1 : 1) * stride * track.slot(i),
                          0,
                        ),
                        child: SizedBox(
                          width: stride - track.config.gap,
                          child: ExcludeFocus(
                            excluding: !track.interactive(i),
                            child: ExcludeSemantics(
                              excluding: !track.interactive(i),
                              child: IgnorePointer(
                                ignoring: !track.interactive(i),
                                child: RepaintBoundary(child: slide),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
