import 'package:arcane_jaspr_ascii/src/motion.dart';
import 'dart:math';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr/dom.dart' as dom;

import 'package:arcane_jaspr/core/props/slot_counter_props.dart';

class AsciiSlotCounter extends StatefulComponent {
  final SlotCounterProps props;

  const AsciiSlotCounter(this.props, {super.key});

  @override
  State<AsciiSlotCounter> createState() => _AsciiSlotCounterState();
}

class _AsciiSlotCounterState extends State<AsciiSlotCounter> {
  final Random _random = Random(451);
  int _currentValue = 0;
  bool _isSpinning = false;
  int _remaining = 0;
  int _interval = 0;
  void Function()? _stop;

  @override
  void initState() {
    super.initState();
    _currentValue = component.props.fixedValue ?? _generateRandomValue();
    context.binding.addPostFrameCallback(() {
      if (mounted) _sync();
    });
  }

  @override
  void didUpdateComponent(covariant AsciiSlotCounter previous) {
    super.didUpdateComponent(previous);
    if (previous.props.fixedValue != component.props.fixedValue ||
        previous.props.autoStart != component.props.autoStart) {
      _currentValue = component.props.fixedValue ?? _currentValue;
      _sync();
    }
  }

  void _sync() {
    _stop?.call();
    _isSpinning = false;
    if (component.props.fixedValue != null || !component.props.autoStart) {
      return;
    }
    _schedule();
    _stop = AsciiMotion.watch(context, _tick);
  }

  @override
  void dispose() {
    _stop?.call();
    super.dispose();
  }

  int _generateRandomValue() =>
      component.props.minValue +
      _random.nextInt(component.props.maxValue - component.props.minValue + 1);

  void _schedule() {
    _remaining =
        1000 *
        (component.props.basePauseSeconds +
            _random.nextInt(component.props.randomPauseSeconds + 1));
  }

  void _tick() {
    if (!mounted) return;
    _remaining -= 100;
    if (!_isSpinning) {
      if (_remaining > 0) return;
      _remaining = component.props.spinDurationMs;
      _isSpinning = true;
      _interval = 0;
    }
    _interval -= 100;
    if (_interval > 0 && _remaining > 0) return;
    _interval = component.props.spinIntervalMs;
    setState(() {
      _currentValue = _generateRandomValue();
      _isSpinning = _remaining > 0;
    });
    if (!_isSpinning) {
      component.props.onValueChange?.call(_currentValue);
      _schedule();
    }
  }

  String _formatValue(int value) {
    if (component.props.minDigits != null) {
      return value.toString().padLeft(component.props.minDigits!, '0');
    }
    return value.toString();
  }

  String _getFontSize(SlotCounterSize size) {
    switch (size) {
      case SlotCounterSize.xs:
        return '0.75rem';
      case SlotCounterSize.sm:
        return '0.875rem';
      case SlotCounterSize.md:
        return '1rem';
      case SlotCounterSize.lg:
        return '1.375rem';
      case SlotCounterSize.xl:
        return '1.625rem';
    }
  }

  String _getColor(SlotCounterColor color) {
    switch (color) {
      case SlotCounterColor.primary:
        return 'var(--foreground)';
      case SlotCounterColor.accent:
        return 'var(--primary)';
      case SlotCounterColor.muted:
        return 'var(--muted-foreground)';
      case SlotCounterColor.success:
        return 'var(--success)';
      case SlotCounterColor.warning:
        return 'var(--warning)';
      case SlotCounterColor.destructive:
        return 'var(--destructive)';
    }
  }

  @override
  Component build(BuildContext context) {
    final displayValue = _formatValue(_currentValue);

    return dom.div(
      classes: 'ascii-slot-counter',
      styles: dom.Styles(
        raw: {
          'display': 'inline-flex',
          'flex-direction': 'column',
          'align-items': 'center',
          'gap': 'var(--space-2)',
          ...?component.props.decoration?.universalStyles(),
          ...?component.props.styles?.toMap(),
        },
      ),
      [
        dom.div(
          styles: dom.Styles(
            raw: {
              'display': 'inline-flex',
              'align-items': 'baseline',
              'gap': 'var(--space-2)',
              if (component.props.monospace)
                'font-family':
                    'ui-monospace, SFMono-Regular, "SF Mono", Menlo, Consolas, "Liberation Mono", monospace',
            },
          ),
          [
            if (component.props.prefix != null)
              dom.span(
                styles: dom.Styles(
                  raw: {
                    'font-size': _getFontSize(component.props.affixSize),
                    'color': _getColor(component.props.affixColor),
                  },
                ),
                [Component.text(component.props.prefix!)],
              ),

            dom.span(
              styles: dom.Styles(
                raw: {
                  'font-size': _getFontSize(component.props.valueSize),
                  'font-weight': component.props.valueBold ? '700' : '400',
                  'font-variant-numeric': 'tabular-nums',
                  'color': _getColor(component.props.valueColor),
                  'opacity': _isSpinning ? '0.7' : '1',
                },
              ),
              [Component.text(displayValue)],
            ),

            if (component.props.suffix != null)
              dom.span(
                styles: dom.Styles(
                  raw: {
                    'font-size': _getFontSize(component.props.affixSize),
                    'color': _getColor(component.props.affixColor),
                  },
                ),
                [Component.text(component.props.suffix!)],
              ),
          ],
        ),

        if (component.props.label != null)
          dom.div(
            styles: dom.Styles(
              raw: {
                'font-family': 'var(--font-heading)',
                'font-size': _getFontSize(component.props.labelSize),
                'font-weight': 'var(--font-weight-semibold)',
                'color': _getColor(component.props.labelColor),
              },
            ),
            [Component.text(component.props.label!)],
          ),
      ],
    );
  }
}

class AsciiSlotCounterRow extends StatelessComponent {
  final SlotCounterRowProps props;

  const AsciiSlotCounterRow(this.props, {super.key});

  @override
  Component build(BuildContext context) {
    return dom.div(
      classes: 'ascii-slot-counter-row',
      styles: dom.Styles(
        raw: {
          'display': 'flex',
          'align-items': 'flex-start',
          'justify-content': props.justifyContent,
          'gap': props.gap,
          if (props.wrap) 'flex-wrap': 'wrap',
        },
      ),
      [for (final counter in props.counters) AsciiSlotCounter(counter)],
    );
  }
}

class AsciiSlotCounterCard extends StatelessComponent {
  final SlotCounterCardProps props;

  const AsciiSlotCounterCard(this.props, {super.key});

  @override
  Component build(BuildContext context) {
    return dom.div(
      classes: 'ascii-slot-counter-card',
      attributes: const <String, String>{
        'data-arcane-surface': 'slot-counter-card',
      },
      styles: dom.Styles(
        raw: {
          'display': 'inline-flex',
          'flex-direction': 'column',
          'align-items': 'center',
          'padding': props.padding,
          if (props.showBackground) ...{
            'background': 'var(--card)',
            'border-radius': 'var(--radius-md)',
          } else ...{
            'border-radius': '0',
          },
          if (props.showBorder) 'border': 'none',
          ...?props.decoration?.universalStyles(),
          ...?props.styles?.toMap(),
        },
      ),
      [AsciiSlotCounter(props.counter)],
    );
  }
}
