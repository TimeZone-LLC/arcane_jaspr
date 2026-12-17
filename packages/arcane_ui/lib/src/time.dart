import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/fields.dart';
import 'package:arcane_ui/src/overlay.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

String _two(int number) => number.toString().padLeft(2, '0');

/// Wall clock time independent of date and time zone.
class TimeOfDay {
  final int hour, minute, second;
  const TimeOfDay({required this.hour, required this.minute, this.second = 0})
    : assert(hour >= 0 && hour < 24),
      assert(minute >= 0 && minute < 60),
      assert(second >= 0 && second < 60);
  factory TimeOfDay.now() => TimeOfDay.fromDateTime(DateTime.now());
  factory TimeOfDay.fromDateTime(DateTime dateTime) => TimeOfDay(
    hour: dateTime.hour,
    minute: dateTime.minute,
    second: dateTime.second,
  );
  int get hourOfPeriod => hour % 12 == 0 ? 12 : hour % 12;
  bool get isPM => hour >= 12;
  String format({bool use24Hour = false, bool showSeconds = false}) {
    final clock = '${_two(use24Hour ? hour : hourOfPeriod)}:${_two(minute)}';
    final seconds = showSeconds ? ':${_two(second)}' : '';
    if (use24Hour) return '$clock$seconds';
    return '$clock$seconds ${isPM ? "PM" : "AM"}';
  }

  TimeOfDay copyWith({int? hour, int? minute, int? second}) => TimeOfDay(
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    second: second ?? this.second,
  );
  @override
  bool operator ==(Object other) =>
      other is TimeOfDay &&
      other.hour == hour &&
      other.minute == minute &&
      other.second == second;
  @override
  int get hashCode => Object.hash(hour, minute, second);
  @override
  String toString() => format();
}

class ArcaneTimePicker extends StatefulWidget {
  final TimeOfDay? value;
  final ValueChanged<TimeOfDay?>? onChanged;
  final String? label, placeholder, error;
  final bool use24Hour, disabled, clearable, showSeconds;
  final int minuteInterval;
  final ComponentSize size;
  final String? id, displayText;
  final bool? isOpen;
  final int selectedHour, selectedMinute;
  final bool isPM;
  final ValueChanged<int>? onSelectHour, onSelectMinute;
  final VoidCallback? onToggle, onTogglePeriod, onCancel, onConfirm, onClear;

  /// The caller owns the draft, including the 1–12 hour displayed in
  /// twelve-hour mode. Confirmation and cancellation are separate requests.
  const ArcaneTimePicker.controlled({
    this.id,
    required this.value,
    required String this.displayText,
    this.placeholder,
    this.label,
    this.disabled = false,
    this.error,
    this.clearable = true,
    this.size = ComponentSize.md,
    this.use24Hour = false,
    this.minuteInterval = 1,
    required bool this.isOpen,
    required this.selectedHour,
    required this.selectedMinute,
    this.isPM = false,
    this.onToggle,
    this.onClear,
    this.onSelectHour,
    this.onSelectMinute,
    this.onTogglePeriod,
    this.onCancel,
    this.onConfirm,
    super.key,
  }) : onChanged = null,
       showSeconds = false;

  const ArcaneTimePicker({
    this.id,
    this.value,
    this.onChanged,
    this.label,
    this.placeholder,
    this.use24Hour = false,
    this.minuteInterval = 1,
    this.disabled = false,
    this.error,
    this.clearable = true,
    this.showSeconds = false,
    this.size = ComponentSize.md,
    super.key,
  }) : isOpen = null,
       displayText = null,
       selectedHour = 0,
       selectedMinute = 0,
       isPM = false,
       onToggle = null,
       onClear = null,
       onSelectHour = null,
       onSelectMinute = null,
       onTogglePeriod = null,
       onCancel = null,
       onConfirm = null;
  int get step => minuteInterval.clamp(1, 60);
  bool get enabled =>
      !disabled && (isOpen == null ? onChanged != null : onToggle != null);
  @override
  State<ArcaneTimePicker> createState() => _TimePickerState();
}

class _TimePickerState extends State<ArcaneTimePicker> {
  TimeOfDay? draft;
  @override
  void didUpdateWidget(ArcaneTimePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isOpen != null ||
        !widget.enabled ||
        widget.step != oldWidget.step ||
        widget.value != oldWidget.value) {
      draft = null;
    }
  }

  void open() {
    // Delay reading the clock until activation to keep server markup stable.
    final initial =
        widget.value ??
        TimeOfDay.now().copyWith(second: widget.showSeconds ? null : 0);
    setState(
      () => draft = initial.copyWith(
        minute: initial.minute ~/ widget.step * widget.step,
      ),
    );
  }

  void close() => setState(() => draft = null);
  void commit(TimeOfDay? next) {
    if (!widget.enabled || draft == null) return;
    close();
    widget.onChanged!(next);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final label = w.label;
    final text =
        w.displayText ??
        w.value?.format(use24Hour: w.use24Hour, showSeconds: w.showSeconds) ??
        w.placeholder ??
        'Select time...';
    final time = draft;
    final controlled = w.isOpen != null;
    final visible = !w.disabled && (w.isOpen ?? time != null);
    bool current() =>
        mounted &&
        identical(widget, w) &&
        !w.disabled &&
        identical(time, draft);
    VoidCallback? guard(VoidCallback? action) => action == null
        ? null
        : () {
            if (current()) action();
          };
    ValueChanged<int>? field(ValueChanged<int>? action) => action == null
        ? null
        : (n) {
            if (current() && visible) action(n);
          };
    final cancel = guard(controlled ? w.onCancel ?? w.onToggle : close);
    return Collection(
      gap: 6,
      children: [
        if (label != null) Text(label),
        Button.outline(
          label: text,
          semanticLabel: label == null ? text : '$label, $text',
          size: ButtonSize.values.byName(w.size.name),
          disabled: !w.enabled,
          onPressed: guard(controlled ? w.onToggle : open),
        ),
        if (controlled && w.clearable && w.value != null && w.onClear != null)
          Button.ghost(
            label: 'Clear time',
            disabled: w.disabled,
            onPressed: guard(w.onClear),
          ),
        if (w.error != null) ArcaneFieldError(w.error),
        ArcaneDialog(
          id: w.id,
          isOpen: visible,
          title: label ?? 'Choose time',
          onClose: cancel,
          showCloseButton: false,
          child: !visible
              ? null
              : controlled
              ? _clockFields(
                  hour: w.selectedHour,
                  minute: w.selectedMinute,
                  pm: w.isPM,
                  use24Hour: w.use24Hour,
                  step: w.step,
                  rendererOrder: true,
                  hourChanged: field(w.onSelectHour),
                  minuteChanged: field(w.onSelectMinute),
                  toggle: guard(w.onTogglePeriod),
                )
              : time == null
              ? null
              : timeFields(
                  time,
                  (next) {
                    if (current()) setState(() => draft = next);
                  },
                  use24Hour: w.use24Hour,
                  step: w.step,
                  showSeconds: w.showSeconds,
                ),
          actions: controlled
              ? [
                  Button.outline(
                    label: 'Cancel',
                    onPressed: visible ? cancel : null,
                  ),
                  Button.primary(
                    label: 'Confirm',
                    onPressed: visible ? guard(w.onConfirm) : null,
                  ),
                ]
              : [
                  if (w.clearable && w.value != null)
                    Button.ghost(
                      label: 'Clear',
                      onPressed: guard(() => commit(null)),
                    ),
                  Button.outline(label: 'Cancel', onPressed: cancel),
                  Button.primary(
                    label: 'Set time',
                    onPressed: guard(() => commit(time)),
                  ),
                ],
        ),
      ],
    );
  }
}

/// The picker and standalone dialog use identical wall-clock controls.
Widget timeFields(
  TimeOfDay time,
  ValueChanged<TimeOfDay> change, {
  bool use24Hour = false,
  int step = 1,
  bool showSeconds = false,
}) => _clockFields(
  hour: use24Hour ? time.hour : time.hourOfPeriod,
  minute: time.minute,
  pm: time.isPM,
  use24Hour: use24Hour,
  step: step,
  hourChanged: (h) => change(
    time.copyWith(hour: use24Hour ? h : h % 12 + (time.isPM ? 12 : 0)),
  ),
  minuteChanged: (m) => change(time.copyWith(minute: m)),
  second: showSeconds ? time.second : null,
  secondChanged: (s) => change(time.copyWith(second: s)),
  toggle: () => change(time.copyWith(hour: (time.hour + 12) % 24)),
);

Widget _clockFields({
  required int hour,
  required int minute,
  required bool pm,
  required bool use24Hour,
  required int step,
  required ValueChanged<int>? hourChanged,
  required ValueChanged<int>? minuteChanged,
  required VoidCallback? toggle,
  int? second,
  ValueChanged<int>? secondChanged,
  bool rendererOrder = false,
}) {
  Widget options(
    String name,
    int value,
    Iterable<int> values,
    ValueChanged<int>? update,
  ) => ArcaneSelect(
    label: name,
    fullWidth: true,
    value: '$value',
    options: [
      for (final n in values) ArcaneSelectOption(label: _two(n), value: '$n'),
    ],
    onChanged: update == null ? null : (v) => update(int.parse(v)),
  );
  return Collection(
    children: [
      options(
        'Hour',
        hour,
        use24Hour
            ? Iterable<int>.generate(24)
            : Iterable<int>.generate(
                12,
                (i) => rendererOrder ? (i == 0 ? 12 : i) : i + 1,
              ),
        hourChanged,
      ),
      // The original renderer truncates partial intervals at the end of an hour.
      options(
        'Minute',
        minute,
        Iterable<int>.generate(
          rendererOrder ? 60 ~/ step : (60 / step).ceil(),
          (i) => i * step,
        ),
        minuteChanged,
      ),
      if (second != null)
        options('Second', second, Iterable<int>.generate(60), secondChanged),
      if (!use24Hour)
        ArcaneSelect(
          label: 'Period',
          fullWidth: true,
          value: pm ? 'PM' : 'AM',
          options: const [
            ArcaneSelectOption(label: 'AM', value: 'AM'),
            ArcaneSelectOption(label: 'PM', value: 'PM'),
          ],
          onChanged: toggle == null
              ? null
              : (period) {
                  if ((period == 'PM') != pm) toggle();
                },
        ),
    ],
  );
}

/// Durations for shared motion and scheduling.
extension DurationExtension on int {
  Duration get ms => Duration(milliseconds: this);
  Duration get seconds => Duration(seconds: this);
}
