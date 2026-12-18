import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

enum SliderVariant { primary, success, warning, error }

class ArcaneSlider extends StatelessWidget {
  final double value, min, max;

  /// Line-height multiplier for the label and value on themed sliders.
  final double? labelHeight;
  final double? step, rangeMin, rangeMax;
  final String? id, label, ariaLabel, ariaValueText, valuePrefix, valueSuffix;
  final int valueDecimals;
  final SliderVariant variant;
  final ComponentSize size;
  final bool showBounds, showValue, showSteps, disabled, isRange;
  final ValueChanged<double>? onChanged;
  final void Function(double min, double max)? onRangeChanged;

  const ArcaneSlider({
    required this.value,
    this.min = 0,
    this.max = 100,
    this.step,
    this.id,
    this.label,
    this.ariaLabel,
    this.ariaValueText,
    this.showBounds = true,
    this.showValue = true,
    this.valuePrefix,
    this.valueSuffix,
    this.valueDecimals = 0,
    this.labelHeight,
    this.variant = SliderVariant.primary,
    this.size = ComponentSize.md,
    this.showSteps = false,
    this.disabled = false,
    this.onChanged,
    super.key,
  }) : assert(min < max && value >= min && value <= max),
       assert(step == null || step > 0),
       isRange = false,
       rangeMin = null,
       rangeMax = null,
       onRangeChanged = null;

  /// Allows a parent to switch modes without reconstructing the input data.
  /// Omitted range endpoints follow the current bounds.
  const ArcaneSlider.controlled({
    this.value = 0,
    this.min = 0,
    this.max = 100,
    this.step,
    this.id,
    this.label,
    this.ariaLabel,
    this.ariaValueText,
    this.showBounds = true,
    this.showValue = true,
    this.valuePrefix,
    this.valueSuffix,
    this.valueDecimals = 0,
    this.labelHeight,
    this.variant = SliderVariant.primary,
    this.size = ComponentSize.md,
    this.showSteps = false,
    this.disabled = false,
    this.onChanged,
    this.isRange = false,
    this.rangeMin,
    this.rangeMax,
    this.onRangeChanged,
    super.key,
  }) : assert(min < max),
       assert(step == null || step > 0),
       assert(
         !isRange ||
             ((rangeMin ?? min) >= min &&
                 (rangeMax ?? max) <= max &&
                 (rangeMin ?? min) <= (rangeMax ?? max)),
       );

  double get effectiveValue => value.clamp(min, max);
  double get effectiveMin => rangeMin ?? min;
  double get effectiveMax => rangeMax ?? max;

  const ArcaneSlider.range({
    required double minValue,
    required double maxValue,
    this.min = 0,
    this.max = 100,
    this.step,
    this.id,
    this.label,
    this.ariaLabel,
    this.ariaValueText,
    this.showBounds = true,
    this.showValue = true,
    this.valuePrefix,
    this.valueSuffix,
    this.valueDecimals = 0,
    this.labelHeight,
    this.variant = SliderVariant.primary,
    this.size = ComponentSize.md,
    this.showSteps = false,
    this.disabled = false,
    this.onRangeChanged,
    super.key,
  }) : assert(
         min < max &&
             minValue >= min &&
             maxValue <= max &&
             minValue <= maxValue,
       ),
       assert(step == null || step > 0),
       value = 0,
       onChanged = null,
       isRange = true,
       rangeMin = minValue,
       rangeMax = maxValue;

  const ArcaneSlider.primary({
    required this.value,
    this.min = 0,
    this.max = 100,
    this.step,
    this.id,
    this.label,
    this.ariaLabel,
    this.ariaValueText,
    this.showBounds = true,
    this.showValue = true,
    this.valuePrefix,
    this.valueSuffix,
    this.valueDecimals = 0,
    this.labelHeight,
    this.size = ComponentSize.md,
    this.showSteps = false,
    this.disabled = false,
    this.onChanged,
    super.key,
  }) : assert(min < max && value >= min && value <= max),
       assert(step == null || step > 0),
       variant = SliderVariant.primary,
       isRange = false,
       rangeMin = null,
       rangeMax = null,
       onRangeChanged = null;

  const ArcaneSlider.success({
    required this.value,
    this.min = 0,
    this.max = 100,
    this.step,
    this.id,
    this.label,
    this.ariaLabel,
    this.ariaValueText,
    this.showBounds = true,
    this.showValue = true,
    this.valuePrefix,
    this.valueSuffix,
    this.valueDecimals = 0,
    this.labelHeight,
    this.size = ComponentSize.md,
    this.showSteps = false,
    this.disabled = false,
    this.onChanged,
    super.key,
  }) : assert(min < max && value >= min && value <= max),
       assert(step == null || step > 0),
       variant = SliderVariant.success,
       isRange = false,
       rangeMin = null,
       rangeMax = null,
       onRangeChanged = null;

  const ArcaneSlider.warning({
    required this.value,
    this.min = 0,
    this.max = 100,
    this.step,
    this.id,
    this.label,
    this.ariaLabel,
    this.ariaValueText,
    this.showBounds = true,
    this.showValue = true,
    this.valuePrefix,
    this.valueSuffix,
    this.valueDecimals = 0,
    this.labelHeight,
    this.size = ComponentSize.md,
    this.showSteps = false,
    this.disabled = false,
    this.onChanged,
    super.key,
  }) : assert(min < max && value >= min && value <= max),
       assert(step == null || step > 0),
       variant = SliderVariant.warning,
       isRange = false,
       rangeMin = null,
       rangeMax = null,
       onRangeChanged = null;

  const ArcaneSlider.error({
    required this.value,
    this.min = 0,
    this.max = 100,
    this.step,
    this.id,
    this.label,
    this.ariaLabel,
    this.ariaValueText,
    this.showBounds = true,
    this.showValue = true,
    this.valuePrefix,
    this.valueSuffix,
    this.valueDecimals = 0,
    this.labelHeight,
    this.size = ComponentSize.md,
    this.showSteps = false,
    this.disabled = false,
    this.onChanged,
    super.key,
  }) : assert(min < max && value >= min && value <= max),
       assert(step == null || step > 0),
       variant = SliderVariant.error,
       isRange = false,
       rangeMin = null,
       rangeMax = null,
       onRangeChanged = null;

  String format(double number) =>
      '${valuePrefix ?? ""}${number.toStringAsFixed(valueDecimals)}${valueSuffix ?? ""}';

  double snap(double number) {
    final interval = step;
    if (interval == null) return number.clamp(min, max);
    // Match range input step bases, including ranges with negative minima.
    final position = ((number - min) / interval).round();
    final last = ((max - min) / interval + 1e-9).floor();
    return (min + position.clamp(0, last) * interval).clamp(min, max);
  }

  void change(double next) {
    if (!disabled && !isRange) onChanged?.call(snap(next));
  }

  void changeRange(double lower, double upper) {
    if (disabled || !isRange || onRangeChanged == null) return;
    final a = snap(lower);
    final b = snap(upper);
    if (a <= b) {
      onRangeChanged!(a, b);
    } else if (lower != effectiveMin) {
      onRangeChanged!(b, b);
    } else {
      onRangeChanged!(a, a);
    }
  }

  String get name => ariaLabel ?? label ?? 'Value';
  double get thickness => switch (size) {
    ComponentSize.sm => 2,
    ComponentSize.md => 4,
    ComponentSize.lg => 6,
  };
  int color(Palette palette) => palette.fill(switch (variant) {
    SliderVariant.primary => ButtonVariant.primary,
    SliderVariant.success => ButtonVariant.success,
    SliderVariant.warning => ButtonVariant.warning,
    SliderVariant.error => ButtonVariant.destructive,
  });
  int? get divisions {
    if (step == null) return null;
    final count = (max - min) / step!;
    if (!count.isFinite ||
        count < 1 ||
        count > 10000 ||
        (count.round() - count).abs() > 1e-8) {
      return null;
    }
    return count.round();
  }

  @override
  Widget build(BuildContext context) =>
      MeterFace.slider(context.theme, this)?.sliderLayout(this) ??
      Collection(
        gap: 4,
        children: [
          if (label != null) Text(label!),
          SliderTrack(this),
          if (showValue)
            Text(
              isRange
                  ? '${format(effectiveMin)} – ${format(effectiveMax)}'
                  : format(effectiveValue),
            )
          else if (showBounds && label == null)
            Text('${format(min)} – ${format(max)}'),
        ],
      );
}

class SliderTrack extends Widget {
  final ArcaneSlider slider;
  const SliderTrack(this.slider, {super.key});
}

enum ProgressVariant { primary, success, warning, error, info }

class ArcaneProgressBar extends StatelessWidget {
  final String label;
  final double value;
  final bool showValue, indeterminate;
  final ComponentSize size;
  final ProgressVariant variant;
  final Color? trackColor, indicatorColor;
  const ArcaneProgressBar({
    required this.value,
    this.label = 'Progress',
    this.size = ComponentSize.md,
    this.variant = ProgressVariant.primary,
    this.indeterminate = false,
    this.showValue = false,
    this.trackColor,
    this.indicatorColor,
    super.key,
  });

  const ArcaneProgressBar.standard({
    required this.value,
    this.label = 'Progress',
    this.size = ComponentSize.md,
    this.showValue = false,
    super.key,
  }) : variant = ProgressVariant.primary,
       indeterminate = false,
       trackColor = null,
       indicatorColor = null;

  const ArcaneProgressBar.success({
    required this.value,
    this.label = 'Progress',
    this.size = ComponentSize.md,
    this.showValue = false,
    super.key,
  }) : variant = ProgressVariant.success,
       indeterminate = false,
       trackColor = null,
       indicatorColor = null;

  const ArcaneProgressBar.warning({
    required this.value,
    this.label = 'Progress',
    this.size = ComponentSize.md,
    this.showValue = false,
    super.key,
  }) : variant = ProgressVariant.warning,
       indeterminate = false,
       trackColor = null,
       indicatorColor = null;

  const ArcaneProgressBar.error({
    required this.value,
    this.label = 'Progress',
    this.size = ComponentSize.md,
    this.showValue = false,
    super.key,
  }) : variant = ProgressVariant.error,
       indeterminate = false,
       trackColor = null,
       indicatorColor = null;

  int indicator(Palette palette) =>
      indicatorColor?.value ??
      palette.progressInk(
        palette.fill(switch (variant) {
          ProgressVariant.primary => ButtonVariant.primary,
          ProgressVariant.success => ButtonVariant.success,
          ProgressVariant.warning => ButtonVariant.warning,
          ProgressVariant.error => ButtonVariant.destructive,
          ProgressVariant.info => ButtonVariant.info,
        }),
      );

  @override
  Widget build(BuildContext context) {
    final amount = value.clamp(0.0, 1.0);
    final face = MeterFace.resolve(context.theme);
    if (face != null &&
        size == ComponentSize.md &&
        !indeterminate &&
        trackColor == null &&
        indicatorColor == null &&
        variant == ProgressVariant.primary) {
      return MeterBar(face, value: amount, label: label, showValue: showValue);
    }
    return Collection(
      gap: 4,
      children: [
        ProgressBar(
          label: label,
          value: amount,
          indeterminate: indeterminate,
          indicatorColor: indicator(context.theme.colors),
          trackColor: trackColor?.value,
          height: switch (size) {
            ComponentSize.sm => 4,
            ComponentSize.md => 8,
            ComponentSize.lg => 12,
          },
        ),
        if (showValue && !indeterminate) Text('${(amount * 100).round()}%'),
      ],
    );
  }
}

class ArcaneCircularProgress extends Widget {
  final double value, size, strokeWidth;
  final Color? fillColor, trackColor;
  final String? label;
  final bool showPercentage;
  const ArcaneCircularProgress({
    required this.value,
    this.size = 64,
    this.strokeWidth = 6,
    this.fillColor,
    this.trackColor,
    this.label,
    this.showPercentage = true,
    super.key,
  }) : assert(size > 0 && strokeWidth > 0 && strokeWidth < size / 2);
  double get amount => value.clamp(0.0, 1.0);
  String get percentage => '${(amount * 100).round()}%';
}

/// Indeterminate activity. Hosts announce the label without a percentage.
class ArcaneLoadingSpinner extends Widget {
  final double? size;
  final Color? color;
  final String label;
  const ArcaneLoadingSpinner({
    this.size,
    this.color,
    this.label = 'Loading',
    super.key,
  }) : assert(size == null || (size > 0 && size < double.infinity)),
       assert(label != '');

  double get diameter => size ?? 24;
}

class ArcaneSpinner extends ArcaneLoadingSpinner {
  const ArcaneSpinner({super.size, super.color, super.label, super.key});
}

enum KbdStyle { raised, flat, outline }

/// A displayed shortcut. Keyboard event handling belongs to the control.
class ArcaneKbd extends Widget {
  final String? keyText;
  final List<String>? keys;
  final String separator;
  final KbdStyle variant;
  final ComponentSize size;

  const ArcaneKbd(
    String this.keyText, {
    this.variant = KbdStyle.raised,
    this.size = ComponentSize.md,
    super.key,
  }) : keys = null,
       separator = '+';

  const ArcaneKbd.combo(
    List<String> this.keys, {
    this.separator = '+',
    this.variant = KbdStyle.raised,
    this.size = ComponentSize.md,
    super.key,
  }) : keyText = null;

  factory ArcaneKbd.shortcut(
    String shortcut, {
    KbdStyle variant = KbdStyle.raised,
    ComponentSize size = ComponentSize.md,
    Key? key,
  }) {
    final value = shortcut.trim();
    final plus = value.endsWith('+');
    final parts = (plus ? value.substring(0, value.length - 1) : value)
        .split('+')
        .map((key) => key.trim())
        .where((key) => key.isNotEmpty);
    return ArcaneKbd.combo(
      List.unmodifiable([...parts, if (plus) '+']),
      variant: variant,
      size: size,
      key: key,
    );
  }

  List<String> get parts => keys ?? [keyText!];
  String get label => parts.join(separator.isEmpty ? ' ' : ' $separator ');
  double get fontSize => switch (size) {
    ComponentSize.sm => 12,
    ComponentSize.md => 14,
    ComponentSize.lg => 16,
  };
}
