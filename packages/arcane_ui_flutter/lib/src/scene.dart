import 'dart:collection';
import 'dart:developer' show Timeline;
import 'dart:io' show Platform;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/visible_animation.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

const _artFallback = ['Hack', 'SFMono-Regular', 'Consolas', 'monospace'];

class NativeScene extends StatefulWidget {
  final a.AsciiField config;
  final a.AsciiMotionSettings motion;
  final Widget? child;
  const NativeScene(this.config, this.motion, {this.child, super.key});
  @override
  State<NativeScene> createState() => _Scene();
}

class _Scene extends State<NativeScene>
    with SingleTickerProviderStateMixin, VisibleAnimation<NativeScene> {
  final _frame = ValueNotifier<double>(0);
  final _cache = _GlyphCache();

  final pointer = ValueNotifier<Offset?>(null);
  @override
  void didUpdateWidget(NativeScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config.controller != widget.config.controller) {
      oldWidget.config.controller?.detach(_cache.grid);
    }
  }

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_timings);
  }

  void _timings(List<FrameTiming> frames) {
    if (!mounted || !tickerActive || !moving) return;
    final refreshRate = View.of(context).display.refreshRate;
    for (final frame in frames) {
      if (frame.frameNumber < firstFrame) continue;
      _cache.sampling.observe(frame, refreshRate: refreshRate);
    }
  }

  bool get animated =>
      widget.config.density > 0 &&
      widget.config.speed > 0 &&
      widget.motion.enabled &&
      !MediaQuery.disableAnimationsOf(context);
  @override
  void onTick(Duration now) {
    if (!moving) return;
    final elapsed = now - (last ?? Duration.zero);
    // The observatory and illustration grids sample at 20 Hz even on a
    // fast display. Pointer events repaint directly between samples.
    final fitted = widget.config.usesFittedGrid;
    if (fitted || _cache.sampling.compact) {
      deferSample(
        _cache.sampling.delay(
          View.of(context).display.refreshRate,
          now,
          resumed: last == null,
          fitted: fitted,
          frameAgeUs:
              Timeline.now -
              SchedulerBinding
                  .instance
                  .currentSystemFrameTimeStamp
                  .inMicroseconds,
        ),
      );
    }
    last = now;
    if (!mounted) return;
    // A 20 Hz sample can easily arrive one or two refreshes late. Use
    // the actual visible time, bounding only long stalls and suspend jumps.
    final delta = elapsed.inMicroseconds.clamp(0, 100000) / 1000;
    _cache.deltaMs += delta;
    _frame.value += delta / 100 * widget.config.speed * widget.motion.intensity;
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_timings);
    widget.config.controller?.detach(_cache.grid);
    pointer.dispose();
    _frame.dispose();
    _cache.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    moving = animated;
    if (!moving) _cache.sampling.reset();
    _cache.setPixelRatio(MediaQuery.devicePixelRatioOf(context));
    final config = widget.config;
    final scroll = Scrollable.maybeOf(context)?.position.isScrollingNotifier;
    // Zero speed stops the clock but still permits direct manipulation.
    final interactive =
        config.density > 0 &&
        config.strength > 0 &&
        (config.child == null ||
            (widget.motion.enabled &&
                !MediaQuery.disableAnimationsOf(context)));
    final scene = Semantics(
      label: config.label,
      excludeSemantics: true,
      child: watchVisibility(
        CustomPaint(
          willChange: moving,
          size: Size(double.infinity, config.height),
          painter: _Painter(
            config,
            widget.motion,
            _frame,
            pointer,
            _cache,
            moving,
            interactive,
          ),
        ),
      ),
    );
    // Observe raw events above both layers so controls keep their gestures
    // and semantics while the backdrop repaints independently.
    return MouseRegion(
      onHover: (e) => pointer.value = e.localPosition,
      onExit: (_) => pointer.value = null,
      child: Listener(
        onPointerDown: (e) => pointer.value = e.localPosition,
        onPointerCancel: (_) => pointer.value = null,
        // Flutter still sends moves after the enclosing scroll view wins.
        // Clear the brush once, then let the scene paint on its own clock.
        onPointerMove: (e) {
          final scrolling =
              e.kind == ui.PointerDeviceKind.touch && scroll?.value == true;
          // Pointer capture can deliver drag moves even after onExit.
          pointer.value = scrolling || !context.size!.contains(e.localPosition)
              ? null
              : e.localPosition;
        },
        onPointerUp: (e) {
          if (e.kind != ui.PointerDeviceKind.mouse) pointer.value = null;
        },
        child: widget.child == null
            ? scene
            : Stack(
                children: [
                  scene,
                  Positioned.fill(child: Center(child: widget.child)),
                ],
              ),
      ),
    );
  }
}

/// Pipeline latency can exceed one refresh interval even if build and raster
/// both run quickly. Lower grid density before slowing the animation clock.
class SceneSampling extends a.AsciiSampling {
  final _misses = ListQueue<int>();
  int _sample = 0;
  int _headroom = 0;
  bool _lighter = false;
  int _overload = 0;
  bool _throttled = false;
  int _periodUs = 0;
  int _dueUs = 0;

  // Fitted scenes follow the original 50 ms clock. Other compact grids
  // target 30 Hz and fall back to 20 Hz when over budget.
  // Pointer input repaints independently and never waits for this timer.
  Duration delay(
    double refreshRate,
    Duration now, {
    required bool resumed,
    required int frameAgeUs,
    bool fitted = false,
  }) {
    final hz = refreshRate > 0 ? refreshRate : 60.0;
    final vsyncUs = 1000000 / hz;
    // At 90 Hz a 50 ms interval spans 4.5 refreshes. Keep the fractional
    // deadline so successive samples can alternate between four and five.
    final rate = _throttled ? 20 : 30;
    final frames = (hz / rate).round().clamp(1, 12);
    final periodUs = fitted ? 50000 : (frames * vsyncUs).round();
    if (periodUs <= vsyncUs) return Duration.zero;
    final currentUs = now.inMicroseconds;
    // Anchor the next wakeup to the intended display frame. Restarting a
    // full timer after every delayed callback compounds missed refreshes.
    // Skip missed periods and never issue a burst of catch-up frames.
    if (resumed || _periodUs != periodUs || currentUs - _dueUs >= periodUs) {
      _dueUs = currentUs;
      _periodUs = periodUs;
    }
    _dueUs += periodUs;
    final waitUs = _dueUs - currentUs - (vsyncUs / 2).round();
    // The ticker is stamped at vsync, but Timer starts when Dart actually
    // receives the callback. A 12 ms dispatch delay plus a 25 ms sleep would
    // miss the intended 33 ms frame. Use the engine's monotonic clock here,
    // ignoring unrelated epochs (synthetic frames) and suspend-sized gaps.
    final age = frameAgeUs > 0 && frameAgeUs < 1000000 ? frameAgeUs : 0;
    // A late sample can leave just one refresh before the next deadline.
    // Sleeping half the full sample period would miss that refresh again.
    final sleep = waitUs.clamp((vsyncUs / 2).round(), periodUs) - age;
    // A zero delay keeps the existing ticker alive for the next vsync.
    return sleep > 0 ? Duration(microseconds: sleep) : Duration.zero;
  }

  double get scale => compact ? 1.75 : (_lighter ? 1.5 : 1);

  void observe(FrameTiming frame, {required double refreshRate}) {
    // Keep the 60 Hz targets on slower or unknown displays. Faster displays
    // need the same proportion of their shorter frame for recovery headroom.
    final hz = refreshRate.isFinite && refreshRate > 60 ? refreshRate : 60.0;
    final budgetUs = (1000000 / hz).round();
    final budgetScale = 60 / hz;
    final raster = frame.rasterDuration.inMicroseconds;
    final build = frame.buildDuration.inMicroseconds;
    final span = frame.totalSpan.inMicroseconds;
    final fast =
        raster < 8000 * budgetScale &&
        build < 6000 * budgetScale &&
        span < 16000 * budgetScale;
    if (compact) {
      // This limit protects the 30 Hz sample cadence on every display.
      final overloaded = raster > 28000 || build > 28000 || span > 45000;
      _overload = (_overload + (overloaded ? 1 : -1)).clamp(0, 12);
      // Let the backlog clear before retrying 30 Hz. One marginal frame
      // should not switch cadence and reanchor the next wakeup.
      if (_overload >= 3) _throttled = true;
      if (_overload == 0) _throttled = false;
    }
    // Build and raster can overlap across frames. A long pipeline span
    // warrants a lighter grid, while either stage missing its deadline
    // or a backlog beyond two refreshes warrants slower sampling.
    record(
      slow: raster > budgetUs || build > budgetUs || span > 2 * budgetUs,
      fast: fast,
    );
    if (_lighter) {
      _headroom = fast ? _headroom + 1 : 0;
      if (_headroom >= 90) reset();
      return;
    }
    // Count misses across timing batches. Occasional spikes age out, while
    // four missed deadlines in the last 30 frames trigger a lighter grid.
    _sample++;
    while (_misses.isNotEmpty && _sample - _misses.first >= 30) {
      _misses.removeFirst();
    }
    if (span > budgetUs) _misses.addLast(_sample);
    _lighter = _misses.length >= 4;
  }

  @override
  void reset() {
    super.reset();
    _misses.clear();
    _sample = 0;
    _headroom = 0;
    _overload = 0;
    _throttled = false;
    _periodUs = 0;
    _lighter = false;
  }
}

/// Rasterize each distinct glyph in white once, then tint and position the
/// visible cells in a single draw. The grid is bounded to 160 by 56 cells.
class _GlyphCache {
  a.AsciiGrid? grid;
  a.AsciiTransition transition = a.AsciiTransition();
  final sampling = SceneSampling();
  double deltaMs = 0;
  // Store each source rectangle once. Copying its four floats into the
  // draw buffer avoids recomputing the same tile for every cell and tick.
  final _tiles = <int, Float32x4>{};
  int _cellWidth = 0, _cellHeight = 0;
  static const _stride = 32;
  final _codes = <int>[];
  int _nextBraille = 0x2801;

  bool _fixedBraille = false;

  // After the first frame confirms monospaced Braille, use the next
  // upload to finish the eight rows. Otherwise each newly encountered
  // dot pattern can trigger another full texture copy mid-animation.
  // Keep the smaller per-frame budget for individually shaped fallbacks.
  void _warmBraille(int previous) {
    final batch = _fixedBraille ? 255 : 24;
    while (_nextBraille <= 0x28ff && _tiles.length < previous + batch) {
      final code = _nextBraille++;
      _tiles[code] ??= _append(code);
    }
  }

  late Float32List _positions, _sources;
  late Float32x4List _rects;
  var _inks = Int32List(0);
  static final _software =
      Platform.isLinux &&
      Platform.environment['ARCANE_LINUX_RENDERER'] == 'software';
  final _paint = Paint();
  ui.Image? _atlas;
  double? _atlasScale;
  int _resolution = 1;
  final _glyph = _painter();
  late final double width = _glyph.width;
  late final double height = _glyph.height;

  Float32x4 _tile(int index) {
    final left = (index % _stride) * _cellWidth;
    final top = (index ~/ _stride) * _cellHeight;
    return Float32x4(
      left.toDouble(),
      top.toDouble(),
      (left + _cellWidth).toDouble(),
      (top + _cellHeight).toDouble(),
    );
  }

  Float32x4 _append(int code) {
    _codes.add(code);
    return _tile(_codes.length - 1);
  }

  static TextPainter _painter() => TextPainter(
    text: const TextSpan(text: 'M', style: _style),
    textDirection: TextDirection.ltr,
  )..layout();
  static const _style = TextStyle(
    fontSize: 12,
    // The scene face gives Braille, blocks and spaces the same advance.
    fontFamily: 'ArcaneMono',
    fontFamilyFallback: _artFallback,
    height: 1,
    color: Colors.white,
  );
  void setPixelRatio(double value) {
    final next = value.ceil().clamp(1, 4);
    if (_resolution == next) return;
    _resolution = next;
    _atlas?.dispose();
    _atlas = null;
  }

  void dispose() {
    _atlas?.dispose();
    _glyph.dispose();
  }

  a.AsciiPalette? _palette;
  final _colors = Int32List(a.AsciiGrid.inkCount);

  void draw(
    Canvas canvas,
    Size size,
    a.AsciiField config,
    double scale,
    double tick,
    double intensity,
    Offset? position, {
    required bool moving,
  }) {
    if (_palette != config.palette) {
      _palette = config.palette;
      for (var i = 0; i < _colors.length; i++) {
        _colors[i] = config.palette.ink(i);
      }
    }
    // Allocate for the actual viewport and reuse storage across frames.
    final cells = grid!.width * grid!.height;
    if (cells > _inks.length) {
      _positions = Float32List(4 * cells);
      _sources = Float32List(4 * cells);
      _rects = Float32x4List.view(_sources.buffer);
      _inks = Int32List(cells);
    }
    final previous = _tiles.length;
    // On software Linux, cache the glyphs at the active display size. At
    // 1x each texel then maps directly to a pixel, even in a lighter grid.
    final atlasScale = _software ? _resolution * scale : _resolution.toDouble();
    _paint.filterQuality = _software && _resolution == 1
        ? FilterQuality.none
        : FilterQuality.low;
    // Bilinear sampling needs one transparent texel on each side. Keep this
    // gutter in atlas pixels so high-density displays don't inflate it.
    const gutter = 1;
    final cellWidth = (width * atlasScale).ceil() + 2 * gutter;
    final cellHeight = (height * atlasScale).ceil() + 2 * gutter;
    if (_cellWidth != cellWidth || _cellHeight != cellHeight) {
      _cellWidth = cellWidth;
      _cellHeight = cellHeight;
      for (var i = 0; i < _codes.length; i++) {
        _tiles[_codes[i]] = _tile(i);
      }
    }
    final stepX = size.width / grid!.width;
    final stepY = size.height / grid!.height;
    final factor = scale / atlasScale;
    var count = 0;
    void drawCell(int x, int y, int code, int ink) {
      _rects[count] = _tiles[code] ??= _append(code);
      final index = count * 4;
      _positions[index] = factor;
      _positions[index + 2] = x * stepX - gutter * factor;
      _positions[index + 3] = y * stepY - gutter * factor;
      _inks[count++] = _colors[ink];
    }

    grid!.paintCells(
      config.effect,
      tick,
      drawCell,
      density: config.density,
      glyphs: config.glyphs,
      interaction: config.interaction,
      pointerStrength: config.strength * intensity,
      previous: transition.previous,
      progress: transition.progress,
      protectCenter: config.child != null,
      pointerX: position == null ? null : position.dx / size.width,
      pointerY: position == null ? null : position.dy / size.height,
    );
    if (count == 0) return;
    if (moving &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS) &&
        (config.effect == a.AsciiEffect.nebula ||
            config.effect == a.AsciiEffect.terrain) &&
        config.glyphs == a.AsciiGlyphs.original &&
        previous > 0 &&
        previous != _tiles.length) {
      _warmBraille(previous);
    }
    if (_atlas == null ||
        previous != _tiles.length ||
        _atlasScale != atlasScale) {
      final recorder = ui.PictureRecorder();
      final surface = Canvas(recorder);
      // Braille scenes discover new dot combinations for many frames.
      // Copy old texels 1:1 instead of shaping every known glyph again.
      final reuse = _atlas != null && _atlasScale == atlasScale;
      if (reuse) {
        surface.drawImage(
          _atlas!,
          Offset.zero,
          Paint()..filterQuality = FilterQuality.none,
        );
      }
      surface.scale(atlasScale);
      // A Braille row has a constant advance. Include the transparent
      // gutters in letter spacing so one layout can fill up to 32 tiles.
      final pitch = cellWidth / atlasScale;
      final spacing = pitch - width;
      final rowStyle = _style.copyWith(letterSpacing: spacing);
      var batch = true;
      for (var index = reuse ? previous : 0; index < _codes.length;) {
        final dx = ((index % _stride) * cellWidth + gutter) / atlasScale;
        final dy = ((index ~/ _stride) * cellHeight + gutter) / atlasScale;
        var end = index;
        if (batch) {
          do {
            final code = _codes[end];
            if (code < 0x2800 || code > 0x28ff) break;
            end++;
          } while (end < _codes.length && end % _stride != 0);
        }
        final length = end - index;
        if (length > 1) {
          _glyph.text = TextSpan(
            text: String.fromCharCodes(_codes, index, end),
            style: rowStyle,
          );
          _glyph.layout();
          // A platform fallback can have a different Braille advance.
          // Keep centering those glyphs individually.
          batch = (_glyph.width - length * pitch).abs() < .01;
          _fixedBraille = batch;
          if (batch) {
            surface.save();
            surface.clipRect(
              Rect.fromLTWH(dx, dy, (length - 1) * pitch + width, height),
            );
            _glyph.paint(surface, Offset(dx - spacing / 2, dy));
            surface.restore();
            index = end;
            continue;
          }
        }
        _glyph.text = TextSpan(
          text: String.fromCharCode(_codes[index++]),
          style: _style,
        );
        _glyph.layout();
        surface.save();
        surface.clipRect(Rect.fromLTWH(dx, dy, width, height));
        _glyph.paint(surface, Offset(dx + (width - _glyph.width) / 2, dy));
        surface.restore();
      }
      final picture = recorder.endRecording();
      final old = _atlas;
      _atlas = picture.toImageSync(
        cellWidth * _stride,
        cellHeight * (_tiles.length / _stride).ceil(),
      );
      _atlasScale = atlasScale;
      picture.dispose();
      old?.dispose();
    }
    canvas.drawRawAtlas(
      _atlas!,
      Float32List.sublistView(_positions, 0, count * 4),
      Float32List.sublistView(_sources, 0, count * 4),
      Int32List.sublistView(_inks, 0, count),
      BlendMode.modulate,
      null,
      _paint,
    );
  }
}

class _Painter extends CustomPainter {
  final a.AsciiField config;
  final a.AsciiMotionSettings motion;
  final ValueNotifier<double> time;
  final ValueNotifier<Offset?> pointer;
  final _GlyphCache cache;
  final bool moving, interactive;
  final int resolution;
  _Painter(
    this.config,
    this.motion,
    this.time,
    this.pointer,
    this.cache,
    this.moving,
    this.interactive,
  ) : resolution = cache._resolution,
      super(repaint: interactive ? Listenable.merge([time, pointer]) : time);

  // A parent may recreate the field to change its label or overlay. Keep the
  // existing display list unless the grid, pixels or capture target changed.
  @override
  bool shouldRepaint(_Painter oldDelegate) {
    final old = oldDelegate.config;
    return resolution != oldDelegate.resolution ||
        moving != oldDelegate.moving ||
        interactive != oldDelegate.interactive ||
        motion.intensity != oldDelegate.motion.intensity ||
        config.controller != old.controller ||
        config.seed != old.seed ||
        config.effect != old.effect ||
        config.palette != old.palette ||
        config.glyphs != old.glyphs ||
        config.density != old.density ||
        config.strength != old.strength ||
        config.interaction != old.interaction ||
        config.usesFittedGrid != old.usesFittedGrid ||
        (config.child != null) != (old.child != null);
  }

  static (int, int) _fittedGrid(Size size, double scale) {
    final full = a.AsciiField.backdropGrid(size.width, size.height, 1);
    // The original AsciiField only reduces grids above 3500 cells. Changing
    // resolution on a small field rebuilds its orbits and interrupts reveals
    // even if the slow frames came from scrolling the surrounding page.
    if (scale == 1 || full.$1 * full.$2 <= 3500) return full;
    return a.AsciiField.backdropGrid(size.width, size.height, 1 / scale);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final colors = config.palette;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Color(colors.background),
    );
    final scale = moving ? cache.sampling.scale : 1.0;
    final overlay = config.usesFittedGrid;
    final (cols, rows) = overlay
        ? _fittedGrid(size, scale)
        : (
            (size.width / (cache.width * scale)).floor().clamp(8, 160),
            (size.height / (cache.height * scale)).floor().clamp(4, 56),
          );
    if (cache.grid?.width != cols ||
        cache.grid?.height != rows ||
        cache.grid?.seed != config.seed) {
      cache.grid = a.AsciiGrid(cols, rows, seed: config.seed);
      cache.transition = a.AsciiTransition();
    }
    config.controller?.attach(cache.grid!);
    cache.transition.update(
      cache.grid!,
      config.effect,
      cache.deltaMs,
      moving: moving,
    );
    cache.deltaMs = 0;
    final position = interactive ? pointer.value : null;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    cache.draw(
      canvas,
      size,
      config,
      overlay ? size.width * 1.659 / cols / 12 : scale,
      time.value,
      motion.intensity,
      position,
      moving: moving,
    );
    canvas.restore();
  }
}

// Paint the fixed grid directly. Fallback fonts on Windows and iOS can give
// space, full block and upper half block three different advance widths.
class _LetterPainter extends CustomPainter {
  final a.AsciiLettering lettering;
  const _LetterPainter(this.lettering);
  @override
  void paint(Canvas canvas, Size size) {
    final line = size.height / lettering.rows.length;
    final cell = line / lettering.lineHeight * .602;
    final origin = (size.width - cell * lettering.columns) / 2;
    final paint = Paint()..isAntiAlias = false;
    for (final (y, row) in lettering.rows.indexed) {
      var column = 0;
      for (final (i, run) in row.indexed) {
        final ink = Color(lettering.inks[i % lettering.inks.length]);
        paint.color = y == lettering.rows.length - 1
            ? ink.withValues(alpha: .62)
            : ink;
        for (int x = 0; x < run.length; x += 2) {
          if (run[x] != ' ') {
            final bottom = y + (run[x] == '▀' ? .5 : 1);
            canvas.drawRect(
              Rect.fromLTRB(
                origin + column * cell,
                y * line,
                origin + (column + 2) * cell,
                bottom * line,
              ),
              paint,
            );
          }
          column += 2;
        }
      }
    }
  }

  @override
  bool shouldRepaint(_LetterPainter old) =>
      !listEquals(old.lettering.inks, lettering.inks) ||
      !listEquals(
        old.lettering.rows.expand((row) => row).toList(),
        lettering.rows.expand((row) => row).toList(),
      );
}

class NativeArt extends StatefulWidget {
  final a.AsciiArt art;
  final a.ArcaneTheme theme;
  const NativeArt(this.art, this.theme, {super.key});
  @override
  State<NativeArt> createState() => _ArtState();
}

class _ArtState extends State<NativeArt> {
  Widget? _picture;

  @override
  void didUpdateWidget(NativeArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.art;
    final art = widget.art;
    // Converters can return equivalent pictures on every slider update.
    // Retain the laid-out text even when the accessibility label changes.
    if (art.picture == null ||
        old.palette != art.palette ||
        old.heading != art.heading ||
        old.showcase != art.showcase ||
        old.clip != art.clip ||
        !listEquals(old.picture?.runs, art.picture?.runs)) {
      _picture = null;
    }
  }

  Widget _content(a.AsciiArt art) {
    final theme = widget.theme;
    if (art.lettering case final lettering?) {
      return LayoutBuilder(
        builder: (context, bounds) {
          final max = MediaQuery.textScalerOf(context)
              .scale(lettering.maximumSize);
          final width = bounds.constrainWidth(
            max * lettering.columns / lettering.widthFactor,
          );
          final size = (width * lettering.widthFactor / lettering.columns)
              .clamp(0.0, max);
          return RepaintBoundary(
            child: CustomPaint(
              size: Size(
                width,
                size * lettering.lineHeight * lettering.rows.length,
              ),
              painter: _LetterPainter(lettering),
            ),
          );
        },
      );
    }
    final showcase = art.showcase && art.picture != null;
    final meter = art.showcase && art.percent != null;
    final style = TextStyle(
      fontFamily: 'ArcaneMono',
      fontFamilyFallback: _artFallback,
      fontSize: meter
          ? 16
          : showcase
          ? 18
          : art.heading
          ? 14
          : 12,
      height: showcase ? 1.15 : 1,
      color: Color(
        meter
            ? art.palette.green
            : art.picture == null
            ? theme.colors.textInk(theme.colors.accent)
            : art.palette.foreground,
      ),
    );
    final text = Text.rich(
      TextSpan(
        text: art.picture == null ? art.text : null,
        children: [
          for (final (color, run) in art.colors)
            TextSpan(
              text: run,
              style: TextStyle(color: Color(color)),
            ),
        ],
      ),
      style: style,
      softWrap: false,
      overflow: TextOverflow.clip,
    );
    if (showcase) {
      final picture = art.picture!;
      return LayoutBuilder(
        builder: (context, bounds) {
          final size = (bounds.maxWidth * 1.64 / picture.columns).clamp(
            0.0,
            (MediaQuery.sizeOf(context).height * .65 / picture.rows).clamp(
              0.0,
              18.0,
            ),
          );
          return SizedBox(
            height: size * picture.rows * 1.15,
            child: FittedBox(child: text),
          );
        },
      );
    }
    return art.clip
        ? text
        : FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: text,
          );
  }

  @override
  Widget build(BuildContext context) {
    final art = widget.art;
    final colored = art.picture == null
        ? _content(art)
        : _picture ??= RepaintBoundary(
            child: ColoredBox(
              color: Color(art.palette.background),
              child: _content(art),
            ),
          );
    if (art.label == null) return ExcludeSemantics(child: colored);
    return Semantics(
      label: art.label,
      value: art.percent == null ? null : '${art.percent}%',
      header: art.heading,
      image: !art.heading && art.percent == null,
      excludeSemantics: true,
      child: colored,
    );
  }
}

class NativeFrame extends StatelessWidget {
  final a.AsciiFrame frame;
  final a.ArcaneTheme theme;
  final Widget child;
  final a.AsciiMotionSettings motion;
  const NativeFrame(
    this.frame,
    this.theme,
    this.motion,
    this.child, {
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final dotted = frame.style == a.AsciiFrameStyle.dotted;
    final diagonal = frame.style == a.AsciiFrameStyle.diagonal;
    final palette = frame.palette ?? theme.colors.roles;
    final primary = Color(palette?.primary ?? theme.colors.accent);
    final secondary = Color(palette?.accentForeground ?? theme.colors.ink);
    final ink = dotted
        ? primary.withValues(alpha: .56)
        : Color(theme.colors.muted);
    const mono = TextStyle(
      fontFamily: 'ArcaneMono',
      fontFamilyFallback: _artFallback,
      height: 1,
      fontSize: 14,
    );
    const inset = 16 + 12.8 * .602;
    return Stack(
      children: [
        if (frame.motif case final art?)
          for (final reverse in [false, true])
            Positioned(
              left: reverse ? null : inset,
              top: reverse ? null : inset,
              right: reverse ? inset : null,
              bottom: reverse ? inset : null,
              child: ExcludeSemantics(
                child: RotatedBox(
                  quarterTurns: reverse ? 2 : 0,
                  child: _FrameMotif(
                    art,
                    motion.enabled ? frame.alternateMotif : null,
                    reverse,
                    motion.intensity,
                    mono.copyWith(
                      fontSize: 12.8,
                      height: 1.5,
                      color: reverse ? primary : secondary,
                    ),
                  ),
                ),
              ),
            ),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: frame.horizontalPadding,
            vertical: dotted || diagonal
                ? frame.horizontalPadding
                : frame.verticalPadding ?? 14,
          ),
          decoration: BoxDecoration(
            border:
                dotted || diagonal || frame.style == a.AsciiFrameStyle.corners
                ? null
                : Border.all(
                    color: ink,
                    width: frame.style == a.AsciiFrameStyle.heavy ? 3 : 1,
                  ),
          ),
          child: child,
        ),
        if (dotted)
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: LayoutBuilder(
                  builder: (_, bounds) {
                    const advance = 16 * .602;
                    final columns = (bounds.maxWidth / advance).ceil();
                    final rows = (bounds.maxHeight / 16).ceil();
                    Widget line(String value, {Color? color}) => Text(
                      value,
                      softWrap: false,
                      textScaler: TextScaler.noScaling,
                      style: mono.copyWith(color: color ?? ink, fontSize: 16),
                    );
                    return Stack(
                      children: [
                        for (final bottom in [false, true])
                          Positioned(
                            left: 0,
                            right: 0,
                            top: bottom ? null : 0,
                            bottom: bottom ? 0 : null,
                            child: Row(
                              textDirection: TextDirection.ltr,
                              children: [
                                Expanded(
                                  child: line(
                                    frame.corners[bottom ? 2 : 0] +
                                        '┄' * columns,
                                  ),
                                ),
                                line(frame.corners[bottom ? 3 : 1]),
                              ],
                            ),
                          ),
                        if (rows > 2)
                          for (final right in [false, true])
                            Positioned(
                              left: right ? null : 0,
                              right: right ? 0 : null,
                              top: 16,
                              bottom: 16,
                              child: line('┊\n' * rows),
                            ),
                        if (rows > 2)
                          Positioned(
                            right: 0,
                            top: 16,
                            bottom: 16,
                            child: _RailStar(
                              height: bounds.maxHeight - 32,
                              motion: motion,
                              child: line(
                                '✦',
                                color: Color(
                                  palette?.warning ?? theme.colors.accent,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          )
        else
          for (final (index, glyph) in frame.corners.indexed)
            if (glyph.isNotEmpty)
              Positioned(
                left: index.isEven ? 0 : null,
                right: index.isOdd ? 0 : null,
                top: index < 2 ? 0 : null,
                bottom: index >= 2 ? 0 : null,
                child: ExcludeSemantics(
                  child: IgnorePointer(
                    child: Text(
                      glyph,
                      textScaler: TextScaler.noScaling,
                      style: mono.copyWith(
                        color: frame.cornerColor == null
                            ? (diagonal ? secondary : ink)
                            : Color(frame.cornerColor!.value),
                        fontSize: frame.cornerSize,
                      ),
                    ),
                  ),
                ),
              ),
      ],
    );
  }
}

class _RailStar extends StatefulWidget {
  final double height;
  final a.AsciiMotionSettings motion;
  final Widget child;
  const _RailStar({
    required this.height,
    required this.motion,
    required this.child,
  });

  @override
  State<_RailStar> createState() => _RailStarState();
}

class _RailStarState extends State<_RailStar>
    with SingleTickerProviderStateMixin, VisibleAnimation<_RailStar> {
  double seconds = 0;

  // The original rail travels in 16 one-second steps, then reverses.
  // CSS applies steps() after reversing the second half of the cycle.
  int get step => (16 - (16 - seconds % 32).abs()).floor();

  @override
  void didUpdateWidget(_RailStar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.motion.intensity != oldWidget.motion.intensity && tickerActive) {
      if (last != null) _advance(oldWidget.motion.intensity);
      resumeSampling();
    }
  }

  void _advance(double speed) {
    final stamp = SchedulerBinding.instance.currentFrameTimeStamp;
    final delta = stamp - (last ?? stamp);
    last = stamp;
    seconds += delta.inMicroseconds * speed / 1000000;
  }

  @override
  void onTick(Duration now) {
    if (!moving) return;
    final previous = step;
    final speed = widget.motion.intensity;
    _advance(speed);
    // The endpoint lasts one display frame. Sample immediately after each
    // exact reverse boundary, then sleep for the rest of that second.
    final reverseBoundary = seconds % 32 >= 16 && seconds % 1 == 0;
    final wait = reverseBoundary ? 0.0 : (1 - seconds % 1) / speed;
    deferSample(Duration(milliseconds: (wait * 1000).ceil()));
    if (previous != step) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    moving = widget.motion.enabled && !MediaQuery.disableAnimationsOf(context);
    if (!moving) seconds = 0;
    final start = widget.height * .28;
    final end = widget.height - 16;
    return watchVisibility(
      Align(
        alignment: Alignment.topRight,
        child: Transform.translate(
          offset: Offset(0, start + (end - start) * step / 16),
          child: widget.child,
        ),
      ),
    );
  }
}

class _FrameMotif extends StatefulWidget {
  final String art;
  final String? alternate;
  final bool reverse;
  final double speed;
  final TextStyle style;
  const _FrameMotif(
    this.art,
    this.alternate,
    this.reverse,
    this.speed,
    this.style,
  );

  @override
  State<_FrameMotif> createState() => _FrameMotifState();
}

class _FrameMotifState extends State<_FrameMotif>
    with SingleTickerProviderStateMixin, VisibleAnimation<_FrameMotif> {
  double milliseconds = 0;

  @override
  void onTick(Duration now) {
    if (!moving) return;
    final elapsed = now - (last ?? Duration.zero);
    last = now;
    setState(
      () => milliseconds += elapsed.inMicroseconds * widget.speed / 1000,
    );
    // The two discrete cycles only need samples at their next boundary.
    const step = 4000 / 6;
    final fade = step - milliseconds % step;
    final swap = 2500 - milliseconds % 2500;
    final next = fade < swap ? fade : swap;
    deferSample(Duration(milliseconds: (next / widget.speed).ceil()));
  }

  @override
  Widget build(BuildContext context) {
    moving =
        widget.alternate != null && !MediaQuery.disableAnimationsOf(context);
    final alternate = (milliseconds ~/ 2500).isOdd != widget.reverse;
    final phase = (milliseconds + (widget.reverse ? 4000 : 0)) % 8000;
    final fade = 4000 - (4000 - phase).abs();
    final alpha = moving ? .4 + (fade * 6 ~/ 4000) / 10 : .56;
    return watchVisibility(
      Text(
        moving && alternate ? widget.alternate! : widget.art,
        softWrap: false,
        textScaler: TextScaler.noScaling,
        style: widget.style.copyWith(
          color: widget.style.color!.withValues(alpha: alpha),
        ),
      ),
    );
  }
}

class NativeSignal extends StatefulWidget {
  final a.AsciiSignal signal;
  final a.AsciiMotionSettings motion;
  final Widget Function(a.Widget) render;
  const NativeSignal(this.signal, this.motion, this.render, {super.key});
  @override
  State<NativeSignal> createState() => _Signal();
}

class _Signal extends State<NativeSignal>
    with SingleTickerProviderStateMixin, VisibleAnimation<NativeSignal> {
  late a.SignalSeries series = a.SignalSeries(widget.signal);
  @override
  void didUpdateWidget(NativeSignal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.signal.columns != widget.signal.columns) {
      series = a.SignalSeries(widget.signal);
    }
  }

  @override
  void onTick(Duration now) {
    if (!moving) return;
    final elapsed = now - (last ?? Duration.zero);
    if (elapsed.inMilliseconds < 100) {
      deferSample(const Duration(milliseconds: 100) - elapsed);
      return;
    }
    deferSample(const Duration(milliseconds: 100));
    last = now;
    setState(
      () => series.advance(
        widget.signal,
        elapsed.inMilliseconds.clamp(0, 250) / 1000 * widget.motion.intensity,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    moving = widget.motion.enabled && !MediaQuery.disableAnimationsOf(context);
    return watchVisibility(widget.render(series.plot(widget.signal)));
  }
}

/// Decode only when the label is in view. Keep its accessible name stable.
class NativeDecode extends StatefulWidget {
  final String text;
  final Color ink;
  final double intensity;
  final TextStyle? style;
  const NativeDecode(
    this.text,
    this.ink,
    this.intensity, {
    this.style,
    super.key,
  });

  @override
  State<NativeDecode> createState() => _DecodeState();
}

class _DecodeState extends State<NativeDecode>
    with SingleTickerProviderStateMixin, VisibleAnimation<NativeDecode> {
  final reveal = a.AsciiReveal();

  @override
  void didUpdateWidget(NativeDecode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.intensity != widget.intensity && tickerActive) {
      // Credit the time already spent asleep at the previous intensity.
      if (last != null) _advance(Duration.zero, oldWidget.intensity);
      resumeSampling();
    }
  }

  bool _advance(Duration firstTick, double intensity) {
    final stamp = SchedulerBinding.instance.currentFrameTimeStamp;
    final elapsed = last == null ? firstTick : stamp - last!;
    last = stamp;
    return reveal.advance(elapsed.inMicroseconds / 1000, intensity);
  }

  @override
  void onTick(Duration now) {
    if (!moving) return;
    if (_advance(now, widget.intensity)) setState(() {});
    if (reveal.complete) {
      stopSampling();
      return;
    }

    // Wake one refresh early to catch the first frame at the new step.
    // Late frames advance the shared clock directly, skipping missed steps.
    final hz = View.of(context).display.refreshRate;
    final refreshMs = 1000 / (hz > 0 ? hz : 60);
    final waitMs = reveal.millisecondsUntilStep / widget.intensity;
    deferSample(Duration(milliseconds: (waitMs - refreshMs).floor()));
  }

  @override
  Widget build(BuildContext context) {
    moving = widget.intensity > 0 && !reveal.complete;
    return watchVisibility(
      Semantics(
        label: widget.text,
        excludeSemantics: true,
        child: Text(
          a.decodeAscii(widget.text, moving ? reveal.step : 10),
          style: TextStyle(
            color: widget.ink,
            fontFamily: 'ArcaneMono',
            fontFamilyFallback: const ['monospace'],
          ).merge(widget.style),
        ),
      ),
    );
  }
}
