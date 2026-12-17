import 'dart:math' as math;

enum PanelUnit {
  pixels,
  fraction,
  vw,
  vh,
  vmin,
  vmax,
  rem,
  sum,
  minimum,
  maximum,
  clamp,
}

/// A portable drawer dimension. Composite lengths keep their operands so a
/// browser can resize them even before hydration.
class PanelExtent {
  /// Number of units for a literal. For a group this is its sign in a sum.
  final double value;
  final PanelUnit unit;
  final List<PanelExtent> operands;

  bool get relative => operands.isEmpty
      ? unit != PanelUnit.pixels
      : operands.any((term) => term.relative);

  const PanelExtent.pixels(double value) : this._(value, PanelUnit.pixels);
  const PanelExtent.fraction(double value) : this._(value, PanelUnit.fraction);
  const PanelExtent._(this.value, this.unit, [this.operands = const []]);

  static PanelExtent? parse(String? input) {
    if (input == null) return null;
    return _LengthParser(input.trim().toLowerCase()).parse();
  }

  /// Only the final result is constrained. For example, 100vh - 100px can
  /// fit above a keyboard even if 100vh alone would exceed the visible area.
  double resolve(
    double available, {
    ({double width, double height})? viewport,
    double rem = 16,
  }) {
    double measure(PanelExtent term) {
      final args = term.operands;
      final basis = switch (term.unit) {
        PanelUnit.pixels => 1.0,
        PanelUnit.fraction => available,
        PanelUnit.rem => rem,
        PanelUnit.vw => viewport?.width,
        PanelUnit.vh => viewport?.height,
        PanelUnit.vmin =>
          viewport == null ? null : math.min(viewport.width, viewport.height),
        PanelUnit.vmax =>
          viewport == null ? null : math.max(viewport.width, viewport.height),
        PanelUnit.sum => args.fold<double>(0, (sum, arg) => sum + measure(arg)),
        PanelUnit.minimum => args.map(measure).reduce(math.min),
        PanelUnit.maximum => args.map(measure).reduce(math.max),
        // As in CSS, the minimum wins when it exceeds the maximum.
        PanelUnit.clamp => math.max(
          measure(args[0]),
          math.min(measure(args[1]), measure(args[2])),
        ),
      };
      if (basis == null) {
        throw ArgumentError(
          'A viewport is required to resolve ${term.unit.name}.',
        );
      }
      return term.value * basis;
    }

    return measure(this).clamp(0, available).toDouble();
  }
}

/// Accept only lengths and dimensional sums. Unitless numbers retain the
/// original logical-pixel shorthand only at the top level.
class _LengthParser {
  final String source;
  int offset = 0;
  _LengthParser(this.source);

  static final _number = RegExp(
    r'(\d+(?:\.\d+)?|\.\d+)(px|%|vw|vh|vmin|vmax|rem)?',
  );
  static final _group = RegExp(r'(calc|min|max|clamp)?\(');
  static final _space = RegExp(r'\s+');
  static final _operator = RegExp(r'\s+([+-])\s+');

  Match? _take(RegExp pattern) {
    final match = pattern.matchAsPrefix(source, offset);
    if (match != null) offset = match.end;
    return match;
  }

  PanelExtent? parse() {
    final result = _term(0);
    return offset == source.length ? result : null;
  }

  PanelExtent? _term(int depth) {
    if (depth > 16) return null;
    final number = _take(_number);
    if (number != null) {
      final value = double.tryParse(number[1]!);
      if (value == null || !value.isFinite) return null;
      if (depth == 0 ? value == 0 : number[2] == null) return null;
      return switch (number[2]) {
        null || 'px' => PanelExtent.pixels(value),
        '%' => PanelExtent.fraction(value / 100),
        'rem' => PanelExtent._(value, PanelUnit.rem),
        final suffix => PanelExtent._(
          value / 100,
          PanelUnit.values.byName(suffix),
        ),
      };
    }

    final group = _take(_group);
    if (group == null || (depth == 0 && group[1] == null)) return null;
    final args = <PanelExtent>[];
    while (true) {
      _take(_space);
      final argument = _sum(depth + 1);
      if (argument == null) return null;
      args.add(argument);
      _take(_space);
      if (source.startsWith(')', offset)) {
        offset++;
        break;
      }
      if (!source.startsWith(',', offset)) return null;
      offset++;
    }
    final unit = switch (group[1]) {
      'min' => PanelUnit.minimum,
      'max' => PanelUnit.maximum,
      'clamp' => PanelUnit.clamp,
      _ => null,
    };
    if (unit == null) return args.length == 1 ? args.single : null;
    if (unit == PanelUnit.clamp && args.length != 3) return null;
    return PanelExtent._(1, unit, List.unmodifiable(args));
  }

  PanelExtent? _sum(int depth) {
    final first = _term(depth);
    if (first == null) return null;
    final terms = [first];
    while (true) {
      final op = _take(_operator);
      if (op == null) break;
      final next = _term(depth);
      if (next == null) return null;
      terms.add(
        op[1] == '-'
            ? PanelExtent._(-next.value, next.unit, next.operands)
            : next,
      );
    }
    return terms.length == 1
        ? first
        : PanelExtent._(1, PanelUnit.sum, List.unmodifiable(terms));
  }
}
