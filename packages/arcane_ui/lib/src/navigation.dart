import 'dart:async';

import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui_platform/arcane_ui_platform.dart';

abstract interface class RouteHistory {
  Uri get location;
  Stream<Uri> get changes;
  void write(Uri location, {required bool replace});
  void back();
}

/// Redirects use the same parser, guard and notification path as typed routes.
abstract interface class RouteRedirector {
  Uri get location;
  bool replaceLocation(Uri target);
}

/// Route codecs own path segments, nested destinations and typed query data.
class Router<T> implements RouteRedirector {
  final RouteHistory history;
  final T? Function(Uri) parse;
  final Uri Function(T) encode;
  final bool Function(T)? guard;
  final T initial;
  final ValueChanged<T> onChanged;
  late T current;
  late final StreamSubscription<Uri> _subscription;
  Router({
    required this.history,
    required this.initial,
    required this.parse,
    required this.encode,
    required this.onChanged,
    this.guard,
  }) {
    current = initial;
    final start = parse(history.location);
    if (start != null && _allowed(start)) {
      current = start;
    } else {
      history.write(encode(initial), replace: true);
    }
    _subscription = history.changes.listen(_restore);
  }
  bool _allowed(T page) => guard?.call(page) ?? true;
  void _restore(Uri uri) {
    final target = parse(uri);
    if (target == null || !_allowed(target)) {
      history.write(encode(current), replace: true);
      return;
    }
    current = target;
    onChanged(target);
  }

  bool go(T page, {bool replace = false}) {
    if (!_allowed(page)) return false;
    history.write(encode(page), replace: replace);
    current = page;
    onChanged(page);
    return true;
  }

  @override
  Uri get location => history.location;

  @override
  bool replaceLocation(Uri target) {
    if (target.hasScheme || target.hasAuthority || !target.hasAbsolutePath) {
      return false;
    }
    final page = parse(target);
    return page != null && go(page, replace: true);
  }

  void back() => history.back();
  void dispose() => _subscription.cancel();
}

class Routes extends InheritedWidget {
  final RouteHistory history;
  const Routes({required this.history, required super.child, super.key});
  @override
  bool updateShouldNotify(Routes oldWidget) => oldWidget.history != history;
  static RouteHistory? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Routes>()?.history;
}

class MemoryHistory implements RouteHistory {
  final _updates = StreamController<Uri>.broadcast(sync: true);
  final List<Uri> _stack;
  MemoryHistory([Uri? initial]) : _stack = [initial ?? Uri(path: '/')];

  /// Hosts use this to save local changes as well as platform navigation.
  /// Only external changes and Back should notify router subscribers.
  VoidCallback? onStackChanged;
  @override
  Uri get location => _stack.last;
  List<String> snapshot() =>
      _stack.map((uri) => uri.toString()).toList(growable: false);
  void restore(Iterable<String> entries) {
    final next = entries.map(Uri.parse).toList();
    if (next.isEmpty ||
        next.any((u) => u.hasScheme || u.hasAuthority || !u.hasAbsolutePath)) {
      throw const FormatException('Only local routes may be restored');
    }
    _stack
      ..clear()
      ..addAll(next);
    onStackChanged?.call();
    _updates.add(location);
  }

  bool get canPop => _stack.length > 1;
  @override
  Stream<Uri> get changes => _updates.stream;
  @override
  void write(Uri location, {required bool replace}) {
    if (replace) _stack.removeLast();
    _stack.add(location);
    onStackChanged?.call();
  }

  @override
  void back() {
    if (!canPop) return;
    _stack.removeLast();
    onStackChanged?.call();
    _updates.add(location);
  }

  void open(Uri uri) {
    write(uri, replace: false);
    _updates.add(uri);
  }

  void dispose() {
    onStackChanged = null;
    _updates.close();
  }
}

/// Present one branch of the parent history as its own typed route namespace.
class NestedHistory implements RouteHistory {
  final RouteHistory parent;
  final List<String> prefix;
  NestedHistory(this.parent, Iterable<String> segments)
    : prefix = List.unmodifiable(segments) {
    if (prefix.isEmpty ||
        prefix.any((s) => s.isEmpty || s == '.' || s == '..')) {
      throw ArgumentError('Supply nonempty path segments');
    }
  }
  bool contains(Uri uri) {
    if (uri.pathSegments.length < prefix.length) return false;
    for (final (i, s) in prefix.indexed) {
      if (uri.pathSegments[i] != s) return false;
    }
    return true;
  }

  Uri _local(Uri uri) => uri.replace(
    pathSegments: [
      '',
      ...uri.pathSegments.skip(prefix.length),
      if (uri.pathSegments.length == prefix.length) '',
    ],
  );
  @override
  Uri get location =>
      contains(parent.location) ? _local(parent.location) : Uri(path: '/');
  @override
  Stream<Uri> get changes => parent.changes.where(contains).map(_local);
  @override
  void write(Uri location, {required bool replace}) {
    if (location.hasScheme || location.hasAuthority) {
      throw ArgumentError('Use a local route');
    }
    parent.write(
      location.replace(pathSegments: ['', ...prefix, ...location.pathSegments]),
      replace: replace,
    );
  }

  @override
  void back() => parent.back();
}

/// Relative links belong to the browser or a registered navigation callback.
Uri? linkDestination(String? href) {
  if (href == null || href.trim().isEmpty) return null;
  final uri = Uri.tryParse(href.trim());
  if (uri == null) return null;
  if (!uri.hasScheme) return uri.hasAuthority ? null : uri;
  if (uri.scheme == 'mailto') return uri;
  return (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty
      ? uri
      : null;
}

VoidCallback? linkAction(
  BuildContext context,
  Uri? uri,
  String label, {
  ValueChanged<Uri>? navigate,
}) {
  if (uri == null) return null;
  if (!uri.hasScheme) return navigate == null ? null : () => navigate(uri);
  if (!context.services.supports(Operation.open)) return null;
  return () async {
    final result = await context.services.call(Operation.open, uri);
    if (!result.ok && result.status != ServiceStatus.cancelled) {
      context.notify('Could not open $label');
    }
  };
}
