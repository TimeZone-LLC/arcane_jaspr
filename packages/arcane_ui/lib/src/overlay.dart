import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/panel_extent.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/selection.dart' show ChoiceTrigger, PickerFace;
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

export 'package:arcane_ui/src/panel_extent.dart';

enum PanelPlacement {
  center,
  bottom,
  right,
  top,
  left,
  start,
  end;

  bool get side => switch (this) {
    left || right || start || end => true,
    _ => false,
  };
}

/// Start and end follow text direction. Left and right stay on a fixed edge.
enum SheetPosition { bottom, top, end, start, left, right }

enum DrawerPosition { left, right, top, bottom }

enum SheetSize {
  auto(null, null),
  sm(320, .3),
  md(440, .5),
  lg(600, .7),
  xl(800, .9),
  full(double.infinity, 1);

  final double? sideWidth, heightFraction;
  const SheetSize(this.sideWidth, this.heightFraction);
}

enum DrawerSize {
  sm(320, .3),
  md(400, .5),
  lg(540, .7),
  xl(720, .9),
  full(double.infinity, 1);

  final double sideWidth, heightFraction;
  const DrawerSize(this.sideWidth, this.heightFraction);
}

class Panel extends Widget {
  final bool isOpen, barrierDismissible;
  final String? id;
  final bool escapeCloses, focusTrap, restoreFocus, alert;
  final Widget content;
  final bool showBackdrop, showDragHandle;
  final PanelExtent? width, height;
  final String label;
  final PanelPlacement placement;
  final VoidCallback? onClose;
  final double maxWidth;
  final bool? animate;
  MotionTiming entrance(ArcaneTheme theme) {
    if (!(animate ?? (theme.motion != null))) return MotionTiming.none;
    final timings = theme.transitions;
    return placement == PanelPlacement.center ? timings.slow : timings.slower;
  }

  const Panel({
    this.animate,
    required this.content,
    this.showBackdrop = true,
    this.showDragHandle = false,
    this.width,
    this.height,
    required this.placement,
    required this.label,
    required this.isOpen,
    required this.onClose,
    this.id,
    this.escapeCloses = true,
    this.focusTrap = true,
    this.restoreFocus = true,
    this.alert = false,
    this.barrierDismissible = true,
    this.maxWidth = 500,
    super.key,
  });
}

class ArcaneDialog extends StatelessWidget {
  final bool isOpen, showCloseButton, barrierDismissible;

  /// Override dismissal in a window title bar independently of the fallback
  /// footer action. A prompt can already have a Cancel action in its footer.
  final bool? showTitleCloseButton;
  final String? title, id;
  final bool escapeCloses, focusTrap, restoreFocus, alert;
  final Widget? child;
  final List<Widget>? children, actions;
  final VoidCallback? onClose;
  final double maxWidth;
  final bool? animate;
  const ArcaneDialog({
    this.animate,
    this.isOpen = false,
    this.title,
    this.child,
    this.children,
    this.actions,
    this.onClose,
    this.showCloseButton = true,
    this.showTitleCloseButton,
    this.maxWidth = 500,
    this.id,
    this.escapeCloses = true,
    this.focusTrap = true,
    this.restoreFocus = true,
    this.alert = false,
    this.barrierDismissible = true,
    super.key,
  }) : assert(child == null || children == null);
  PanelPlacement get placement => PanelPlacement.center;
  String get defaultLabel => 'Dialog';
  bool get showBackdrop => true;
  bool get showDragHandle => false;
  PanelExtent? get panelWidth => null;
  PanelExtent? get panelHeight => null;
  Widget? get heading => title == null ? null : Text(title!, heading: true);

  @override
  Widget build(BuildContext context) => Panel(
    animate: animate,
    id: id,
    escapeCloses: escapeCloses,
    focusTrap: focusTrap,
    restoreFocus: restoreFocus,
    alert: alert,
    isOpen: isOpen,
    placement: placement,
    showBackdrop: showBackdrop,
    showDragHandle: showDragHandle && !placement.side,
    width: panelWidth,
    height: panelHeight,
    label: title ?? defaultLabel,
    onClose: onClose,
    barrierDismissible: barrierDismissible,
    maxWidth: maxWidth,
    content: buildContent(),
  );

  Widget buildContent() => Collection(
    children: [
      ?heading,
      ?child,
      ...?children,
      if (actions != null || showCloseButton)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...?actions,
            if (showCloseButton)
              Button.outline(label: 'Close', onPressed: onClose),
          ],
        ),
    ],
  );
}

abstract class _EdgePanel extends ArcaneDialog {
  final Widget? header, footer;
  @override
  final bool showBackdrop;
  const _EdgePanel({
    required super.isOpen,
    required Widget super.child,
    super.id,
    super.title,
    super.onClose,
    super.showCloseButton,
    super.maxWidth = double.infinity,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    this.header,
    this.footer,
    this.showBackdrop = true,
    bool closeOnBackdropClick = true,
    super.key,
  }) : super(barrierDismissible: closeOnBackdropClick);

  bool get closeOnBackdropClick => barrierDismissible;
  String? get description => null;

  @override
  Widget buildContent() => Collection(
    children: [
      ?header,
      if (description != null) Text(description!),
      super.buildContent(),
      ?footer,
    ],
  );
}

class ArcaneSheet extends _EdgePanel {
  final SheetPosition position;
  final SheetSize size;
  final Widget? titleTrailing;
  @override
  final String? description;
  @override
  final bool showDragHandle;

  const ArcaneSheet({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.position = SheetPosition.bottom,
    this.size = SheetSize.auto,
    super.title,
    this.description,
    this.titleTrailing,
    super.maxWidth = double.infinity,
    this.showDragHandle = true,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = true,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  });

  const ArcaneSheet.bottom({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.size = SheetSize.auto,
    super.title,
    this.description,
    this.titleTrailing,
    super.maxWidth = double.infinity,
    this.showDragHandle = true,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = false,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  }) : position = SheetPosition.bottom;

  const ArcaneSheet.top({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.size = SheetSize.auto,
    super.title,
    this.description,
    this.titleTrailing,
    super.maxWidth = double.infinity,
    this.showDragHandle = false,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = true,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  }) : position = SheetPosition.top;

  const ArcaneSheet.end({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.size = SheetSize.md,
    super.title,
    this.description,
    this.titleTrailing,
    super.maxWidth = double.infinity,
    this.showDragHandle = false,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = true,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  }) : position = SheetPosition.end;

  @override
  PanelPlacement get placement => PanelPlacement.values.byName(position.name);
  @override
  String get defaultLabel => 'Sheet';
  @override
  PanelExtent? get panelWidth =>
      placement.side ? PanelExtent.pixels(size.sideWidth ?? 500) : null;
  @override
  PanelExtent? get panelHeight => placement.side
      ? const PanelExtent.fraction(1)
      : size.heightFraction == null
      ? null
      : PanelExtent.fraction(size.heightFraction!);
  @override
  Widget? get heading {
    final label = super.heading;
    if (titleTrailing == null) return label;
    if (label == null) return titleTrailing;
    return Row(
      spacing: 8,
      children: [
        Expanded(child: label),
        titleTrailing!,
      ],
    );
  }
}

class ArcaneDrawer extends _EdgePanel {
  final DrawerPosition position;
  final DrawerSize size;
  final String? width, height;

  const ArcaneDrawer({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.position = DrawerPosition.right,
    this.size = DrawerSize.md,
    this.width,
    this.height,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = true,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  });

  const ArcaneDrawer.right({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.size = DrawerSize.md,
    this.width,
    this.height,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = true,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  }) : position = DrawerPosition.right;

  const ArcaneDrawer.left({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.size = DrawerSize.md,
    this.width,
    this.height,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = true,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  }) : position = DrawerPosition.left;

  const ArcaneDrawer.bottom({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.size = DrawerSize.md,
    this.width,
    this.height,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = false,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  }) : position = DrawerPosition.bottom;

  @override
  PanelPlacement get placement => PanelPlacement.values.byName(position.name);
  @override
  String get defaultLabel => 'Drawer';
  @override
  PanelExtent get panelWidth =>
      PanelExtent.parse(width) ??
      (placement.side
          ? PanelExtent.pixels(size.sideWidth)
          : const PanelExtent.fraction(1));
  @override
  PanelExtent get panelHeight =>
      PanelExtent.parse(height) ??
      PanelExtent.fraction(placement.side ? 1 : size.heightFraction);
}

enum DatePickerSize { sm, md, lg }

class ArcaneDatePicker extends StatefulWidget {
  final CalendarMode mode;
  final DatePickerSize size;
  final DateRange? rangeValue;
  final ValueChanged<DateRange?>? onRangeChanged;
  final DateTime? value, minDate, maxDate;
  final String? label, placeholder, error;
  final String Function(DateTime)? formatDate;
  final bool Function(DateTime)? disabledDates;
  final bool disabled, clearable;
  final ValueChanged<DateTime?>? onChanged;
  final String? id, displayText;
  final bool? isOpen;
  final VoidCallback? onToggle, onClear;
  final ValueChanged<DateTime>? onSelect;
  final ValueChanged<DateRange>? onRangeSelect;
  final ArcaneCalendar? calendar;

  /// The parent owns the panel and visible text. An explicit calendar owns
  /// its own navigation and selection callbacks.
  const ArcaneDatePicker.controlled({
    this.id,
    this.value,
    this.label,
    this.placeholder,
    this.minDate,
    this.maxDate,
    this.disabled = false,
    this.error,
    this.clearable = true,
    this.size = DatePickerSize.md,
    this.mode = CalendarMode.single,
    this.rangeValue,
    bool this.isOpen = false,
    String this.displayText = 'Select date...',
    this.onToggle,
    this.onSelect,
    this.onRangeSelect,
    this.onClear,
    this.calendar,
    super.key,
  }) : onChanged = null,
       onRangeChanged = null,
       formatDate = null,
       disabledDates = null;

  const ArcaneDatePicker({
    this.id,
    this.mode = CalendarMode.single,
    this.rangeValue,
    this.onRangeChanged,
    this.size = DatePickerSize.md,
    this.value,
    this.minDate,
    this.maxDate,
    this.label,
    this.placeholder,
    this.error,
    this.formatDate,
    this.disabledDates,
    this.disabled = false,
    this.clearable = true,
    this.onChanged,
    super.key,
  }) : displayText = null,
       isOpen = null,
       onToggle = null,
       onClear = null,
       onSelect = null,
       onRangeSelect = null,
       calendar = null;
  const ArcaneDatePicker.range({
    this.id,
    this.rangeValue,
    this.onRangeChanged,
    this.label,
    this.placeholder,
    this.formatDate,
    this.minDate,
    this.maxDate,
    this.disabledDates,
    this.disabled = false,
    this.error,
    this.clearable = true,
    this.size = DatePickerSize.md,
    super.key,
  }) : displayText = null,
       isOpen = null,
       onToggle = null,
       onClear = null,
       onSelect = null,
       onRangeSelect = null,
       calendar = null,
       mode = CalendarMode.range,
       value = null,
       onChanged = null;

  @override
  State<ArcaneDatePicker> createState() => _DatePickerState();
}

/// The web adapter anchors the calendar to this trigger. Other hosts can
/// render the collection unchanged, including the modal dialog.
class DatePickerControl extends Collection {
  const DatePickerControl._({required super.children, required super.gap});

  ChoiceTrigger get trigger => children.whereType<ChoiceTrigger>().first;
  ArcaneDialog get panel => children.last as ArcaneDialog;
}

class _DatePickerState extends State<ArcaneDatePicker> {
  bool open = false;
  bool get range => widget.mode == CalendarMode.range;
  bool get enabled =>
      !widget.disabled &&
      (widget.isOpen != null
          ? widget.onToggle != null
          : range
          ? widget.onRangeChanged != null
          : widget.onChanged != null);

  @override
  void didUpdateWidget(ArcaneDatePicker previous) {
    if (!enabled || previous.mode != widget.mode || previous.isOpen != null) {
      open = false;
    }
  }

  void close() => setState(() => open = false);

  void select({DateTime? date, DateRange? span}) {
    close();
    if (range) {
      widget.onRangeChanged?.call(span);
    } else {
      widget.onChanged?.call(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final format = w.formatDate ?? calendarDateLabel;
    final date = w.value;
    final span = w.rangeValue;
    final chosen = range ? span != null : date != null;
    final controlled = w.isOpen != null;
    final visible = !w.disabled && (w.isOpen ?? open);
    bool current() =>
        mounted &&
        identical(widget, w) &&
        !w.disabled &&
        (w.isOpen ?? open) == visible;
    void toggle() {
      if (!current() || !enabled) return;
      if (controlled) {
        w.onToggle!();
      } else {
        setState(() => open = !open);
      }
    }

    final text =
        w.displayText ??
        (range
            ? (span == null
                  ? w.placeholder ?? 'Select date range...'
                  : '${format(span.start)} - ${format(span.end)}')
            : (date == null
                  ? w.placeholder ?? 'Select date...'
                  : format(date)));
    void clear() {
      if (!current()) return;
      if (controlled) {
        w.onClear?.call();
      } else {
        select();
      }
    }

    final canClear =
        w.clearable && chosen && (!controlled || w.onClear != null);
    final size = ButtonSize.values.byName(w.size.name);
    final face = PickerFace.resolve(
      context.theme,
      size,
      w.label,
      date: true,
      clear: enabled && canClear ? clear : null,
    );
    return DatePickerControl._(
      gap: face == null ? 6 : 0,
      children: [
        if (face == null && w.label != null) Text(w.label!),
        ChoiceTrigger(
          face: face,
          dialogId: w.id,
          expanded: visible,
          label: text,
          semanticLabel: w.label == null ? text : '${w.label}, $text',
          size: size,
          disabled: !enabled,
          onPressed: toggle,
        ),
        if (face?.clear == null && controlled && canClear)
          Button.ghost(
            label: 'Clear date',
            disabled: w.disabled,
            onPressed: clear,
          ),
        if (w.error != null) Text(w.error!),
        ArcaneDialog(
          id: w.id,
          isOpen: visible,
          title: w.label ?? (range ? 'Choose date range' : 'Choose date'),
          onClose: enabled ? toggle : null,
          actions: [
            if (!controlled && w.clearable && chosen)
              Button.ghost(
                label: 'Clear',
                onPressed: () {
                  if (visible && current()) select();
                },
              ),
          ],
          child:
              w.calendar ??
              ArcaneCalendar(
                mode: w.mode,
                selected: date,
                selectedRange: span,
                minDate: w.minDate,
                maxDate: w.maxDate,
                disabledDates: w.disabledDates,
                onSelect: controlled && w.onSelect == null
                    ? null
                    : (day) {
                        if (!visible || !current()) return;
                        if (controlled) {
                          w.onSelect!(day);
                        } else {
                          select(date: day);
                        }
                      },
                onRangeSelect: controlled && w.onRangeSelect == null
                    ? null
                    : (dates) {
                        if (!visible || !current()) return;
                        if (controlled) {
                          w.onRangeSelect!(dates);
                        } else {
                          select(span: dates);
                        }
                      },
              ),
        ),
      ],
    );
  }
}

class ActionSheetItem {
  final String label;
  final String? icon;
  final bool destructive, disabled, closeOnTap;
  final VoidCallback? onTap;
  final Widget? trailing;
  const ActionSheetItem({
    required this.label,
    this.icon,
    this.destructive = false,
    this.disabled = false,
    this.onTap,
    this.closeOnTap = true,
    this.trailing,
  });
}

class ArcaneActionSheet extends StatelessWidget {
  final bool isOpen, showCancel;
  final List<ActionSheetItem> actions;
  final VoidCallback? onClose;
  final String? title, message;
  final String cancelLabel;
  const ArcaneActionSheet({
    required this.isOpen,
    required this.actions,
    this.onClose,
    this.title,
    this.message,
    this.showCancel = true,
    this.cancelLabel = 'Cancel',
    super.key,
  });
  @override
  Widget build(BuildContext context) => ArcaneSheet(
    title: title,
    description: message,
    isOpen: isOpen,
    onClose: onClose,
    showCloseButton: false,
    child: Collection(
      gap: 8,
      children: [
        for (final action in actions)
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Button(
                  label: [
                    if (action.icon != null) action.icon!,
                    action.label,
                  ].join(' '),
                  variant: action.destructive
                      ? ButtonVariant.destructive
                      : ButtonVariant.secondary,
                  disabled: action.disabled,
                  onPressed: () {
                    action.onTap?.call();
                    if (action.closeOnTap) onClose?.call();
                  },
                ),
              ),
              ?action.trailing,
            ],
          ),
        if (showCancel) Button.outline(label: cancelLabel, onPressed: onClose),
      ],
    ),
  );
}
