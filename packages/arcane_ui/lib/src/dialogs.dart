import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/overlay.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/time.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';
import 'package:characters/characters.dart';

/// Keep edits local until the user makes one explicit decision. Reopening
/// starts from the caller's latest value. A new key replaces a live draft.
abstract class _EditDialog<T> extends StatefulWidget {
  final String title, confirmText, cancelText;
  final String? description;
  final VoidCallback? onCancel;
  final ValueChanged<T>? onConfirm;
  final bool isOpen;
  final List<Widget>? actions;
  const _EditDialog({
    required this.title,
    required this.onConfirm,
    this.onCancel,
    this.isOpen = true,
    this.description,
    this.confirmText = 'Done',
    this.cancelText = 'Cancel',
    this.actions,
    super.key,
  });
  Object get identity => title;
  T initial();
  Widget editor(T value, ValueChanged<T> change, VoidCallback submit);
  bool valid(T value) => true;
  bool get destructive => false;
  @override
  State<_EditDialog<T>> createState() => _EditDialogState<T>();
}

class _EditDialogState<T> extends State<_EditDialog<T>> {
  late T value;
  bool open = false;
  int session = 0;
  void reset() {
    session++;
    open = widget.isOpen;
    value = widget.initial();
  }

  @override
  void initState() => reset();
  @override
  void didUpdateWidget(_EditDialog<T> previous) {
    if (previous.isOpen != widget.isOpen ||
        previous.identity != widget.identity) {
      reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = session;
    bool active() => mounted && open && current == session;
    void finish(bool confirm) {
      if (!active() ||
          confirm && (!widget.valid(value) || widget.onConfirm == null)) {
        return;
      }
      final result = value;
      setState(() => open = false);
      if (confirm) {
        widget.onConfirm!(result);
      } else {
        widget.onCancel?.call();
      }
    }

    void submit() => finish(true);
    void cancel() => finish(false);
    void change(T next) {
      if (active()) setState(() => value = next);
    }

    return ArcaneDialog(
      isOpen: open,
      title: widget.title,
      showCloseButton: false,
      onClose: cancel,
      child: open
          ? Collection(
              key: ValueKey(current),
              children: [
                if (widget.description != null) Text.body(widget.description!),
                widget.editor(value, change, submit),
              ],
            )
          : null,
      actions: [
        Button.outline(label: widget.cancelText, onPressed: cancel),
        Button(
          label: widget.confirmText,
          variant: widget.destructive
              ? ButtonVariant.destructive
              : ButtonVariant.primary,
          onPressed: open && widget.valid(value) && widget.onConfirm != null
              ? submit
              : null,
        ),
        ...?widget.actions,
      ],
    );
  }
}

class DialogText extends _EditDialog<String> {
  final Widget descriptionWidget;
  final Widget? placeholder;
  final bool obscureText;
  final String? initialValue;
  final int maxLines;
  final int? minLines, maxLength;
  final TextInputType keyboardType;
  const DialogText({
    required super.title,
    required ValueChanged<String> super.onConfirm,
    super.description,
    this.descriptionWidget = const SizedBox.shrink(),
    super.confirmText,
    super.cancelText,
    this.placeholder,
    this.obscureText = false,
    this.initialValue,
    super.actions,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.keyboardType = TextInputType.text,
    super.isOpen,
    super.onCancel,
    super.key,
  }) : assert(maxLines > 0),
       assert(minLines == null || (minLines > 0 && minLines <= maxLines)),
       assert(maxLength == null || maxLength > 0);

  @override
  String initial() => initialValue ?? '';

  @override
  bool valid(String value) =>
      maxLength == null || value.characters.length <= maxLength!;

  @override
  Widget editor(
    String value,
    ValueChanged<String> change,
    VoidCallback submit,
  ) {
    final secret = obscureText || keyboardType == TextInputType.password;
    final hint = placeholder is Text ? (placeholder as Text).data : null;
    final error = valid(value) ? null : 'Use at most $maxLength characters';
    return Collection(
      gap: 8,
      children: [
        descriptionWidget,
        if (placeholder != null && hint == null && value.isEmpty) placeholder!,
        if (maxLines > 1 && !secret)
          TextArea(
            label: title,
            value: value,
            rows: minLines == null
                ? maxLines
                : value.split('\n').length.clamp(minLines!, maxLines),
            placeholder: hint,
            error: error,
            onChanged: change,
          )
        else
          TextInput(
            label: title,
            value: value,
            type: secret ? TextInputType.password : keyboardType,
            error: error,
            placeholder: hint,
            onChanged: change,
            onSubmitted: (text) {
              change(text);
              submit();
            },
          ),
      ],
    );
  }
}

class DialogEmail extends DialogText {
  const DialogEmail({
    required super.title,
    required super.onConfirm,
    super.description,
    super.initialValue,
    super.isOpen,
    super.onCancel,
    super.key,
  }) : super(keyboardType: TextInputType.email);
}

class ConfirmText extends _EditDialog<String> {
  final String confirmPhrase;
  const ConfirmText({
    required super.title,
    required this.confirmPhrase,
    super.description,
    super.onConfirm,
    super.onCancel,
    super.isOpen,
    super.key,
  }) : super(confirmText: 'Confirm');
  @override
  Object get identity => (title, confirmPhrase);
  @override
  bool get destructive => true;
  @override
  String initial() => '';
  @override
  bool valid(String value) =>
      confirmPhrase.trim().isNotEmpty && value == confirmPhrase;
  @override
  Widget editor(
    String value,
    ValueChanged<String> change,
    VoidCallback submit,
  ) => TextInput(
    label: 'Type $confirmPhrase to continue.',
    value: value,
    onChanged: change,
  );
}

class DialogDate extends _EditDialog<DateTime?> {
  final DateTime? value;
  const DialogDate({
    required super.title,
    required ValueChanged<DateTime?> super.onConfirm,
    this.value,
    super.description,
    super.isOpen,
    super.onCancel,
    super.key,
  });
  @override
  DateTime? initial() => value;
  @override
  Widget editor(
    DateTime? draft,
    ValueChanged<DateTime?> change,
    VoidCallback submit,
  ) => Collection(
    children: [
      ArcaneCalendar(selected: draft, onSelect: change),
      if (draft != null)
        Button.ghost(label: 'Clear', onPressed: () => change(null)),
    ],
  );
}

class DialogDateRange extends _EditDialog<DateRange?> {
  final DateRange? value;
  const DialogDateRange({
    required super.title,
    required ValueChanged<DateRange?> super.onConfirm,
    this.value,
    super.isOpen,
    super.onCancel,
    super.key,
  });
  @override
  DateRange? initial() => value;
  @override
  bool valid(DateRange? value) => value != null;
  @override
  Widget editor(
    DateRange? draft,
    ValueChanged<DateRange?> change,
    VoidCallback submit,
  ) => ArcaneCalendar(
    mode: CalendarMode.range,
    selectedRange: draft,
    onRangeSelect: change,
    onRangeStart: (_) => change(null),
  );
}

class DialogDateMulti extends _EditDialog<List<DateTime>> {
  final List<DateTime> values;
  const DialogDateMulti({
    required super.title,
    required ValueChanged<List<DateTime>> super.onConfirm,
    this.values = const [],
    super.isOpen,
    super.onCancel,
    super.key,
  });
  @override
  List<DateTime> initial() => List.unmodifiable(values);
  @override
  Widget editor(
    List<DateTime> draft,
    ValueChanged<List<DateTime>> change,
    VoidCallback submit,
  ) => Collection(
    children: [
      ArcaneCalendar(
        month: values.firstOrNull,
        selected: draft.lastOrNull,
        onSelect: (day) {
          if (!draft.any(
            (d) =>
                d.year == day.year && d.month == day.month && d.day == day.day,
          )) {
            change(List.unmodifiable([...draft, day]));
          }
        },
      ),
      for (final (index, day) in draft.indexed)
        Button.outline(
          label: 'Remove ${calendarDateLabel(day)}',
          onPressed: () =>
              change(List.unmodifiable([...draft]..removeAt(index))),
        ),
    ],
  );
}

class DialogTime extends _EditDialog<TimeOfDay?> {
  final TimeOfDay? value;
  const DialogTime({
    required super.title,
    required ValueChanged<TimeOfDay?> super.onConfirm,
    this.value,
    super.isOpen,
    super.onCancel,
    super.key,
  });
  @override
  TimeOfDay? initial() => value;
  @override
  Widget editor(
    TimeOfDay? draft,
    ValueChanged<TimeOfDay?> change,
    VoidCallback submit,
  ) => Collection(
    children: [
      if (draft == null)
        Button.outline(
          label: 'Select time',
          onPressed: () => change(TimeOfDay.now().copyWith(second: 0)),
        )
      else ...[
        timeFields(draft, change, showSeconds: (value?.second ?? 0) != 0),
        Button.ghost(label: 'Clear', onPressed: () => change(null)),
      ],
    ],
  );
}
