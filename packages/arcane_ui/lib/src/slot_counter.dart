import 'dart:math';

import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';

enum SlotCounterSize {
  xs(FontSize.xs),
  sm(FontSize.sm),
  md(FontSize.base),
  lg(FontSize.xl),
  xl(FontSize.xl2);

  final FontSize size;
  const SlotCounterSize(this.size);
}

enum SlotCounterColor {
  primary(TextColor.primary),
  accent(TextColor.accent),
  muted(TextColor.muted),
  success(TextColor.success),
  warning(TextColor.warning),
  destructive(TextColor.error);

  final TextColor ink;
  const SlotCounterColor(this.ink);
}

/// Use fixedValue for real measurements. Auto-play simulates sample values.
class ArcaneSlotCounter extends Widget {
  final int minValue, maxValue;
  final int? fixedValue, minDigits;
  final String? prefix, suffix, label;
  final int spinDurationMs,
      spinIntervalMs,
      basePauseSeconds,
      randomPauseSeconds;
  final bool autoStart, valueBold, monospace;
  final SlotCounterSize valueSize, affixSize, labelSize;
  final SlotCounterColor valueColor, affixColor, labelColor;
  final ValueChanged<int>? onValueChange;

  const ArcaneSlotCounter({
    this.minValue = 0,
    this.maxValue = 9999,
    this.fixedValue,
    this.prefix,
    this.suffix,
    this.label,
    this.spinDurationMs = 1500,
    this.spinIntervalMs = 50,
    this.basePauseSeconds = 4,
    this.randomPauseSeconds = 5,
    this.autoStart = true,
    this.valueSize = SlotCounterSize.xl,
    this.affixSize = SlotCounterSize.sm,
    this.labelSize = SlotCounterSize.xs,
    this.valueColor = SlotCounterColor.accent,
    this.affixColor = SlotCounterColor.muted,
    this.labelColor = SlotCounterColor.muted,
    this.valueBold = true,
    this.monospace = true,
    this.minDigits,
    this.onValueChange,
    super.key,
  }) : assert(minValue <= maxValue && maxValue - minValue < 0x100000000),
       assert(spinDurationMs >= 0 && spinIntervalMs > 0),
       assert(
         basePauseSeconds >= 0 &&
             randomPauseSeconds >= 0 &&
             randomPauseSeconds < 0x100000000,
       ),
       assert(minDigits == null || (minDigits >= 0 && minDigits <= 128));

  const ArcaneSlotCounter.latency({
    int minLatency = 5,
    int maxLatency = 150,
    String? label,
    SlotCounterSize valueSize = SlotCounterSize.lg,
    SlotCounterColor valueColor = SlotCounterColor.accent,
    bool autoStart = true,
    Key? key,
  }) : this(
         minValue: minLatency,
         maxValue: maxLatency,
         suffix: 'ms',
         label: label,
         valueSize: valueSize,
         valueColor: valueColor,
         spinDurationMs: 1200,
         autoStart: autoStart,
         key: key,
       );

  const ArcaneSlotCounter.currency({
    int minValue = 0,
    int maxValue = 10000,
    String currencySymbol = r'$',
    String? label,
    SlotCounterSize valueSize = SlotCounterSize.xl,
    SlotCounterColor valueColor = SlotCounterColor.accent,
    Key? key,
  }) : this(
         minValue: minValue,
         maxValue: maxValue,
         prefix: currencySymbol,
         label: label,
         valueSize: valueSize,
         valueColor: valueColor,
         key: key,
       );

  const ArcaneSlotCounter.percentage({
    int minValue = 0,
    int maxValue = 100,
    String? label,
    SlotCounterSize valueSize = SlotCounterSize.xl,
    SlotCounterColor valueColor = SlotCounterColor.accent,
    Key? key,
  }) : this(
         minValue: minValue,
         maxValue: maxValue,
         suffix: '%',
         label: label,
         valueSize: valueSize,
         valueColor: valueColor,
         key: key,
       );

  bool get playing => autoStart && fixedValue == null && maxValue > minValue;
  int get initial => fixedValue ?? minValue;
  String format(int value) {
    final digits = value.abs().toString().padLeft(
      (minDigits ?? 0).clamp(0, 128),
      '0',
    );
    return value < 0 ? '-$digits' : digits;
  }

  String description(int value) => [
    if (label != null) label,
    '${prefix ?? ""}${format(value)}${suffix ?? ""}',
  ].join(' ');

  Widget display(int value) {
    final family = monospace ? FontFamily.mono : FontFamily.sans;
    Text affix(String text) => Text(
      text,
      family: family,
      size: affixSize.size,
      color: affixColor.ink,
      selectable: false,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            if (prefix != null) affix(prefix!),
            Text(
              format(value),
              family: family,
              size: valueSize.size,
              color: valueColor.ink,
              weight: valueBold ? FontWeight.bold : FontWeight.normal,
              selectable: false,
            ),
            if (suffix != null) affix(suffix!),
          ],
        ),
        if (label != null)
          Text(label!, size: labelSize.size, color: labelColor.ink),
      ],
    );
  }

  Object get simulation => (
    minValue,
    maxValue,
    fixedValue,
    autoStart,
    spinDurationMs,
    spinIntervalMs,
    basePauseSeconds,
    randomPauseSeconds,
  );
}

/// Each host supplies elapsed visible time. At most one sample is generated
/// per tick, even after a stalled frame. Only settled values are announced.
class SlotCounterMotion {
  final Random _random;
  late int value, settled;
  int _pause = 0, _elapsed = 0, _next = 0;
  SlotCounterMotion(ArcaneSlotCounter counter, {Random? random})
    : _random = random ?? Random() {
    value = settled = counter.initial;
    _reset(counter);
  }

  void _reset(ArcaneSlotCounter counter) {
    _elapsed = 0;
    _pause =
        1000 *
        (counter.basePauseSeconds +
            _random.nextInt(counter.randomPauseSeconds + 1));
    _next = _pause + min(counter.spinIntervalMs, counter.spinDurationMs);
  }

  Duration get delay => Duration(milliseconds: max(1, _next - _elapsed));

  bool advance(ArcaneSlotCounter counter, Duration delta) {
    if (!counter.playing || delta <= Duration.zero) return false;
    _elapsed += delta.inMilliseconds;
    if (_elapsed < _next) return false;
    final before = value;
    value =
        counter.minValue +
        _random.nextInt(counter.maxValue - counter.minValue + 1);
    final end = _pause + counter.spinDurationMs;
    if (_elapsed >= end) {
      settled = value;
      _reset(counter);
      counter.onValueChange?.call(settled);
      return true;
    }
    _next = min(end, _elapsed + counter.spinIntervalMs);
    return before != value;
  }
}

/// A group of measurements. A single unwrapped run scrolls horizontally.
class ArcaneSlotCounterRow extends Widget {
  final List<ArcaneSlotCounter> counters;
  final double gap;
  final bool wrap;
  final WrapAlignment justifyContent;

  const ArcaneSlotCounterRow({
    required this.counters,
    this.gap = 32,
    this.wrap = true,
    this.justifyContent = WrapAlignment.center,
    super.key,
  }) : assert(gap >= 0 && gap < double.infinity);
}

class ArcaneSlotCounterCard extends StatelessWidget {
  final ArcaneSlotCounter counter;
  final double padding;
  final bool showBorder, showBackground;

  const ArcaneSlotCounterCard({
    required this.counter,
    this.padding = 16,
    this.showBorder = false,
    this.showBackground = false,
    super.key,
  }) : assert(padding >= 0 && padding < double.infinity);

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: showBackground ? Color(theme.colors.surface) : null,
        borderRadius: Radius.sm,
        border: showBorder ? Border.all(color: Color(theme.borderColor)) : null,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [counter]),
    );
  }
}
