import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/navigation.dart';
import 'package:arcane_ui/src/overlay.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

class CommandItem {
  final String label;
  final ArcaneGlyph? icon;
  final String? shortcut, href;
  final VoidCallback? onSelect;
  final bool disabled;
  final List<String>? keywords;
  const CommandItem({
    required this.label,
    this.icon,
    this.shortcut,
    this.onSelect,
    this.disabled = false,
    this.keywords,
    this.href,
  });
}

class CommandGroup {
  final String? heading;
  final List<CommandItem> items;
  const CommandGroup({this.heading, required this.items});
}

/// The search field and its results share an arrow-key traversal group.
/// Both adapters move actual focus so assistive software follows the result.
class CommandRegion extends Widget {
  final Widget child;
  const CommandRegion({required this.child, super.key});
}

class ArcaneCommand extends StatefulWidget {
  final String? id;
  final bool escapeCloses, focusTrap, restoreFocus;
  final bool isOpen, scrimCloses, externalFilter, compact, keyHints, animate;
  final VoidCallback? onClose;
  final ValueChanged<Uri>? onNavigate;
  final List<CommandGroup> groups;
  final String placeholder, emptyMessage, title;
  final ValueChanged<String>? onSearch;
  final bool Function(CommandItem, String)? filterFn;

  final String? _searchQuery;
  String get searchQuery => _searchQuery ?? '';
  final List<CommandItem>? _filteredItems;
  List<CommandItem> get filteredItems => _filteredItems ?? const [];

  /// When supplied, the parent handles the item's action and dismissal.
  /// Link-only entries continue to use [onNavigate].
  final ValueChanged<CommandItem>? onSelectItem;
  final bool _controlled;

  const ArcaneCommand({
    required this.groups,
    this.isOpen = false,
    this.onClose,
    this.title = 'Commands',
    this.placeholder = 'Type a command or search...',
    this.emptyMessage = 'No results found.',
    this.onSearch,
    this.filterFn,
    this.id,
    this.escapeCloses = true,
    this.focusTrap = true,
    this.restoreFocus = true,
    this.scrimCloses = true,
    this.externalFilter = false,
    this.animate = true,
    this.compact = false,
    this.keyHints = true,
    this.onNavigate,
    super.key,
  }) : _controlled = false,
       _searchQuery = null,
       _filteredItems = null,
       onSelectItem = null;

  /// Mirrors a renderer whose owner supplies a query and grouped commands.
  /// [groups] determines the visible rows and their order. If supplied,
  /// [filteredItems] controls the empty message, even when the owner shows
  /// suggestions alongside it. Its entries need not be identical to the rows.
  ///
  /// With [externalFilter], return the edited query and its groups together.
  /// If [searchQuery] is omitted the next rebuild supplies the new results.
  /// An unacknowledged edit cannot activate results for the previous query.
  const ArcaneCommand.controlled({
    required this.groups,
    required this.isOpen,
    this._searchQuery,
    this._filteredItems,
    this.onSelectItem,
    this.onClose,
    this.title = 'Commands',
    this.placeholder = 'Type a command or search...',
    this.emptyMessage = 'No results found.',
    this.onSearch,
    this.id,
    this.escapeCloses = true,
    this.focusTrap = true,
    this.restoreFocus = true,
    this.scrimCloses = true,
    this.externalFilter = false,
    this.animate = true,
    this.compact = false,
    this.keyHints = true,
    this.onNavigate,
    super.key,
  }) : _controlled = true,
       filterFn = null;

  Iterable<CommandGroup> matches(String query) sync* {
    final term = (_controlled ? query.trim() : query).toLowerCase();
    bool matchesItem(CommandItem item) {
      if (externalFilter || term.isEmpty) return true;
      if (filterFn != null) return filterFn!(item, query);
      return item.label.toLowerCase().contains(term) ||
          (item.keywords?.any((word) => word.toLowerCase().contains(term)) ??
              false);
    }

    for (final group in groups) {
      final items = group.items.where(matchesItem).toList();
      if (items.isNotEmpty) {
        yield CommandGroup(heading: group.heading, items: items);
      }
    }
  }

  @override
  State<ArcaneCommand> createState() => _CommandState();
}

class _CommandState extends State<ArcaneCommand> {
  late String query;
  bool closed = false;
  int session = 0;
  int revision = 0;
  int lastConfiguration = 0;

  @override
  void initState() => query = widget.searchQuery;

  @override
  void didUpdateWidget(ArcaneCommand previous) {
    lastConfiguration = ++revision;
    final newSession = previous.isOpen != widget.isOpen;
    if (newSession) {
      session++;
      closed = false;
    }
    // A parent can publish an intermediate result while a later edit is
    // pending. Only a matching reply acknowledges that edit. Once caught
    // up, the parent can again set a new query programmatically.
    final pending =
        previous.externalFilter &&
        previous._searchQuery != null &&
        previous.searchQuery != query;
    if (newSession ||
        previous._controlled != widget._controlled ||
        previous.externalFilter != widget.externalFilter ||
        (previous._searchQuery == null) != (widget._searchQuery == null) ||
        !pending && previous._searchQuery != widget._searchQuery) {
      query = widget.searchQuery;
    }
  }

  bool get active => mounted && widget.isOpen && !closed;

  void change(String value, int token) {
    if (!active || token < lastConfiguration) return;
    setState(() {
      query = value;
      revision++;
    });
    widget.onSearch?.call(value);
  }

  void finish({VoidCallback? action, bool parentSelects = false}) {
    if (!active) return;
    final close = parentSelects ? null : widget.onClose;
    setState(() => closed = true);
    try {
      action?.call();
    } finally {
      close?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final token = revision;
    final opening = session;
    final results = <Widget>[];
    VoidCallback? first;

    VoidCallback? actionFor(CommandItem item) {
      if (item.disabled) return null;
      final select = w.onSelectItem;
      if (item.onSelect != null) {
        if (select != null) {
          return () => finish(action: () => select(item), parentSelects: true);
        }
        return () => finish(action: item.onSelect);
      }
      final navigate = linkAction(
        context,
        linkDestination(item.href),
        item.label,
        navigate: w.onNavigate,
      );
      return navigate == null ? null : () => finish(action: navigate);
    }

    void submit(String value) {
      if (!active || token < lastConfiguration || value != query) return;
      if (token == revision) {
        first?.call();
        return;
      }
      // Enter can arrive before the host renders the last edit. Only local
      // results can be recomputed here. External results belong to the caller.
      if (w.externalFilter) return;
      for (final group in w.matches(value)) {
        for (final item in group.items) {
          final action = actionFor(item);
          if (action != null) return action();
        }
      }
    }

    // A parent that only supplies groups acknowledges an edit by rebuilding.
    // With an explicit query, unrelated rebuilds cannot revive stale rows.
    final waiting =
        w.externalFilter &&
        (w._searchQuery == null
            ? revision != lastConfiguration
            : query != w.searchQuery);
    if (active && !waiting) {
      for (final group in w.matches(query)) {
        if (group.heading != null) {
          results.add(
            Text(group.heading!, weight: FontWeight.bold, selectable: false),
          );
        }
        for (final item in group.items) {
          final action = actionFor(item);
          void run() {
            if (token == revision) action?.call();
          }

          if (action != null) first ??= run;
          results.add(
            Button.ghost(
              label: [item.label, ?item.shortcut].join('  '),
              icon: item.icon,
              fullWidth: true,
              size: w.compact ? ButtonSize.sm : ButtonSize.medium,
              onPressed: action == null ? null : run,
            ),
          );
        }
      }
    }
    final showEmpty = (w._searchQuery == null || query == w.searchQuery)
        ? w._filteredItems?.isEmpty ?? results.isEmpty
        : results.isEmpty;
    return ArcaneDialog(
      animate: w.animate,
      isOpen: active,
      id: w.id,
      escapeCloses: w.escapeCloses,
      focusTrap: w.focusTrap,
      restoreFocus: w.restoreFocus,
      title: w.title,
      onClose: () {
        if (opening == session) finish();
      },
      barrierDismissible: w.scrimCloses,
      child: CommandRegion(
        child: Collection(
          gap: w.compact ? 4 : 10,
          children: [
            TextInput(
              type: TextInputType.search,
              label: 'Search commands',
              value: query,
              placeholder: w.placeholder,
              fullWidth: true,
              autofocus: true,
              onChanged: (value) => change(value, token),
              onSubmitted: submit,
            ),
            if (!waiting && showEmpty) Text(w.emptyMessage, selectable: false),
            ...results,
            if (w.keyHints)
              Text(
                w.escapeCloses
                    ? '↑ ↓ Move   Enter Select   Esc Close'
                    : '↑ ↓ Move   Enter Select',
                muted: true,
                selectable: false,
              ),
          ],
        ),
      ),
    );
  }
}
