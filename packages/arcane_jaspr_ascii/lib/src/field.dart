import 'package:arcane_jaspr_ascii/src/art.dart';
import 'package:arcane_jaspr_ascii/src/grid.dart';
import 'package:arcane_jaspr_ascii/src/motion.dart';
import 'package:characters/characters.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';

String _inkClass(int ink) => switch (ink) {
  >= 13 => 'ascii-ink-${ink - 13} ascii-distant',
  12 => 'ascii-bright',
  >= 6 => 'ascii-ink-${ink % 6} ascii-faint',
  _ => 'ascii-ink-$ink',
};

/// Attach to one field to capture exactly the glyphs on screen, without markup.
class AsciiFieldController {
  AsciiGrid? _grid;
  String capture() => _grid?.text ?? '';
}

class AsciiField extends StatefulComponent {
  final AsciiEffect effect;
  final int seed;
  final AsciiFieldController? controller;
  final AsciiInteraction interaction;
  final AsciiGlyphs glyphs;
  final double strength;
  final double speed, density;
  final Component? child;
  const AsciiField({
    this.effect = AsciiEffect.nebula,
    this.child,
    this.seed = 451,
    this.controller,
    this.interaction = AsciiInteraction.scene,
    this.glyphs = AsciiGlyphs.original,
    this.strength = 1,
    this.speed = 1,
    this.density = 1,
    super.key,
  });
  @override
  State<AsciiField> createState() => _FieldState();
}

class AsciiNebula extends AsciiField {
  const AsciiNebula({
    super.child,
    super.seed,
    super.controller,
    super.interaction,
    super.glyphs,
    super.strength,
    super.speed,
    super.density,
    super.key,
  });
}

class _FieldState extends State<AsciiField> {
  late AsciiGrid _grid = AsciiGrid(156, 46, seed: component.seed);
  late List<String> _layers;
  bool _dirty = true;
  double _tick = 0;
  double? _x, _y;
  double _strength = 0, _transition = 1;
  bool _leaving = false;
  AsciiSnapshot? _previous;
  int _slowFrames = 0;
  bool _compact = false;
  final _cost = Stopwatch();

  void _resize(int cols, int rows) {
    _grid = AsciiGrid(cols, rows, seed: component.seed);
    _previous = null;
    _dirty = true;
  }

  void Function()? _stop;

  @override
  void initState() {
    super.initState();
    context.binding.addPostFrameCallback(() {
      if (!mounted) return;
      _stop = AsciiMotion.watchFrames(
        context,
        (elapsed) {
          if (!mounted || component.speed <= 0) return;
          setState(() {
            _tick += elapsed * component.speed * AsciiMotion.intensity / 100;
            if (_leaving) {
              _strength = (_strength - elapsed / 270).clamp(0.0, 1.0);
              if (_strength == 0) {
                _x = _y = null;
                _leaving = false;
              }
            }
            if (_previous != null) {
              _transition += elapsed / 340;
              if (_transition >= 1) _previous = null;
            }
            if (_slowFrames >= 5 &&
                !_compact &&
                _grid.width * _grid.height > 3500) {
              // Leave time for layout and input on slower devices. Preserve
              // the aspect ratio and avoid oscillating between resolutions.
              _compact = true;
              _resize((_grid.width * .7).ceil(), (_grid.height * .7).ceil());
            }
            _dirty = true;
          });
        },
        resize: (w, h) {
          final scale = _compact ? .7 : 1.0;
          final cols = ((w / 6).ceil().clamp(36, 250) * scale).ceil(),
              rows = ((h / 10).ceil().clamp(18, 84) * scale).ceil();
          if (mounted && (cols != _grid.width || rows != _grid.height)) {
            setState(() => _resize(cols, rows));
          }
        },
        pointer: (x, y) {
          _leaving = x == null || y == null;
          if (!_leaving) {
            _x = x;
            _y = y;
            _strength = 1;
          }
        },
      );
    });
  }

  @override
  void didUpdateComponent(covariant AsciiField oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (oldComponent.controller != component.controller) {
      oldComponent.controller?._grid = null;
    }
    if (oldComponent.effect != component.effect) {
      _tick = 0;
      _transition = 0;
      _previous = AsciiMotion.enabled && component.speed > 0
          ? _grid.snapshot()
          : null;
    }
    if (_previous != null && (!AsciiMotion.enabled || component.speed <= 0)) {
      _previous = null;
      _dirty = true;
    }
    if (oldComponent.seed != component.seed ||
        oldComponent.effect != component.effect ||
        oldComponent.density != component.density ||
        oldComponent.glyphs != component.glyphs ||
        oldComponent.strength != component.strength ||
        oldComponent.interaction != component.interaction ||
        (oldComponent.child == null) != (component.child == null)) {
      _dirty = true;
    }
    if (oldComponent.seed != component.seed) {
      _resize(_grid.width, _grid.height);
    }
  }

  @override
  void dispose() {
    component.controller?._grid = null;
    _stop?.call();
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    if (_dirty) {
      _dirty = false;
      _cost
        ..reset()
        ..start();
      final local =
          component.effect == AsciiEffect.nebula ||
          component.interaction != AsciiInteraction.scene;
      // Keep ambient geometry at 20 Hz while the brush follows display frames.
      final step = component.speed * AsciiMotion.intensity * .5;
      _layers = _grid.layers(
        component.effect,
        local && step > 0 ? (_tick / step).floor() * step : _tick,
        motionPhase: _tick,
        glyphs: component.glyphs,
        interaction: component.interaction,
        density: component.density,
        pointerX: _x,
        pointerY: _y,
        pointerStrength: _strength * component.strength * AsciiMotion.intensity,
        previous: _previous,
        progress: _transition,
        protectCenter: component.child != null,
      );
      _cost.stop();
      if (!_compact && !_grid.reusedGeometry) {
        if (_cost.elapsedMicroseconds > 4500) {
          _slowFrames++;
        } else if (_slowFrames > 0) {
          _slowFrames--;
        }
      }
    }
    component.controller?._grid = _grid;
    return dom.div(classes: 'ascii-field-art', [
      dom.pre(
        classes: 'ascii-grid',
        attributes: decorative,
        styles: dom.Styles(
          raw: {'--cols': '${_grid.width}', '--rows': '${_grid.height}'},
        ),
        [
          for (int i = 0; i < _layers.length; i++)
            dom.span(classes: 'ascii-plane ${_inkClass(i)}', [
              Component.text(_layers[i]),
            ]),
        ],
      ),
      if (component.child != null)
        dom.div(classes: 'ascii-field-content', [component.child!]),
    ]);
  }
}

class AsciiText extends StatefulComponent {
  final String text;
  final bool animated;
  const AsciiText(this.text, {this.animated = true, super.key});
  @override
  State<AsciiText> createState() => _DecodeState();
}

class _DecodeState extends State<AsciiText> {
  int _step = 0;
  void Function()? _stop;
  @override
  void initState() {
    super.initState();
    context.binding.addPostFrameCallback(() {
      if (!mounted || !component.animated) return;
      _stop = AsciiMotion.watch(context, () {
        if (!mounted) return;
        setState(() => _step++);
        if (_step >= 10) _stop?.call();
      });
    });
  }

  @override
  void dispose() {
    _stop?.call();
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    final letters = component.text.characters.toList();
    final decoding =
        _step > 0 && _step < 10 && component.animated && AsciiMotion.enabled;
    return dom.span(classes: 'ascii-decode', [
      dom.span(classes: decoding ? 'ascii-readable' : null, [
        Component.text(component.text),
      ]),
      if (decoding)
        dom.span(attributes: decorative, [
          Component.text(
            [
              for (final (i, c) in letters.indexed)
                i * 10 < letters.length * _step || c == ' '
                    ? c
                    : '%#+~*λ'[(i + _step) % 6],
            ].join(),
          ),
        ]),
    ]);
  }
}
