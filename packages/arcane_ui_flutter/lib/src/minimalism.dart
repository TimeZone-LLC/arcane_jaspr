import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/visible_animation.dart';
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
  Duration elapsed = Duration.zero;
  bool focused = false, hovered = false, finished = false;
  late List<a.MinimalismLetter> letters;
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
        letters = text.letters;
        elapsed = Duration.zero;
        last = null;
        finished = false;
      }
    }
  }

  @override
  void onTick(Duration now) {
    final delta = now - (last ?? now);
    last = now;
    if (moving && delta > Duration.zero) setState(() => elapsed += delta);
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
        return watchVisibility(_text(w));
      case a.MinimalismReveal():
        if (w.duration <= Duration.zero || focused) finished = true;
        moving = enabled && !finished;
        final progress = finished
            ? 1.0
            : const Cubic(.22, 1, .36, 1).transform(
                ((elapsed - w.start).inMicroseconds / w.span.inMicroseconds)
                    .clamp(0.0, 1.0),
              );
        return watchVisibility(
          Focus(
            canRequestFocus: false,
            onFocusChange: (value) => setState(() => focused = value),
            child: Transform.translate(
              offset: Offset(0, 12 * (1 - progress)),
              child: Opacity(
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
    final progress = finished
        ? 1.0
        : Curves.easeOut.transform(
            elapsed.inMicroseconds / draw.inMicroseconds,
          );
    return DefaultTextStyle(
      style: TextStyle(
        fontFamily: 'monospace',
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
            child: Transform.scale(
              scaleX: progress,
              alignment: AlignmentDirectional.centerStart,
              child: Container(height: 1, color: Color(colors.muted)),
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
    if (finished) return Text(text.text);
    final cursorTime =
        elapsed -
        (text.delay.isNegative ? Duration.zero : text.delay) -
        text.duration;
    final cursorVisible =
        cursorTime >= Duration.zero && cursorTime.inMilliseconds % 600 < 300;
    final ink = Color(widget.theme.colors.ink);
    InlineSpan letter(a.MinimalismLetter unit) {
      final fraction =
          (elapsed - unit.start).inMicroseconds / unit.duration.inMicroseconds;
      if (fraction >= 1) return TextSpan(text: unit.text);
      final decode = text.motion == a.MinimalismTextMotion.decode;
      final alpha = decode ? ((fraction - .6) / .4).clamp(0.0, 1.0) : 0.0;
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
          CustomMultiChildLayout(
            delegate: _Tracks(orbit, elapsed),
            children: [
              for (var i = 0; i < orbit.count; i++)
                LayoutId(
                  id: i,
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

/// Position instead of rotating the children so focus, hit testing and glyphs
/// stay upright at every phase.
class _Tracks extends MultiChildLayoutDelegate {
  final a.MinimalismOrbit orbit;
  final Duration elapsed;
  _Tracks(this.orbit, this.elapsed);

  @override
  void performLayout(Size size) {
    for (var i = 0; i < orbit.count; i++) {
      final child = layoutChild(
        i,
        BoxConstraints(
          maxWidth: math.min(160, size.width * .28),
          maxHeight: size.height * .35,
        ),
      );
      final angle =
          orbit.phase(i) * math.pi / 180 +
          2 * math.pi * elapsed.inMicroseconds / orbit.period(i).inMicroseconds;
      final radius = size.width * (.5 - orbit.inset(i) / 100);
      positionChild(
        i,
        size.center(Offset.zero) +
            Offset(math.sin(angle), -math.cos(angle)) * radius -
            child.center(Offset.zero),
      );
    }
  }

  @override
  bool shouldRelayout(_Tracks old) =>
      elapsed != old.elapsed ||
      orbit.duration != old.orbit.duration ||
      orbit.count != old.orbit.count;
}
