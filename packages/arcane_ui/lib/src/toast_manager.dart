part of 'package:arcane_ui/src/toast.dart';

/// Queue entries are immutable. The ID stays stable through an update.
class ToastData {
  final String id, message;
  final String? title, description;
  final ToastVariant variant;
  final int duration;
  final bool dismissible;
  final ToastAction? action;
  final ArcaneGlyph? icon;
  final ToastPosition? _position;
  ToastPosition get position => _position ?? ToastPosition.bottomRight;

  const ToastData({
    required this.id,
    required this.message,
    this.title,
    this.description,
    this.variant = ToastVariant.info,
    this.duration = 4000,
    this.dismissible = true,
    this.action,
    this.icon,
    this._position,
  });

  ToastData copyWith({
    String? message,
    String? title,
    String? description,
    ToastVariant? variant,
    int? duration,
    bool? dismissible,
    ToastAction? action,
    ArcaneGlyph? icon,
  }) => ToastData(
    id: id,
    message: message ?? this.message,
    title: title ?? this.title,
    description: description ?? this.description,
    variant: variant ?? this.variant,
    duration: duration ?? this.duration,
    dismissible: dismissible ?? this.dismissible,
    action: action ?? this.action,
    icon: icon ?? this.icon,
    position: _position,
  );
}

/// Own one manager per application or screen. Only mounted entries run timers.
/// This avoids global mutable state across server requests.
class ToastManager {
  final _entries = <String, ToastData>{};
  final _listeners = <VoidCallback>{};
  int _nextId = 0;
  bool _disposed = false;
  ToastPosition? _position;

  List<ToastData> get toasts =>
      List.unmodifiable(_entries.values.toList().reversed);
  void setDefaultPosition(ToastPosition position) => _position = position;

  void addListener(VoidCallback listener) {
    if (_disposed) throw StateError('ToastManager has been disposed');
    _listeners.add(listener);
  }

  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  void _notify() {
    for (final listener in _listeners.toList()) {
      if (_listeners.contains(listener)) listener();
    }
  }

  String show(ToastData data) {
    if (_disposed) throw StateError('ToastManager has been disposed');
    if (data.id.isEmpty || _entries.containsKey(data.id)) {
      throw ArgumentError.value(
        data.id,
        'id',
        'Expected a new nonempty notification ID',
      );
    }
    _entries[data.id] = data;
    _notify();
    return data.id;
  }

  void dismiss(String id) {
    if (_entries.remove(id) != null) _notify();
  }

  void dismissAll() {
    if (_entries.isEmpty) return;
    _entries.clear();
    _notify();
  }

  void update(String id, ToastData Function(ToastData) updater) {
    final current = _entries[id];
    if (current == null) return;
    final next = updater(current);
    if (next.id != id) {
      throw ArgumentError('An update must preserve the notification ID.');
    }
    if (!identical(current, _entries[id]) || identical(current, next)) return;
    _entries[id] = next;
    _notify();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _entries.clear();
    _notify();
    _listeners.clear();
  }

  String _id() {
    String id;
    do {
      id = 'toast_${_nextId++}';
    } while (_entries.containsKey(id));
    return id;
  }

  String info(
    String message, {
    String? title,
    String? description,
    int duration = 4000,
    ToastAction? action,
    ArcaneGlyph? icon,
    ToastPosition? position,
  }) => show(
    ToastData(
      id: _id(),
      message: message,
      title: title,
      description: description,
      duration: duration,
      variant: ToastVariant.info,
      action: action,
      icon: icon,
      position: position ?? _position,
    ),
  );

  String success(
    String message, {
    String? title,
    String? description,
    int duration = 4000,
    ToastAction? action,
    ArcaneGlyph? icon,
    ToastPosition? position,
  }) => show(
    ToastData(
      id: _id(),
      message: message,
      title: title,
      description: description,
      duration: duration,
      variant: ToastVariant.success,
      action: action,
      icon: icon,
      position: position ?? _position,
    ),
  );

  String warning(
    String message, {
    String? title,
    String? description,
    int duration = 5000,
    ToastAction? action,
    ArcaneGlyph? icon,
    ToastPosition? position,
  }) => show(
    ToastData(
      id: _id(),
      message: message,
      title: title,
      description: description,
      duration: duration,
      variant: ToastVariant.warning,
      action: action,
      icon: icon,
      position: position ?? _position,
    ),
  );

  String error(
    String message, {
    String? title,
    String? description,
    int duration = 6000,
    ToastAction? action,
    ArcaneGlyph? icon,
    ToastPosition? position,
  }) => show(
    ToastData(
      id: _id(),
      message: message,
      title: title,
      description: description,
      duration: duration,
      variant: ToastVariant.error,
      action: action,
      icon: icon,
      position: position ?? _position,
    ),
  );

  String loading(
    String message, {
    String? title,
    String? description,
    ToastPosition? position,
  }) => show(_loading(message, title, description, position));

  ToastData _loading(
    String message,
    String? title,
    String? description,
    ToastPosition? position,
  ) => ToastData(
    id: _id(),
    message: message,
    title: title,
    description: description,
    variant: ToastVariant.loading,
    duration: 0,
    dismissible: false,
    position: position ?? _position,
  );

  String promise<T>(
    Future<T> future, {
    required String loading,
    required String Function(T) success,
    required String Function(Object) error,
    String? title,
    ToastPosition? position,
  }) {
    final pending = _loading(loading, title, null, position);
    final id = show(pending);
    // A listener may replace the entry synchronously, even before show returns.
    future
        .then<void>((value) {
          if (!identical(_entries[id], pending)) return;
          update(
            id,
            (data) => data.copyWith(
              message: success(value),
              variant: ToastVariant.success,
              duration: 4000,
              dismissible: true,
            ),
          );
        })
        .catchError((Object failure) {
          if (!identical(_entries[id], pending)) return;
          update(
            id,
            (data) => data.copyWith(
              message: error(failure),
              variant: ToastVariant.error,
              duration: 6000,
              dismissible: true,
            ),
          );
        });
    return id;
  }
}

/// A single queue can serve multiple positions. Newest entries appear first.
class ArcaneSonner extends StatefulWidget {
  final ToastManager manager;
  final bool passThrough;
  final ToastPosition position;
  final int maxVisible;
  final double gap, offset;
  final double? edgeOffset;

  const ArcaneSonner({
    required this.manager,
    this.passThrough = false,
    this.position = ToastPosition.bottomRight,
    this.maxVisible = 3,
    this.gap = 12,
    this.offset = 20,
    this.edgeOffset,
    super.key,
  }) : assert(maxVisible > 0),
       assert(gap >= 0),
       assert(offset >= 0),
       assert(edgeOffset == null || edgeOffset >= 0);

  @override
  State<ArcaneSonner> createState() => _SonnerState();
}

class _SonnerState extends State<ArcaneSonner> {
  void changed() {
    if (mounted) setState(() {});
  }

  void attach() {
    widget.manager.addListener(changed);
  }

  @override
  void initState() => attach();

  @override
  void didUpdateWidget(ArcaneSonner oldWidget) {
    if (oldWidget.manager != widget.manager) {
      oldWidget.manager.removeListener(changed);
      attach();
    }
  }

  @override
  void dispose() => widget.manager.removeListener(changed);

  @override
  Widget build(BuildContext context) {
    final manager = widget.manager;
    if (manager._entries.isEmpty) return const SizedBox.shrink();
    return ToastStack(
      gap: widget.gap,
      offset: widget.offset,
      edgeOffset: widget.edgeOffset ?? widget.offset,
      children: [
        for (final item in manager.toasts.take(widget.maxVisible))
          ArcaneToast._entry(
            item,
            manager,
            widget.position,
            widget.passThrough,
          ),
      ],
    );
  }
}

/// A parent-owned stack. Entries stay visible until removed by the parent.
/// The first entry is nearest the configured edge. The parent owns timers.
class ArcaneToastRegion extends StatelessWidget {
  final List<ArcaneToast> toasts;
  final bool passThrough;
  final ToastPosition position;
  final int maxVisible;
  final double gap, offset;
  final double? edgeOffset;

  const ArcaneToastRegion({
    this.toasts = const [],
    this.passThrough = false,
    this.position = ToastPosition.bottomRight,
    this.maxVisible = 3,
    this.gap = 12,
    this.offset = 20,
    this.edgeOffset,
    super.key,
  }) : assert(maxVisible >= 0),
       assert(gap >= 0),
       assert(offset >= 0),
       assert(edgeOffset == null || edgeOffset >= 0);

  double get edge => edgeOffset ?? offset;

  @override
  Widget build(BuildContext context) {
    if (toasts.isEmpty || maxVisible <= 0) return const SizedBox.shrink();
    final entries = <ArcaneToast>[];
    final seen = <Key>{};
    for (final (index, item) in toasts.take(maxVisible).indexed) {
      final identity =
          item.key ?? (item.id == null ? ValueKey(index) : ValueKey(item.id!));
      if (!seen.add(identity)) {
        throw ArgumentError('Visible notifications need distinct IDs or keys.');
      }
      entries.add(
        ArcaneToast._controlled(item, position, identity, passThrough),
      );
    }
    return ToastStack(
      gap: gap,
      offset: offset,
      edgeOffset: edge,
      children: position.isTop ? entries : entries.reversed.toList(),
    );
  }
}

class ToastStack extends Widget {
  final double gap, offset, edgeOffset;
  final List<ArcaneToast> children;
  const ToastStack({
    required this.gap,
    required this.offset,
    required this.edgeOffset,
    required this.children,
  });
  List<ArcaneToast> edge(bool top) =>
      children.where((entry) => entry.position.isTop == top).toList();
}
