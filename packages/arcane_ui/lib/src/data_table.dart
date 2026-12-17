import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';

enum DataTableTextAlign { left, center, right }

class DataColumn<T> {
  final String header;
  final Widget Function(T item) builder;
  final DataTableTextAlign align;
  final double? width;
  final bool sortable;

  /// For non-text cells, or to order numbers and dates by their original value.
  final Comparator<T>? compare;

  const DataColumn({
    required this.header,
    required this.builder,
    this.align = DataTableTextAlign.left,
    this.width,
    this.sortable = false,
    this.compare,
  }) : assert(width == null || (width > 0 && width < double.infinity));
}

class DataTable<T> extends StatefulWidget {
  final List<T> items;
  final List<DataColumn<T>> columns;
  final ValueChanged<T>? onRowTap;
  final bool selectable, showHeader, showDividers, stickyHeader;
  final Set<T>? selectedItems;
  final ValueChanged<Set<T>>? onSelectionChanged;
  final ValueChanged<T>? onToggleSelection;
  final VoidCallback? onToggleSelectAll;
  final String emptyMessage, label;
  final double maxHeight;
  final String Function(T item)? rowLabel;
  final bool _controlled;

  const DataTable({
    required this.items,
    required this.columns,
    this.onRowTap,
    this.selectable = false,
    this.selectedItems,
    this.onSelectionChanged,
    this.showDividers = true,
    this.showHeader = true,
    this.stickyHeader = false,
    this.emptyMessage = 'No data available',
    this.label = 'Data table',
    this.rowLabel,
    this.maxHeight = 360,
    super.key,
  }) : _controlled = false,
       onToggleSelection = null,
       onToggleSelectAll = null,
       assert(maxHeight > 0 && maxHeight < double.infinity);

  /// Renderer inputs request changes. The parent supplies the resulting set.
  const DataTable.controlled({
    required this.items,
    required this.columns,
    this.onRowTap,
    this.selectable = false,
    Set<T> this.selectedItems = const {},
    this.showDividers = true,
    this.showHeader = true,
    this.stickyHeader = false,
    this.emptyMessage = 'No data available',
    this.onToggleSelection,
    this.onToggleSelectAll,
    this.label = 'Data table',
    this.rowLabel,
    this.maxHeight = 360,
    super.key,
  }) : _controlled = true,
       onSelectionChanged = null,
       assert(maxHeight > 0 && maxHeight < double.infinity);

  @override
  State<DataTable<T>> createState() => _DataState<T>();
}

typedef TableHeading = ({
  String title,
  double? width,
  DataTableTextAlign align,
  bool? ascending,
  VoidCallback? sort,
});

typedef TableRecord = ({
  Object key,
  String label,
  List<Widget> cells,
  bool selected,
  VoidCallback? toggle,
  VoidCallback? open,
});

/// Host-independent order and actions keep selection attached to the item.
class DataTableView extends Widget {
  final String label;
  final List<TableHeading> headings;
  final List<TableRecord> rows;
  final bool selectable, showDividers, showHeader, stickyHeader;
  final double maxHeight;
  final VoidCallback? toggleAll;
  final bool? allSelected;

  const DataTableView({
    required this.label,
    required this.headings,
    required this.rows,
    required this.selectable,
    required this.showDividers,
    required this.showHeader,
    required this.stickyHeader,
    required this.maxHeight,
    required this.toggleAll,
    required this.allSelected,
    super.key,
  });

  bool get hasAction => rows.isNotEmpty && rows.first.open != null;
  bool get canStack => !stickyHeader && !headings.any((h) => h.sort != null);

  Widget heading(int index) {
    final col = headings[index];
    if (col.sort == null) {
      return Text(col.title, selectable: false, muted: true);
    }
    final indicator = switch (col.ascending) {
      null => '↕',
      true => '↑',
      false => '↓',
    };
    return Button.ghost(
      label: '${col.title} $indicator',
      semanticLabel:
          'Sort by ${col.title}, ${col.ascending == true ? 'descending' : 'ascending'}',
      onPressed: col.sort,
    );
  }

  Button openButton(TableRecord row) => Button.link(
    label: 'Open',
    semanticLabel: 'Open ${row.label}',
    onPressed: row.open,
  );
}

class _DataState<T> extends State<DataTable<T>> {
  Set<T> local = {};
  int? sorted;
  bool ascending = true;

  @override
  void didUpdateWidget(DataTable<T> oldWidget) {
    if (oldWidget.selectedItems != null && widget.selectedItems == null) {
      local = {...oldWidget.selectedItems!};
    }
    if (widget.selectedItems == null) local.retainAll(widget.items);
    final index = sorted;
    if (index != null &&
        (!widget.showHeader ||
            index >= widget.columns.length ||
            index >= oldWidget.columns.length ||
            !widget.columns[index].sortable ||
            widget.columns[index].header != oldWidget.columns[index].header)) {
      sorted = null;
    }
  }

  Set<T> get selected => widget.selectedItems ?? local;

  bool get canSelect =>
      widget.selectable &&
      (widget._controlled ||
          widget.selectedItems == null ||
          widget.onSelectionChanged != null);

  void change(Iterable<T> items, bool remove) {
    final next = {...selected};
    if (remove) {
      next.removeAll(items);
    } else {
      next.addAll(items);
    }
    if (widget.selectedItems == null) setState(() => local = next);
    widget.onSelectionChanged?.call(Set.unmodifiable(next));
  }

  VoidCallback? toggle(T item) {
    if (!canSelect) return null;
    if (!widget._controlled) {
      return () => change([item], selected.contains(item));
    }
    final request = widget.onToggleSelection;
    return request == null ? null : () => request(item);
  }

  @override
  Widget build(BuildContext context) {
    final data = widget;
    if (data.items.isEmpty) return Text(data.emptyMessage);
    final cells = [
      for (final item in data.items)
        [for (final col in data.columns) col.builder(item)],
    ];
    final order = List.generate(data.items.length, (i) => i);
    final headings = <TableHeading>[];
    for (final (index, col) in data.columns.indexed) {
      final sortable =
          data.showHeader &&
          col.sortable &&
          (col.compare != null || cells.every((row) => row[index] is Text));
      final active = sortable && index == sorted;
      if (active) {
        order.sort((i, j) {
          final result =
              col.compare?.call(data.items[i], data.items[j]) ??
              (cells[i][index] as Text).data.compareTo(
                (cells[j][index] as Text).data,
              );
          if (result == 0) return i.compareTo(j);
          return ascending ? result : -result;
        });
      }
      headings.add((
        title: col.header,
        align: col.align,
        width: col.width,
        ascending: active ? ascending : null,
        sort: sortable
            ? () => setState(() {
                ascending = sorted != index || !ascending;
                sorted = index;
              })
            : null,
      ));
    }
    final count = data.items.where(selected.contains).length;
    final all = count == data.items.length;
    final occurrences = <T, int>{};
    final rows = <TableRecord>[];
    for (final (position, i) in order.indexed) {
      final item = data.items[i];
      final occurrence = occurrences.update(
        item,
        (n) => n + 1,
        ifAbsent: () => 0,
      );
      rows.add((
        key: (item, occurrence),
        label: data.rowLabel?.call(item) ?? 'Row ${position + 1}',
        cells: cells[i],
        selected: data.selectable && selected.contains(item),
        toggle: toggle(item),
        open: data.onRowTap == null ? null : () => data.onRowTap!(item),
      ));
    }
    return DataTableView(
      label: data.label,
      headings: headings,
      rows: rows,
      selectable: data.selectable,
      showDividers: data.showDividers,
      showHeader: data.showHeader,
      stickyHeader: data.stickyHeader,
      maxHeight: data.maxHeight,
      allSelected: count == 0
          ? false
          : all
          ? true
          : null,
      toggleAll: !data.showHeader || !canSelect
          ? null
          : data._controlled
          ? data.onToggleSelectAll
          : () => change(data.items, data.items.every(selected.contains)),
    );
  }
}
