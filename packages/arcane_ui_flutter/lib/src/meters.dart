import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui_flutter/src/visible_animation.dart';
import 'package:flutter/material.dart';

Border _bevel(MeterFace f, {bool inner = false}) {
  final top = BorderSide(color: Color(inner ? 0xff000000 : f.low)),
      bottom = BorderSide(color: Color(inner ? f.mid : f.high));
  return Border(top: top, left: top, right: bottom, bottom: bottom);
}

List<BoxShadow>? _shadow(MeterFace f, {bool hover = false}) {
  if (f.brutal) {
    final size = f.shadow + (hover ? 1 : 0);
    return [BoxShadow(color: Color(f.edge), offset: Offset(size, size))];
  }
  return null;
}

TextStyle _type(
  MeterFace f,
  double size,
  double height, {
  int? color,
  FontWeight weight = FontWeight.w400,
  double tracking = 0,
}) => TextStyle(
  fontFamily: f.font,
  fontSize: size,
  height: height,
  color: Color(color ?? f.p.foreground),
  fontWeight: weight,
  letterSpacing: tracking,
);

// Match the stylesheet's one-pixel outline with a two-pixel clear gap.
// Draw outside the track so the fill and thumb retain their full travel.
class _TrackOutline extends CustomPainter {
  final Color color;
  const _TrackOutline(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      (Offset.zero & size).inflate(2.5),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_TrackOutline old) => color != old.color;
}

Widget _outline(MeterFace f, Widget track) => f.minimal
    ? CustomPaint(painter: _TrackOutline(Color(f.p.border)), child: track)
    : track;

Widget meterBar(MeterBar bar) {
  final f = bar.face;
  Widget surface;
  if (f.ascii) {
    surface = Text(
      '${MeterFace.blocks(bar.value)}${bar.showValue ? ' ${bar.percentage}' : ''}',
      style: _type(f, 16, 1.6, color: f.ink),
    );
  } else if (f.neon && bar.showValue) {
    surface = Container(
      decoration: BoxDecoration(
        color: Color(f.ink),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(bar.percentage, style: _type(f, 16, 1.6)),
    );
  } else {
    surface = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _outline(
          f,
          Container(
            height: f.barHeight,
            clipBehavior: Clip.hardEdge,
            padding: f.classic ? const EdgeInsets.all(1) : null,
            decoration: BoxDecoration(
              color: Color(f.barTrack),
              borderRadius: f.barRadius > 0
                  ? BorderRadius.circular(f.barRadius)
                  : null,
              boxShadow: _shadow(f),
              border: f.classic
                  ? _bevel(f)
                  : f.bold
                  ? Border.all(color: Color(f.edge), width: f.barStroke)
                  : null,
            ),
            child: Align(
              alignment: Alignment.topLeft,
              child: FractionallySizedBox(
                widthFactor: bar.value,
                child: SizedBox(
                  height: f.classic ? 11.2 : double.infinity,
                  child: CustomPaint(painter: _BarFill(f)),
                ),
              ),
            ),
          ),
        ),
        if (bar.showValue && (f.classic || f.bold))
          Padding(
            padding: f.classic
                ? const EdgeInsets.fromLTRB(2, 1, 2, 0)
                : const EdgeInsets.only(top: 8),
            child: Text(
              bar.percentage,
              textAlign: TextAlign.right,
              style: _type(
                f,
                12,
                f.classic ? 1.2 : f.line,
                tracking: f.bold ? 0.48 : 0,
                weight: f.bold ? FontWeight.w800 : FontWeight.w400,
              ),
            ),
          ),
      ],
    );
    if (f.classic) {
      surface = Container(
        padding: const EdgeInsets.all(1),
        decoration: BoxDecoration(color: Color(f.p.card), border: _bevel(f)),
        child: surface,
      );
    }
  }
  return Semantics(
    label: bar.label,
    value: bar.percentage,
    excludeSemantics: true,
    child: surface,
  );
}

class _BarFill extends CustomPainter {
  final MeterFace f;
  const _BarFill(this.f);
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint()..color = Color(f.ink);
    final rect = Offset.zero & size;
    canvas.clipRect(rect);
    if (f.classic || f.minimal) {
      final step = f.classic ? 18.0 : 8.0;
      for (
        double x = f.classic ? 0 : size.width - step;
        x < size.width && x > -step;
        x += f.classic ? step : -step
      ) {
        canvas.drawRect(Rect.fromLTWH(x, 0, step - 2, size.height), paint);
      }
    } else if (f.shadcn) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(f.barRadius)),
        paint,
      );
    } else {
      canvas.drawRect(rect, paint);
      if (f.brutal) {
        canvas.drawRect(
          Rect.fromLTWH(size.width - 3, 0, 3, size.height),
          paint..color = Color(f.edge),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BarFill old) => f != old.f;
}

Widget meterCircle(a.ArcaneCircularProgress w, MeterFace f) {
  final diameter = f.ringSize(w);
  final percent = Text(
    w.percentage,
    style: _type(
      f,
      f.percentSize,
      f.percentHeight,
      weight: f.bold
          ? FontWeight.w900
          : f.neon
          ? FontWeight.w400
          : FontWeight.w700,
      color: f.classic ? f.ink : null,
      tracking: f.brutal ? 0.28 : 0,
    ),
  );
  final label = Text(
    f.brutal ? (w.label ?? '').toUpperCase() : w.label ?? '',
    style: _type(
      f,
      f.labelSize,
      f.labelHeight,
      weight: f.bold || f.classic ? FontWeight.w700 : FontWeight.w400,
      color: f.simple ? f.p.mutedForeground : null,
      tracking: f.brutal ? 0.6 : 0,
    ),
  );
  final text = Column(
    mainAxisSize: MainAxisSize.min,
    spacing: f.bold ? 2 : 0,
    children: [
      if (w.showPercentage) percent,
      if (w.label != null && !f.minimal) label,
    ],
  );
  Widget face;
  if (f.ascii) {
    face = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '○◔◑◕●'[(4 * w.amount).round()],
            style: _type(f, 32, 1.6, color: f.ink),
          ),
          TextSpan(
            text:
                '${w.showPercentage ? ' ${w.percentage}' : ''}${w.label == null ? '' : ' ${w.label}'}',
          ),
        ],
      ),
      style: _type(f, 16, 1.6, color: f.ink),
    );
  } else if (f.neon) {
    face = text;
  } else {
    face = Container(
      width: diameter,
      height: diameter,
      alignment: Alignment.center,
      decoration: f.classic
          ? BoxDecoration(color: Color(f.p.input), border: _bevel(f))
          : null,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (f.classic)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(border: _bevel(f, inner: true)),
              ),
            ),
          SizedBox.square(
            dimension: f.classic ? 46.4 : diameter,
            child: CircularProgressIndicator(
              value: w.amount,
              strokeAlign: -1,
              strokeCap: StrokeCap.butt,
              strokeWidth: f.ringStroke(w),
              backgroundColor: Color(f.classic ? f.p.card : f.p.muted),
              color: Color(f.ink),
            ),
          ),
          FittedBox(fit: BoxFit.scaleDown, child: text),
        ],
      ),
    );
    if (f.minimal && w.label != null) {
      face = Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [face, label],
      );
    }
  }
  return Semantics(
    label: w.label ?? 'Progress',
    value: w.percentage,
    excludeSemantics: true,
    child: face,
  );
}

class MeterSpinner extends StatefulWidget {
  final MeterFace face;
  final String label;
  final bool paused;
  const MeterSpinner(this.face, this.label, this.paused, {super.key});
  @override
  State<MeterSpinner> createState() => _SpinnerState();
}

class _SpinnerState extends State<MeterSpinner>
    with SingleTickerProviderStateMixin, VisibleAnimation<MeterSpinner> {
  final angle = ValueNotifier<double>(0);
  int elapsedUs = 0;
  int frame = 0;

  @override
  void didUpdateWidget(MeterSpinner old) {
    super.didUpdateWidget(old);
    if (old.paused != widget.paused ||
        old.face.interval != widget.face.interval) {
      elapsedUs = frame = 0;
      angle.value = 0;
      last = null;
      resumeSampling();
    }
  }

  @override
  void onTick(Duration now) {
    if (!moving) return;
    final f = widget.face;
    final period = f.interval * Duration.microsecondsPerMillisecond;
    elapsedUs = (elapsedUs + (now - (last ?? now)).inMicroseconds) % period;
    last = now;
    if (!f.classic && !f.ascii && !f.minimal) {
      // An arc only changes its rotation. No widget layout is needed.
      angle.value = 2 * math.pi * elapsedUs / period;
      return;
    }
    // A glyph or hourglass frame stays unchanged between discrete steps.
    final index = f.classic
        ? hourglassEnds.indexWhere((end) => elapsedUs < end * 1000)
        : elapsedUs * f.glyphs.length ~/ period;
    final next = f.classic
        ? hourglassEnds[index] * 1000
        : (index + 1) * period ~/ f.glyphs.length;
    deferSample(Duration(microseconds: next - elapsedUs));
    if (index != frame) setState(() => frame = index);
  }

  @override
  void dispose() {
    angle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    moving = !widget.paused;
    return watchVisibility(
      Semantics(
        label: widget.label,
        excludeSemantics: true,
        liveRegion: true,
        child: _indicator(widget.face),
      ),
    );
  }

  Widget _indicator(MeterFace f) {
    if (f.classic) {
      return SizedBox.square(
        dimension: 26,
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.centerLeft,
            minWidth: 390,
            maxWidth: 390,
            child: Transform.translate(
              offset: Offset(-26.0 * frame, 0),
              child: Image.memory(
                hourglassStripFor(MediaQuery.devicePixelRatioOf(context)),
                gaplessPlayback: true,
                width: 390,
                height: 26,
                filterQuality: FilterQuality.none,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      );
    }
    if (f.ascii || f.minimal) {
      return SizedBox(
        width: f.ascii ? 9.64 : 24,
        height: f.ascii ? 25.6 : 24,
        child: Center(
          child: Text(
            f.glyphs[frame],
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontFamily: f.ascii ? 'ArcaneMono' : 'Hack',
              fontWeight: f.ascii ? FontWeight.w400 : FontWeight.w600,
              fontSize: 16,
              height: 1,
              color: Color(f.p.foreground),
            ),
          ),
        ),
      );
    }
    return CustomPaint(
      size: const Size.square(24),
      painter: _SpinnerArc(f, angle),
    );
  }
}

class _SpinnerArc extends CustomPainter {
  final MeterFace f;
  final ValueNotifier<double> angle;
  _SpinnerArc(this.f, this.angle) : super(repaint: angle);
  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(f.spinnerStroke / 2);
    final paint = Paint()
      ..color = Color(f.spinnerBase)
      ..style = PaintingStyle.stroke
      ..strokeWidth = f.spinnerStroke;
    final start = angle.value - math.pi * (f.shadcn ? .75 : .25);
    canvas.drawArc(rect, start + math.pi / 2, math.pi * 1.5, false, paint);
    if (!f.neon) {
      canvas.drawArc(
        rect,
        start,
        math.pi / 2,
        false,
        paint..color = Color(f.ink),
      );
    }
  }

  @override
  bool shouldRepaint(_SpinnerArc old) => old.f != f || old.angle != angle;
}

/// Flutter's slider owns gestures, assistive actions and key handling. The
/// overlay follows the controlled value, including rejected and snapped edits.
class MeterSlider extends StatefulWidget {
  final MeterFace face;
  final Slider control;
  const MeterSlider(this.face, this.control, {super.key});
  @override
  State<MeterSlider> createState() => _MeterSliderState();
}

class _MeterSliderState extends State<MeterSlider> {
  bool focus = false, hover = false;
  @override
  Widget build(BuildContext context) {
    final f = widget.face, s = widget.control;
    final fraction = (s.value - s.min) / (s.max - s.min);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final enabled = s.onChanged != null;
    return Focus(
      canRequestFocus: false,
      onFocusChange: (v) => setState(() => focus = v),
      child: MouseRegion(
        onExit: (_) => setState(() => hover = false),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: f.sliderInset),
          child: SizedBox(
            height: f.sliderHeight,
            child: LayoutBuilder(
              builder: (context, b) {
                final x = b.maxWidth * (rtl ? 1 - fraction : fraction);
                final raised = enabled && hover;
                final ratio = FractionallySizedBox(
                  widthFactor: fraction,
                  heightFactor: 1,
                  alignment: AlignmentDirectional.centerStart,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(f.sliderFill),
                      border: f.brutal && fraction > 0
                          ? BorderDirectional(
                              end: BorderSide(width: 2, color: Color(f.edge)),
                            )
                          : null,
                    ),
                  ),
                );
                final track = Container(
                  height: f.trackHeight,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Color(f.sliderTrack),
                    borderRadius: f.shadcn || f.neon
                        ? BorderRadius.circular(12)
                        : null,
                    border: f.classic
                        ? _bevel(f)
                        : f.bold
                        ? Border.all(
                            color: Color(f.sliderFrame),
                            width: f.trackStroke,
                          )
                        : null,
                    boxShadow: _shadow(f),
                  ),
                  clipBehavior: Clip.hardEdge,
                  child: f.classic
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            border: _bevel(f, inner: true),
                          ),
                        )
                      : ratio,
                );
                final Widget thumb = f.ascii
                    ? ColoredBox(
                        color: Color(f.p.background),
                        child: Text(
                          raised ? '<◆>' : '[◆]',
                          style: _type(
                            f,
                            16,
                            1.6,
                            color: raised
                                ? f.p.success
                                : f.p.secondaryForeground,
                          ),
                          textScaler: TextScaler.noScaling,
                        ),
                      )
                    : f.classic
                    ? CustomPaint(painter: _ClassicThumb(f))
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(f.thumbFill),
                          shape: f.neon || f.shadcn
                              ? BoxShape.circle
                              : BoxShape.rectangle,
                          border: f.thumbStroke > 0
                              ? Border.all(
                                  color: Color(f.sliderFrame),
                                  width: f.thumbStroke,
                                )
                              : null,
                          boxShadow: f.shadcn
                              ? [
                                  const BoxShadow(
                                    color: Color(0x1a000000),
                                    blurRadius: 3,
                                    offset: Offset(0, 1),
                                  ),
                                  const BoxShadow(
                                    color: Color(0x0f000000),
                                    blurRadius: 2,
                                    offset: Offset(0, 1),
                                  ),
                                  if (focus || raised)
                                    BoxShadow(
                                      color: Color(f.focus).withAlpha(128),
                                      spreadRadius: focus ? 3 : 4,
                                    ),
                                ]
                              : _shadow(f, hover: raised),
                        ),
                      );
                final outline =
                    f.focusInset +
                    (f.brutal
                        ? 3
                        : f.classic
                        ? 1
                        : 2);
                final wide = f.ascii ? 29.0 : f.thumbWidth;
                return Listener(
                  onPointerHover: (event) {
                    final over = (event.localPosition.dx - x).abs() < wide / 2;
                    if (hover != over) setState(() => hover = over);
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: Opacity(
                          opacity: 0,
                          alwaysIncludeSemantics: true,
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              padding: EdgeInsets.zero,
                              thumbShape: SliderComponentShape.noThumb,
                              overlayShape: SliderComponentShape.noOverlay,
                            ),
                            child: s,
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: ExcludeSemantics(
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: enabled ? 1 : .5,
                              child: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: [
                                  if (f.ascii)
                                    CustomPaint(
                                      size: Size(b.maxWidth, 16),
                                      painter: _AsciiTrack(f, x, rtl),
                                    )
                                  else
                                    _outline(f, track),
                                  Positioned(
                                    left: x - wide / 2,
                                    top:
                                        (f.sliderHeight -
                                                (f.ascii
                                                    ? 25.6
                                                    : f.thumbHeight)) /
                                            2 -
                                        (raised && f.brutal ? 1 : 0),
                                    width: wide,
                                    height: f.ascii ? 25.6 : f.thumbHeight,
                                    child: thumb,
                                  ),
                                  if (focus && !f.shadcn)
                                    Positioned(
                                      left: x - f.thumbWidth / 2 - outline,
                                      top:
                                          (f.sliderHeight - f.thumbHeight) / 2 -
                                          outline,
                                      width: f.thumbWidth + outline * 2,
                                      height: f.thumbHeight + outline * 2,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          shape: f.neon
                                              ? BoxShape.circle
                                              : BoxShape.rectangle,
                                          border: Border.all(
                                            color: Color(f.focus),
                                            width: f.brutal
                                                ? 3
                                                : f.classic
                                                ? 1
                                                : 2,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ClassicThumb extends CustomPainter {
  final MeterFace f;
  const _ClassicThumb(this.f);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    void rect(double x, double y, double w, double h, int color) {
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), p..color = Color(color));
    }

    rect(0, 0, 11, 16, 0xff000000);
    rect(0, 0, 10, 16, f.high);
    rect(1, 1, 9, 15, f.low);
    rect(1, 1, 8, 15, f.mid);
    rect(2, 2, 7, 14, f.p.card);
    for (double row = 1; row <= 5; row++) {
      rect(row, 15 + row, 11 - row * 2, 1, 0xff000000);
      if (row < 5) {
        rect(row, 15 + row, 10 - row * 2, 1, f.low);
        rect(row, 15 + row, 1, 1, f.high);
      }
      if (row < 4) {
        rect(row + 1, 15 + row, 1, 1, f.mid);
        rect(row + 2, 15 + row, 7 - row * 2, 1, f.p.card);
      }
    }
  }

  @override
  bool shouldRepaint(_ClassicThumb old) => f != old.f;
}

class _AsciiTrack extends CustomPainter {
  final MeterFace f;
  final double x;
  final bool rtl;
  const _AsciiTrack(this.f, this.x, this.rtl);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Color(f.asciiRule);
    for (double i = 0; i < size.width; i += 3.21) {
      canvas.drawRect(Rect.fromLTWH(i, 7, 2, 1), p);
    }
    canvas.clipRect(Rect.fromLTRB(rtl ? x : 0, 0, rtl ? size.width : x, 16));
    canvas.drawColor(Color(f.p.background), BlendMode.srcOver);
    p.color = Color(f.ink);
    for (double i = 2.5; i < size.width; i += 9.64) {
      canvas.drawRect(Rect.fromLTWH(i, 4, 4.64, 10), p);
    }
  }

  @override
  bool shouldRepaint(_AsciiTrack old) =>
      f != old.f || x != old.x || rtl != old.rtl;
}
