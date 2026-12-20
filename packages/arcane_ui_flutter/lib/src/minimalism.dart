import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/visible_animation.dart';
import 'package:flutter/rendering.dart' show RenderTransform;
import 'package:flutter/widgets.dart';

class NativeMinimalism extends StatefulWidget {
  final a.MinimalismWidget content;
  final a.ArcaneTheme theme;
  final Widget Function(a.Widget) render;
  const NativeMinimalism(this.content, this.theme, this.render, {super.key});

  @override
  State<NativeMinimalism> createState() => _MinimalismState();
}

class _MinimalismState extends State<NativeMinimalism>
    with SingleTickerProviderStateMixin, VisibleAnimation<NativeMinimalism> {
  final clock = ValueNotifier(Duration.zero);
  Duration elapsed = Duration.zero;
  late final reveal = ValueNotifier(0.0);
  bool focused = false, hovered = false, finished = false;
  late List<a.MinimalismLetter> letters;
  int _typed = 0;
  static const draw = Duration(milliseconds: 700);
  static const cursorSpan = Duration(milliseconds: 2400);

  @override
  void initState() {
    super.initState();
    if (widget.content case final a.MinimalismText text) letters = text.letters;
  }

  @override
  void didUpdateWidget(NativeMinimalism oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.content case final a.MinimalismText text) {
      final old = oldWidget.content as a.MinimalismText;
      if (text.text != old.text ||
          text.delay != old.delay ||
          text.duration != old.duration ||
          text.motion != old.motion ||
          text.cursor != old.cursor) {
        resumeSampling();
        letters = text.letters;
        _typed = 0;
        elapsed = clock.value = Duration.zero;
        last = null;
        finished = false;
      }
    }
  }

  @override
  void dispose() {
    if (widget.content is a.MinimalismReveal) reveal.dispose();
    clock.dispose();
    super.dispose();
  }

  @override
  void onTick(Duration now) {
    final delta = now - (last ?? now);
    last = now;
    if (!moving) return;
    final previous = elapsed;
    elapsed += delta;
    if (widget.content is! a.MinimalismText) clock.value = elapsed;
    switch (widget.content) {
      case a.MinimalismOrbit():
        // Flow listens to the clock directly and only updates paint transforms.
        return;
      case a.MinimalismDatum():
        if (elapsed < draw) return;
      case final a.MinimalismReveal content:
        if (elapsed < content.start) {
          deferSample(content.start - elapsed);
          return;
        }
        reveal.value = const Cubic(.22, 1, .36, 1).transform(
          ((elapsed - content.start).inMicroseconds /
                  content.span.inMicroseconds)
              .clamp(0.0, 1.0),
        );
        if (elapsed < content.start + content.span) return;
      case final a.MinimalismText text:
        final start = text.delay.isNegative ? Duration.zero : text.delay;
        if (elapsed < start) {
          deferSample(start - elapsed);
          return;
        }
        final end = start + text.duration;
        if (elapsed < end && text.motion == a.MinimalismTextMotion.typewriter) {
          // A typewriter letter changes only when its reveal completes.
          // Jump over missed letters together after a slow frame.
          final before = _typed;
          while (_typed < letters.length) {
            final next = letters[_typed];
            final wait = next.start + next.duration - elapsed;
            if (wait > Duration.zero) {
              if (wait.inMilliseconds > 16) deferSample(wait);
              break;
            }
            _typed++;
          }
          if (_typed == letters.length) deferSample(end - elapsed);
          if (before == _typed) return;
        }
        if (text.cursor && elapsed >= end && elapsed < end + cursorSpan) {
          const blink = Duration(milliseconds: 300);
          final phase = (elapsed - end).inMicroseconds ~/ blink.inMicroseconds;
          deferSample(end + blink * (phase + 1) - elapsed);
          if (previous >= end &&
              (previous - end).inMicroseconds ~/ blink.inMicroseconds ==
                  phase) {
            return;
          }
        }
        if (elapsed < (text.cursor ? end + cursorSpan : end)) {
          clock.value = elapsed;
          return;
        }
    }
    stopSampling();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.content;
    final reduced =
        widget.theme.reducedMotion || MediaQuery.disableAnimationsOf(context);
    final enabled = w.animated && !reduced;
    final Duration? end = switch (w) {
      a.MinimalismDatum() => draw,
      a.MinimalismReveal() => w.start + w.span,
      a.MinimalismText() =>
        (w.delay.isNegative ? Duration.zero : w.delay) +
            w.duration +
            (w.cursor ? cursorSpan : Duration.zero),
      a.MinimalismOrbit() => null,
    };
    if (end != null && (!enabled || elapsed >= end)) finished = true;
    moving = enabled && !finished;
    switch (w) {
      case a.MinimalismDatum():
        return watchVisibility(_datum(w));
      case a.MinimalismText():
        // The stylesheet leaves a transparent cursor in the line after its
        // last blink. Removing its width can pull the next specimen up a row.
        if (finished && !(enabled && w.cursor)) {
          return watchVisibility(Text(w.text));
        }
        // The final line determines wrapping and height once. A tightly sized
        // layout boundary keeps decoding and cursor changes in this paragraph.
        return watchVisibility(
          Stack(
            fit: StackFit.passthrough,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: finished
                    ? Text(w.text)
                    : LayoutBuilder(
                        builder: (_, _) => ValueListenableBuilder(
                          valueListenable: clock,
                          builder: (_, _, _) => _text(w),
                        ),
                      ),
              ),
              IgnorePointer(
                child: Opacity(
                  opacity: 0,
                  child: Text(w.cursor ? '${w.text}_' : w.text),
                ),
              ),
            ],
          ),
        );
      case a.MinimalismReveal():
        if (w.duration <= Duration.zero || focused) finished = true;
        moving = enabled && !finished;
        final progress = finished
            ? const AlwaysStoppedAnimation<double>(1)
            : Animation<double>.fromValueListenable(reveal);
        return watchVisibility(
          Focus(
            canRequestFocus: false,
            onFocusChange: (value) => setState(() => focused = value),
            child: _RevealSlide(
              progress,
              child: FadeTransition(
                opacity: progress,
                alwaysIncludeSemantics: true,
                child: widget.render(w.child),
              ),
            ),
          ),
        );
      case a.MinimalismOrbit():
        moving = enabled && w.duration > Duration.zero && !focused && !hovered;
        return watchVisibility(
          MouseRegion(
            onEnter: (_) => setState(() => hovered = true),
            onExit: (_) {
              if (mounted) setState(() => hovered = false);
            },
            child: Focus(
              canRequestFocus: false,
              onFocusChange: (value) => setState(() => focused = value),
              child: _orbit(w),
            ),
          ),
        );
    }
  }

  Widget _datum(a.MinimalismDatum line) {
    final colors = widget.theme.colors;
    final mark = ExcludeSemantics(
      child: Text('+', style: TextStyle(color: Color(colors.ink))),
    );
    return DefaultTextStyle(
      style: TextStyle(
        fontFamily: widget.theme.fonts?.mono ?? 'monospace',
        fontSize: 10,
        height: 1.6,
        letterSpacing: .8,
        color: Color(colors.muted),
      ),
      child: Row(
        spacing: 10,
        children: [
          mark,
          Flexible(
            flex: 3,
            child: Text(line.label.toUpperCase(), semanticsLabel: line.label),
          ),
          Expanded(
            child: RepaintBoundary(
              child: CustomPaint(
                size: const Size(0, 1),
                painter: _DatumRule(
                  finished ? null : clock,
                  Color(colors.roles?.border ?? colors.muted),
                  Directionality.of(context),
                ),
              ),
            ),
          ),
          if (line.value != null)
            Flexible(
              flex: 3,
              child: Text(line.value!, textAlign: TextAlign.end),
            ),
          mark,
        ],
      ),
    );
  }

  Widget _text(a.MinimalismText text) {
    final cursorTime =
        elapsed -
        (text.delay.isNegative ? Duration.zero : text.delay) -
        text.duration;
    final cursorVisible =
        cursorTime >= Duration.zero && cursorTime.inMilliseconds % 600 < 300;
    final ink = Color(text.style?.color?.value ?? widget.theme.colors.ink);
    InlineSpan letter(a.MinimalismLetter unit) {
      final fraction =
          (elapsed - unit.start).inMicroseconds / unit.duration.inMicroseconds;
      if (fraction >= 1) return TextSpan(text: unit.text);
      final decode = text.motion == a.MinimalismTextMotion.decode;
      final alpha = decode && fraction > .6
          ? Curves.easeOut.transform((fraction - .6) / .4)
          : 0.0;
      final original = TextSpan(
        text: unit.text,
        style: TextStyle(color: ink.withValues(alpha: alpha)),
      );
      if (!decode ||
          fraction < .12 ||
          fraction >= .66 ||
          unit.text.trim().isEmpty) {
        return original;
      }
      return WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Stack(
          children: [
            Text.rich(original),
            Positioned.fill(
              child: Text(
                unit.glyph(
                  fraction < .3
                      ? 0
                      : fraction < .48
                      ? 1
                      : 2,
                ),
                style: TextStyle(
                  fontFamily: 'monospace',
                  color: ink.withValues(alpha: fraction < .48 ? .55 : .45),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Text.rich(
      TextSpan(
        children: [
          // Once typing ends only the cursor changes. Shape the completed
          // label as one run instead of rebuilding each grapheme per blink.
          if (cursorTime >= Duration.zero)
            TextSpan(text: text.text)
          else
            ...letters.map(letter),
          if (text.cursor)
            TextSpan(
              text: '_',
              style: TextStyle(
                color: ink.withValues(alpha: cursorVisible ? .75 : 0),
              ),
            ),
        ],
      ),
      semanticsLabel: text.text,
    );
  }

  Widget _orbit(a.MinimalismOrbit orbit) {
    const mark = ExcludeSemantics(child: Text('+'));
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (final side in [.64, .42, .2])
            FractionallySizedBox(
              widthFactor: side,
              heightFactor: side,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Color(widget.theme.colors.ink).withValues(alpha: .2),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [mark, mark],
                ),
              ),
            ),
          const Center(child: mark),
          Flow.unwrapped(
            clipBehavior: Clip.none,
            delegate: _Tracks(orbit, clock),
            children: [
              for (var i = 0; i < orbit.count; i++)
                RepaintBoundary(
                  key: orbit.children.isEmpty || orbit.children[i].key == null
                      ? null
                      : ValueKey(orbit.children[i].key),
                  child: orbit.children.isEmpty
                      ? mark
                      : widget.render(orbit.children[i]),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// Keep both the opacity layer and its translation on the paint path.
// RenderTransform also translates pointer coordinates for interactive children.
class _RevealSlide extends SingleChildRenderObjectWidget {
  final Animation<double> progress;
  const _RevealSlide(this.progress, {required super.child});

  @override
  _SlideTransform createRenderObject(BuildContext context) =>
      _SlideTransform(progress);

  @override
  void updateRenderObject(BuildContext context, _SlideTransform box) {
    box.progress = progress;
  }
}

class _SlideTransform extends RenderTransform {
  Animation<double> _progress;
  _SlideTransform(this._progress) : super(transform: Matrix4.identity()) {
    _progress.addListener(_move);
    _move();
  }

  set progress(Animation<double> value) {
    if (_progress == value) return;
    _progress.removeListener(_move);
    _progress = value..addListener(_move);
    _move();
  }

  void _move() {
    transform = Matrix4.translationValues(0, 12 * (1 - _progress.value), 0);
  }

  @override
  void dispose() {
    _progress.removeListener(_move);
    super.dispose();
  }
}

// A builder here invalidates the surrounding LayoutBuilder and relays out
// the entire article on every tick. Only the one-pixel rule needs to change.
class _DatumRule extends CustomPainter {
  final ValueNotifier<Duration>? clock;
  final Color color;
  final TextDirection direction;
  _DatumRule(this.clock, this.color, this.direction) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    final time = clock?.value ?? _MinimalismState.draw;
    final progress = Curves.easeOut.transform(
      (time.inMicroseconds / _MinimalismState.draw.inMicroseconds).clamp(
        0.0,
        1.0,
      ),
    );
    final width = size.width * progress;
    final left = direction == TextDirection.rtl ? size.width - width : 0.0;
    canvas.drawRect(
      Rect.fromLTWH(left, 0, width, size.height),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_DatumRule old) =>
      old.clock != clock || old.color != color || old.direction != direction;
}

/// Translate the retained child layers so glyphs stay upright. Flow applies
/// the same transform to hit tests and keeps layout independent of the clock.
class _Tracks extends FlowDelegate {
  final a.MinimalismOrbit orbit;
  final ValueNotifier<Duration> clock;
  _Tracks(this.orbit, this.clock) : super(repaint: clock);

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: math.min(160, constraints.maxWidth * .28),
        maxHeight: constraints.maxHeight * .35,
      );

  @override
  void paintChildren(FlowPaintingContext context) {
    final size = context.size;
    final elapsed = clock.value.inMicroseconds;
    for (var i = 0; i < context.childCount; i++) {
      final child = context.getChildSize(i)!;
      final angle =
          orbit.phase(i) * math.pi / 180 +
          2 * math.pi * elapsed / orbit.period(i).inMicroseconds;
      final radius = size.width * (.5 - orbit.inset(i) / 100);
      context.paintChild(
        i,
        transform: Matrix4.translationValues(
          (size.width - child.width) / 2 + math.sin(angle) * radius,
          (size.height - child.height) / 2 - math.cos(angle) * radius,
          0,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(_Tracks old) =>
      clock != old.clock ||
      orbit.duration != old.orbit.duration ||
      orbit.count != old.orbit.count;
}
