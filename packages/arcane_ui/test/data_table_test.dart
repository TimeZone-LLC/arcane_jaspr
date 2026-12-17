import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  final column = DataColumn<int>(
    header: 'Score',
    sortable: true,
    builder: (i) => Text('$i'),
    compare: (a, b) => (a % 10).compareTo(b % 10),
  );
  StateBinding mount(DataTable<int> table) {
    final binding = StateBinding(
      table,
      BuildContext(
        (_) => null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      ),
      (change) => change(),
    );
    addTearDown(binding.dispose);
    return binding;
  }

  test(
    'sort retains input order for ties and selection follows the record',
    () {
      const rows = [11, 2, 1];
      DataTable<int> table({bool header = true}) => DataTable<int>(
        items: rows,
        columns: [column],
        showHeader: header,
        selectable: true,
      );
      final binding = mount(table());
      DataTableView view() => binding.build() as DataTableView;
      List<String> order() =>
          view().rows.map((r) => (r.cells.single as Text).data).toList();
      final key = view().rows[1].key;
      view().rows[1].toggle!();
      expect(view().allSelected, isNull);
      view().headings.single.sort!();
      expect(order(), ['11', '1', '2']);
      expect(view().rows.last.key, key);
      expect(view().rows.last.selected, isTrue);
      view().headings.single.sort!();
      expect(order(), ['2', '11', '1']);
      view().toggleAll!();
      expect(view().allSelected, isTrue);
      view().toggleAll!();
      expect(view().allSelected, isFalse);
      binding.update(table(header: false));
      expect(order(), ['11', '2', '1']);
      expect(view().headings.single.sort, isNull);
      expect(view().toggleAll, isNull);
    },
  );

  test('parent accepts immutable page changes and retains off-page rows', () {
    final changes = <Set<int>>[];
    DataTable<int> table(Set<int> selected) => DataTable<int>(
      items: const [1, 2],
      columns: [column],
      selectable: true,
      selectedItems: selected,
      onSelectionChanged: changes.add,
    );
    final binding = mount(table(const {2, 3}));
    DataTableView view() => binding.build() as DataTableView;
    view().toggleAll!();
    expect(changes.single, {1, 2, 3});
    expect(() => changes.single.clear(), throwsUnsupportedError);
    expect(view().allSelected, isNull);
    binding.update(table(changes.last));
    view().toggleAll!();
    expect(changes.last, {3});
    binding.update(table(changes.last));
    view().rows.first.toggle!();
    expect(changes.last, {1, 3});
  });

  test('renderer requests changes without mutating state and respects read-only rows', () {
    final events = <int>[];
    final binding = mount(
      DataTable<int>.controlled(
        items: const [1, 2],
        columns: [column],
        selectable: true,
        onToggleSelection: events.add,
        onToggleSelectAll: () => events.add(0),
      ),
    );
    DataTableView view() => binding.build() as DataTableView;
    view().rows.last.toggle!();
    view().toggleAll!();
    expect(events, [2, 0]);
    expect(view().allSelected, isFalse);
    binding.update(
      DataTable<int>(
        items: const [1, 2],
        columns: [column],
        selectable: true,
        selectedItems: const {1},
      ),
    );
    expect(view().rows.first.selected, isTrue);
    expect(view().rows.first.toggle, isNull);
    expect(view().toggleAll, isNull);
    binding.update(
      DataTable<int>(
        items: const [],
        columns: [column],
        emptyMessage: 'No scores',
      ),
    );
    expect((binding.build() as Text).data, 'No scores');
  });
}
