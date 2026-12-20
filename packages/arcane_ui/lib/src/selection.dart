import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/fields.dart' show ArcaneFieldScope;
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/overlay.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

class ArcaneRadio extends StatelessWidget {
  final bool selected, disabled;
  final String? label, description;
  final ComponentSize size;
  final ColorVariant color;
  final VoidCallback? _onSelected;
  const ArcaneRadio({
    required this.selected,
    this.label,
    this.description,
    this.size = ComponentSize.md,
    this.color = ColorVariant.primary,
    this.disabled = false,
    VoidCallback? onSelected,
    VoidCallback? onTap,
    super.key,
  }) : _onSelected = onSelected ?? onTap;
  @override
  Widget build(BuildContext context) => ArcaneRadioGroup<bool>(
    value: selected,
    size: size,
    color: color,
    disabled: disabled,
    options: [
      RadioOption(
        value: true,
        label: label ?? description ?? 'Select',
        description: label == null ? null : description,
      ),
    ],
    onChanged: _onSelected == null ? null : (_) => _onSelected(),
  );
}

enum RadioGroupLayout { vertical, horizontal, grid }

enum RadioGroupVariant { standard, cards, buttons }

class RadioOption<T> {
  final T value;
  final String label;
  final String? description, id;
  final bool disabled;
  final ArcaneGlyph? icon;
  const RadioOption({
    required this.value,
    required this.label,
    this.description,
    this.disabled = false,
    this.icon,
    this.id,
  });
}

/// Hosts use the option's index for keyboard traversal. Only this contract
/// converts a selection into a domain value.
class ArcaneRadioGroup<T> extends Widget {
  final String? id;
  final List<RadioOption<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged;
  final String? name, label, helperText, error;
  final ComponentSize size;
  final ColorVariant color;
  int ink(Palette palette) => color.ink(palette);

  final RadioGroupLayout layout;
  final RadioGroupVariant variant;
  final bool disabled, required;
  final double gap;
  final int gridColumns;
  const ArcaneRadioGroup({
    this.id,
    required this.options,
    this.value,
    this.onChanged,
    this.name,
    this.label,
    this.size = ComponentSize.md,
    this.color = ColorVariant.primary,
    this.layout = RadioGroupLayout.vertical,
    this.variant = RadioGroupVariant.standard,
    this.helperText,
    this.error,
    this.disabled = false,
    this.required = false,
    this.gap = 8,
    this.gridColumns = 2,
    super.key,
  }) : assert(gap >= 0 && gridColumns > 0);

  int? get selectedIndex {
    final index = options.indexWhere((option) => option.value == value);
    return index == -1 ? null : index;
  }

  bool enabledAt(int index) =>
      !disabled &&
      onChanged != null &&
      index >= 0 &&
      index < options.length &&
      !options[index].disabled;

  void select(int? index) {
    if (index != null && enabledAt(index) && index != selectedIndex) {
      onChanged!(options[index].value);
    }
  }
}

enum CycleButtonSize {
  small(ButtonSize.sm),
  medium(ButtonSize.md),
  large(ButtonSize.lg),
  icon(ButtonSize.iconMd),
  iconSmall(ButtonSize.iconSm),
  iconLarge(ButtonSize.iconLg);

  final ButtonSize buttonSize;
  const CycleButtonSize(this.buttonSize);
}

enum CycleButtonVariant { outline, primary, secondary, ghost, destructive }

class CycleOption<T> {
  final T value;
  final String? label;
  final ArcaneGlyph? icon;
  const CycleOption({required this.value, this.label, this.icon});
}

class ArcaneCycleButton<T> extends StatelessWidget implements ButtonSource {
  final String? id;
  final List<CycleOption<T>> options;
  final T value;
  final ValueChanged<T>? onChanged;
  final CycleButtonVariant variant;
  final CycleButtonSize size;
  final bool disabled;
  const ArcaneCycleButton({
    this.id,
    required this.options,
    required this.value,
    this.onChanged,
    this.variant = CycleButtonVariant.outline,
    this.size = CycleButtonSize.medium,
    this.disabled = false,
    super.key,
  });

  @override
  Button get button {
    final index = options.indexWhere((item) => item.value == value);
    final current = index < 0 ? null : options[index];
    return Button(
      id: id,
      label: current?.label ?? (current?.icon == null ? '$value' : null),
      icon: current?.icon,
      variant: ButtonVariant.values.byName(variant.name),
      size: size.buttonSize,
      disabled:
          disabled ||
          options.isEmpty ||
          onChanged == null ||
          options.length == 1 && index == 0,
      onPressed: options.isEmpty
          ? null
          : () => onChanged?.call(options[(index + 1) % options.length].value),
    );
  }

  @override
  Widget build(BuildContext context) => options.isEmpty
      ? const SizedBox.shrink()
      : ArcaneFieldScope.bind(context, this, button);
}

class ArcaneToggleButton extends StatelessWidget implements ButtonSource {
  final String? id;
  final bool value, disabled;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final ArcaneGlyph? icon;
  final CycleButtonSize size;
  const ArcaneToggleButton({
    this.id,
    required this.value,
    this.onChanged,
    this.label,
    this.icon,
    this.size = CycleButtonSize.medium,
    this.disabled = false,
    super.key,
  });
  @override
  Button get button => Button(
    id: id,
    label: label ?? (icon == null ? 'Toggle' : null),
    icon: icon,
    pressed: value,
    variant: value ? ButtonVariant.primary : ButtonVariant.outline,
    size: size.buttonSize,
    disabled: disabled || onChanged == null,
    onPressed: () => onChanged?.call(!value),
  );

  @override
  Widget build(BuildContext context) =>
      ArcaneFieldScope.bind(context, this, button);
}

enum ToggleGroupVariant { defaultVariant, outline }

enum ToggleGroupSize { sm, md, lg }

enum ToggleGroupType { single, multiple }

class ToggleGroupItem {
  final String value;
  final Widget child;
  final bool disabled;
  const ToggleGroupItem({
    required this.value,
    required this.child,
    this.disabled = false,
  });
  factory ToggleGroupItem.text(
    String value, {
    String? label,
    bool disabled = false,
  }) => ToggleGroupItem(
    value: value,
    child: Text(label ?? value),
    disabled: disabled,
  );
}

class ArcaneToggleGroup extends StatelessWidget {
  final String? id;
  final List<ToggleGroupItem> items;
  final String? value, ariaLabel;
  final Set<String>? values;
  final ValueChanged<String?>? onChanged;
  final ValueChanged<Set<String>>? onMultiChanged;
  final ToggleGroupType type;
  final ToggleGroupVariant variant;
  final ToggleGroupSize size;
  final bool disabled, joined;

  const ArcaneToggleGroup({
    this.id,
    required this.items,
    this.value,
    this.onChanged,
    this.variant = ToggleGroupVariant.defaultVariant,
    this.size = ToggleGroupSize.md,
    this.disabled = false,
    this.joined = false,
    this.ariaLabel,
    super.key,
  }) : type = ToggleGroupType.single,
       values = null,
       onMultiChanged = null;

  const ArcaneToggleGroup.multiple({
    this.id,
    required this.items,
    this.values,
    this.onMultiChanged,
    this.variant = ToggleGroupVariant.defaultVariant,
    this.size = ToggleGroupSize.md,
    this.disabled = false,
    this.joined = false,
    this.ariaLabel,
    super.key,
  }) : type = ToggleGroupType.multiple,
       value = null,
       onChanged = null;

  /// A parent may switch modes while retaining separate selections.
  /// Only the current mode's value and callback are active.
  const ArcaneToggleGroup.controlled({
    this.id,
    required this.items,
    this.type = ToggleGroupType.single,
    this.value,
    this.values,
    this.onChanged,
    this.onMultiChanged,
    this.variant = ToggleGroupVariant.defaultVariant,
    this.size = ToggleGroupSize.md,
    this.disabled = false,
    this.joined = false,
    this.ariaLabel,
    super.key,
  });

  bool get enabled =>
      !disabled &&
      switch (type) {
        ToggleGroupType.single => onChanged != null,
        ToggleGroupType.multiple => onMultiChanged != null,
      };

  bool selected(String key) => type == ToggleGroupType.single
      ? value == key
      : values?.contains(key) ?? false;

  void toggle(String key) {
    if (!enabled || !items.any((item) => item.value == key && !item.disabled)) {
      return;
    }
    if (type == ToggleGroupType.single) {
      onChanged?.call(selected(key) ? null : key);
    } else {
      final next = {...?values};
      if (!next.add(key)) next.remove(key);
      onMultiChanged?.call(next);
    }
  }

  @override
  Widget build(BuildContext context) => ArcaneFieldScope.bind(
    context,
    this,
    ControlGroup(
      id: id,
      label: ariaLabel,
      child: Wrap(
        spacing: joined ? 0 : 8,
        runSpacing: 8,
        children: [
          for (final item in items)
            Button(
              key: ValueKey(item.value),
              child: item.child is Text || item.child is ArcaneGlyph
                  ? null
                  : item.child,
              label: item.child is Text ? (item.child as Text).data : null,
              icon: item.child is ArcaneGlyph
                  ? item.child as ArcaneGlyph
                  : null,
              pressed: selected(item.value),
              variant: selected(item.value)
                  ? ButtonVariant.primary
                  : variant == ToggleGroupVariant.outline
                  ? ButtonVariant.outline
                  : ButtonVariant.ghost,
              size: ButtonSize.values.byName(size.name),
              disabled: !enabled || item.disabled,
              onPressed: () => toggle(item.value),
            ),
        ],
      ),
    ),
  );
}

class ArcaneToggleButtonGroup extends StatelessWidget {
  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int>? onChanged;
  final ComponentSize size;
  const ArcaneToggleButtonGroup({
    required this.options,
    required this.selectedIndex,
    this.onChanged,
    this.size = ComponentSize.md,
    super.key,
  });
  @override
  Widget build(BuildContext context) => ArcaneToggleGroup(
    items: [
      for (final (i, text) in options.indexed)
        ToggleGroupItem.text('$i', label: text),
    ],
    value: '$selectedIndex',
    size: ToggleGroupSize.values.byName(size.name),
    joined: true,
    onChanged: onChanged == null
        ? null
        : (key) {
            if (key != null) onChanged!(int.parse(key));
          },
  );
}

enum ComboboxSize { sm, md, lg }

class ComboboxOption<T> {
  final T value;
  final String label;
  final String? description, group, subtitle;
  final ArcaneGlyph? icon;
  final bool disabled;
  final List<String>? keywords;
  final Widget? leading;
  const ComboboxOption({
    required this.value,
    required this.label,
    this.description,
    this.subtitle,
    this.icon,
    this.disabled = false,
    this.keywords,
    this.group,
    this.leading,
  });
}

/// Searchable, parent-owned choices. Labels need not be unique.
class Selector<T> extends StatelessWidget {
  final List<T> values;
  final String Function(T) labelBuilder;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final bool canUnselect;
  final String? placeholder, id, label;

  const Selector({
    required this.values,
    required this.labelBuilder,
    this.value,
    this.onChanged,
    this.canUnselect = false,
    this.placeholder,
    this.id,
    this.label,
    super.key,
  });

  @override
  Widget build(BuildContext context) => ArcaneCombobox<T>(
    id: id,
    label: label,
    value: value,
    placeholder: placeholder,
    clearable: canUnselect,
    disabled: onChanged == null,
    onChanged: onChanged,
    options: [
      for (final item in values)
        ComboboxOption(value: item, label: labelBuilder(item)),
    ],
  );
}

/// Metrics for a searchable select or a date field that opens a dialog.
class PickerFace {
  final FieldFace field;
  final String? caption;
  final bool date;
  final VoidCallback? clear;
  const PickerFace._(this.field, this.caption, this.date, this.clear);
  static PickerFace? resolve(
    ArcaneTheme theme,
    ButtonSize size,
    String? caption, {
    bool date = false,
    VoidCallback? clear,
  }) {
    final face = theme.fieldFace(size);
    if (face == null || size != ButtonSize.md) return null;
    return PickerFace._(face, caption, date, clear);
  }

  bool get inline => date && field.neon;
  bool get _plain => date && (field.ascii || field.classic || field.neon);
  bool get _print => field.comic || field.brutal;
  bool get _small => field.shadcn || field.minimal;
  double get height {
    if (inline) return 19;
    if (field.ascii) return 44;
    if (field.classic) return 30.4;
    if (_print) {
      return date
          ? 48
          : field.comic
          ? 44
          : 40;
    }
    return field.height;
  }

  double get gap => caption == null || inline || date && field.ascii
      ? 0
      : field.classic
      ? 4.8
      : 8;
  double get padding => inline
      ? 0
      : field.classic
      ? (date ? 6.4 : 6)
      : date && _print
      ? 16
      : 12;
  double get size => inline
      ? 13.333
      : date && field.classic
      ? 16.8
      : field.fontSize;
  int get weight => field.brutal ? 600 : field.weight;
  int get fill => field.ascii
      ? 0
      : inline
      ? 0xffefefef
      : date && _small
      ? field.palette.background
      : field.fill;
  int get edge => date && field.shadcn ? field.palette.input : field.border;
  double get labelSize => _plain || field.classic
      ? 16
      : field.comic || date && field.brutal
      ? 12
      : 14;
  double get labelLine => _plain
      ? 25.6
      : field.comic
      ? 16.8
      : field.brutal && date
      ? 20.4
      : field.classic || _small
      ? 20
      : 17.5;
  int get labelWeight => _plain
      ? 400
      : field.comic
      ? 800
      : field.brutal
      ? (date ? 600 : 700)
      : 500;
  int get labelInk =>
      date && field.brutal ? field.palette.mutedForeground : field.ink;
  double get tracking => field.comic
      ? .66
      : field.brutal
      ? (date ? .96 : .35)
      : 0;
  String get labelFont => field.brutal && date
      ? field.labelFont
      : field.ascii
      ? field.font
      : field.minimal
      ? field.labelFont
      : field.font;
  bool get uppercase => field.comic || date && field.brutal;
  double get iconSize => date ? 12 : 16;
  double get iconOpacity => !date && _small ? .5 : 1;
  int get iconInk => field.classic || date && (field.comic || field.ascii)
      ? field.ink
      : field.palette.mutedForeground;
  bool get baselineIcon => date && (_small || field.neon || field.ascii);

  String get glyph {
    if (field.ascii) return date ? (clear == null ? '▦' : '×') : '↕';
    if (date) {
      return clear == null
          ? ArcaneIcon.calendar().character
          : ArcaneIcon.x().character;
    }
    return field.classic
        ? '▼'
        : _small
        ? ArcaneIcon.chevronDown().character
        : ArcaneIcon.chevronsUpDown().character;
  }

  bool get iconFont => !field.ascii && (!field.classic || date);
}

/// A dialog trigger that the host can associate with the open panel.
class ChoiceTrigger extends Button {
  final String? dialogId, triggerId;
  final PickerFace? face;
  final bool expanded;

  const ChoiceTrigger({
    required super.label,
    required super.semanticLabel,
    required super.size,
    required super.disabled,
    required super.onPressed,
    required this.expanded,
    this.dialogId,
    this.triggerId,
    this.face,
  }) : super.outline();

  @override
  String? get id =>
      triggerId ?? (dialogId == null ? null : '$dialogId-trigger');
}

class ArcaneCombobox<T> extends StatefulWidget {
  final List<ComboboxOption<T>> options;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final String? id, triggerId;
  final String? placeholder, searchPlaceholder, error, label;
  final bool searchable, disabled, externalFilter, clearable;
  final String Function(T)? displayValue;
  final bool Function(ComboboxOption<T>, String)? filterFn;
  final String emptyMessage, loadingText;

  /// For external searches, supply the exact query that produced [options].
  /// Use an empty string for the unfiltered list. If omitted, the next
  /// parent update supplies the results for the current search.
  final String? resultsQuery;
  final ComboboxSize size;
  final Widget? footer;
  final ValueChanged<String>? onSearch;
  const ArcaneCombobox({
    required this.options,
    this.value,
    this.onChanged,
    this.placeholder,
    this.searchPlaceholder,
    this.searchable = true,
    this.id,
    this.triggerId,
    this.clearable = false,
    this.displayValue,
    this.filterFn,
    this.emptyMessage = 'No results found',
    this.loadingText = 'Loading...',
    this.resultsQuery,
    this.disabled = false,
    this.error,
    this.label,
    this.size = ComboboxSize.md,
    this.footer,
    this.onSearch,
    this.externalFilter = false,
    super.key,
  });

  List<ComboboxOption<T>> filtered(String query) {
    if (query.isEmpty || externalFilter || !searchable) return options;
    final search = query.toLowerCase();
    return options
        .where(
          (item) =>
              filterFn?.call(item, query) ??
              (item.label.toLowerCase().contains(search) ||
                  (item.keywords?.any(
                        (word) => word.toLowerCase().contains(search),
                      ) ??
                      false)),
        )
        .toList();
  }

  @override
  State<ArcaneCombobox<T>> createState() => _ComboboxState<T>();
}

/// Hosts with anchored popovers can pair the trigger and its results. The
/// default collection keeps the same dialog and callbacks on other hosts.
class ComboboxControl extends Collection {
  final Widget? footer;
  const ComboboxControl._({
    required super.children,
    required super.gap,
    this.footer,
  });

  ChoiceTrigger get trigger => children.whereType<ChoiceTrigger>().first;
  ArcaneDialog get panel => children.last as ArcaneDialog;
}

class _ComboboxState<T> extends State<ArcaneCombobox<T>> {
  bool open = false;
  String query = '';
  int session = 0;
  bool awaitingOptions = false;

  bool get waiting =>
      widget.searchable &&
      widget.externalFilter &&
      (widget.resultsQuery == null
          ? awaitingOptions
          : widget.resultsQuery != query);

  @override
  void didUpdateWidget(ArcaneCombobox<T> oldWidget) {
    // The parent supplies the next set of externally filtered options.
    awaitingOptions = false;
    if (widget.disabled || widget.id != oldWidget.id) {
      open = false;
      query = '';
    }
  }

  void close([ComboboxOption<T>? choice]) {
    if (!mounted || !open || widget.disabled) return;
    if (choice != null &&
        (waiting ||
            choice.disabled ||
            !widget.filtered(query).contains(choice))) {
      return;
    }
    final clear = query.isNotEmpty;
    final callback = widget.onSearch;
    setState(() {
      open = false;
      query = '';
      awaitingOptions = clear && widget.externalFilter && callback != null;
    });
    if (choice != null) {
      widget.onChanged?.call(choice.value);
    }
    if (clear) callback?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    bool current() => mounted && identical(widget, w) && !w.disabled;
    final opening = session;
    bool active() => current() && open && opening == session;
    final selected = w.options
        .where((item) => item.value == w.value)
        .firstOrNull;
    final value = w.value;
    final title = w.label ?? 'Select an option';
    final label =
        (value == null ? null : w.displayValue?.call(value)) ??
        selected?.label ??
        w.placeholder ??
        'Select...';
    final results = open && !waiting
        ? w.filtered(query)
        : <ComboboxOption<T>>[];
    final size = ButtonSize.values.byName(w.size.name);
    final face = PickerFace.resolve(context.theme, size, w.label);
    return ComboboxControl._(
      footer: w.footer,
      gap: face == null ? 6 : 0,
      children: [
        if (face == null && w.label != null) Text(title),
        ChoiceTrigger(
          face: face,
          dialogId: w.id,
          triggerId: w.triggerId,
          expanded: open,
          label: label,
          semanticLabel: w.label == null ? label : '$title, $label',
          size: size,
          disabled: w.disabled,
          onPressed: () {
            if (!current() || open) return;
            setState(() {
              session++;
              open = true;
            });
          },
        ),
        if (w.clearable && value != null && w.onChanged != null)
          Button.ghost(
            label: w.label == null ? 'Clear selection' : 'Clear',
            semanticLabel: w.label == null
                ? 'Clear selection'
                : 'Clear ${w.label}',
            disabled: w.disabled,
            onPressed: () {
              if (current() && !open) w.onChanged!(null);
            },
          ),
        if (w.error != null) Text(w.error!),
        ArcaneDialog(
          id: w.id,
          title: title,
          isOpen: open,
          onClose: () {
            if (active()) close();
          },
          children: [
            if (w.searchable)
              TextInput(
                label: w.searchPlaceholder ?? 'Search...',
                type: TextInputType.search,
                value: query,
                size: ComponentSize.values.byName(w.size.name),
                onChanged: (text) {
                  if (!active()) return;
                  setState(() {
                    query = text;
                    awaitingOptions = w.externalFilter && w.onSearch != null;
                  });
                  w.onSearch?.call(text);
                },
              ),
            if (waiting)
              Text(w.loadingText)
            else if (results.isEmpty)
              Text(w.emptyMessage),
            for (final (index, item) in results.indexed) ...[
              if (item.group != null &&
                  (index == 0 || item.group != results[index - 1].group))
                Text(item.group!, heading: true),
              if (item.leading != null) item.leading!,
              Button(
                key: ValueKey(item.value),
                label: item.label,
                icon: item.icon,
                size: size,
                pressed: item.value == w.value,
                variant: item.value == w.value
                    ? ButtonVariant.primary
                    : ButtonVariant.outline,
                disabled: item.disabled || w.onChanged == null,
                onPressed: () {
                  if (active()) close(item);
                },
              ),
              if (item.subtitle != null) Text(item.subtitle!, muted: true),
              if (item.description != null)
                Text(item.description!, muted: true),
            ],
            ?w.footer,
          ],
        ),
      ],
    );
  }
}

/// A parent-owned choice dialog. The parent supplies the filtered list,
/// accepts or rejects each change, and decides when to close the panel.
class ArcaneSelectDialog<T> extends StatefulWidget {
  final List<ComboboxOption<T>> options, filteredOptions;
  final T? value;
  final List<T>? values;
  final String placeholder,
      loadingText,
      emptyMessage,
      searchPlaceholder,
      searchQuery;
  final String? id, label, helperText, error;
  final bool disabled, clearable, searchable, multiSelect, required, loading;
  final bool showSelectedCount, showCheckboxes, isOpen;
  final ComponentSize size;
  final int? maxSelections;
  final Widget? prefix, footer;
  final VoidCallback? onToggle, onClear;
  final ValueChanged<T>? onSelect;
  final ValueChanged<String>? onSearchChange;

  const ArcaneSelectDialog({
    required this.options,
    this.value,
    this.values,
    this.placeholder = 'Select...',
    this.disabled = false,
    this.clearable = false,
    this.searchable = false,
    this.multiSelect = false,
    this.label,
    this.helperText,
    this.error,
    this.size = ComponentSize.md,
    this.required = false,
    this.loading = false,
    this.loadingText = 'Loading...',
    this.emptyMessage = 'No options found',
    this.searchPlaceholder = 'Search...',
    this.showSelectedCount = true,
    this.prefix,
    this.maxSelections,
    this.showCheckboxes = true,
    this.isOpen = false,
    this.searchQuery = '',
    this.filteredOptions = const [],
    this.onToggle,
    this.onSelect,
    this.onClear,
    this.onSearchChange,
    this.id,
    this.footer,
    super.key,
  });

  bool get hasSelection =>
      multiSelect ? values?.isNotEmpty == true : value != null;
  bool selected(T item) =>
      multiSelect ? values?.contains(item) == true : item == value;
  bool available(ComboboxOption<T> item) =>
      !disabled &&
      !loading &&
      isOpen &&
      onSelect != null &&
      !item.disabled &&
      (!multiSelect ||
          maxSelections == null ||
          selected(item.value) ||
          (values?.length ?? 0) < maxSelections!);

  List<ComboboxOption<T>> get visibleOptions =>
      onSearchChange != null && searchQuery.isNotEmpty
      ? filteredOptions
      : options;

  String get displayText {
    if (!hasSelection) return placeholder;
    if (multiSelect && showSelectedCount && values!.length > 1) {
      return '${values!.length} selected';
    }
    final labels = options
        .where((item) => selected(item.value))
        .map((item) => item.label);
    if (labels.isEmpty) return placeholder;
    return multiSelect ? labels.join(', ') : labels.first;
  }

  @override
  State<ArcaneSelectDialog<T>> createState() => _SelectDialogState<T>();
}

class _SelectDialogState<T> extends State<ArcaneSelectDialog<T>> {
  // The search field can get ahead of the options supplied by its owner.
  // Keep older rows inert even during the frame before they disappear.
  String? pendingQuery;

  @override
  void didUpdateWidget(ArcaneSelectDialog<T> previous) {
    if (!widget.isOpen ||
        widget.disabled ||
        !widget.searchable ||
        widget.onSearchChange == null ||
        widget.id != previous.id ||
        widget.searchQuery == pendingQuery) {
      pendingQuery = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    bool current() => mounted && identical(widget, w) && !w.disabled;
    final title = w.label ?? 'Select an option';
    final name = w.required ? '$title (required)' : title;
    final results = w.visibleOptions;
    final shown = w.isOpen && !w.disabled;
    final text = w.displayText;
    void toggle() {
      if (current()) w.onToggle?.call();
    }

    Widget choice(ComboboxOption<T> item) {
      final selected = w.selected(item.value);
      final enabled = w.available(item);
      void request() {
        if (current() &&
            pendingQuery == null &&
            w.available(item) &&
            w.visibleOptions.contains(item)) {
          w.onSelect!(item.value);
        }
      }

      final key = ValueKey(item.value);
      if (w.multiSelect && w.showCheckboxes) {
        return Checkbox(
          key: key,
          value: selected,
          label: item.label,
          size: w.size,
          onChanged: enabled ? (_) => request() : null,
        );
      }
      return Button(
        key: key,
        label: item.label,
        icon: item.icon,
        size: w.size.buttonSize,
        pressed: selected,
        variant: selected ? ButtonVariant.primary : ButtonVariant.outline,
        disabled: !enabled,
        onPressed: enabled ? request : null,
      );
    }

    final caption = w.label != null || w.required ? name : null;
    final face = PickerFace.resolve(
      context.theme,
      w.size.buttonSize,
      w.prefix == null ? caption : null,
    );
    return Collection(
      gap: face?.caption == null ? 6 : 0,
      children: [
        if (face?.caption == null && caption != null) Text(caption),
        ?w.prefix,
        ChoiceTrigger(
          face: face,
          dialogId: w.id,
          expanded: shown,
          label: text,
          semanticLabel: '$name, $text',
          size: w.size.buttonSize,
          disabled: w.disabled || w.onToggle == null,
          onPressed: toggle,
        ),
        if (w.clearable && w.hasSelection && w.onClear != null)
          Button.ghost(
            label: 'Clear selection',
            disabled: w.disabled,
            onPressed: () {
              if (current()) w.onClear!();
            },
          ),
        if (w.error != null)
          Text(w.error!)
        else if (w.helperText != null)
          Text(w.helperText!, muted: true),
        ArcaneDialog(
          id: w.id,
          title: name,
          isOpen: shown,
          onClose: w.onToggle == null ? null : toggle,
          children: [
            if (w.searchable)
              TextInput(
                label: w.searchPlaceholder,
                type: TextInputType.search,
                value: pendingQuery ?? w.searchQuery,
                size: w.size,
                disabled: w.onSearchChange == null,
                onChanged: (query) {
                  if (!shown || !current() || w.onSearchChange == null) return;
                  setState(
                    () => pendingQuery = query == w.searchQuery ? null : query,
                  );
                  w.onSearchChange!(query);
                },
              ),
            if (w.loading || pendingQuery != null)
              Text(w.loadingText)
            else if (results.isEmpty)
              Text(w.emptyMessage)
            else
              for (final (index, item) in results.indexed) ...[
                if (item.group != null &&
                    (index == 0 || item.group != results[index - 1].group))
                  Text(item.group!, heading: true),
                ?item.leading,
                if (w.multiSelect && w.showCheckboxes && item.icon != null)
                  item.icon!,
                choice(item),
                if (item.subtitle != null) Text(item.subtitle!, muted: true),
                if (item.description != null)
                  Text(item.description!, muted: true),
              ],
            ?w.footer,
          ],
        ),
      ],
    );
  }
}
