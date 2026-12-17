import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Follow production dependencies only. A test runner may depend on browser
/// libraries even when the application itself is entirely portable.
void validateDependencies(
  String directory,
  String root,
  Set<String> direct,
  Set<String> forbidden,
) {
  final graph = File(p.join(directory, '.dart_tool', 'package_graph.json'));
  final dependencies = <String, List<String>>{};
  if (graph.existsSync()) {
    final data = jsonDecode(graph.readAsStringSync());
    for (final package in data['packages'] as List) {
      dependencies[package['name'] as String] =
          (package['dependencies'] as List).cast<String>();
    }
  }
  // Some CI jobs only resolve the host they build. Always check manifests,
  // even when a host graph is missing or out of date.
  dependencies[root] = direct.toList();
  final seen = {root};
  final queue = Queue<List<String>>()..add([root]);
  while (queue.isNotEmpty) {
    final path = queue.removeFirst();
    for (final name in dependencies[path.last] ?? const <String>[]) {
      if (!seen.add(name)) continue;
      final next = [...path, name];
      if (forbidden.contains(name)) {
        throw FormatException(
          'Unsupported dependency in $directory: ${next.join(" -> ")}. '
          'Move the host dependency to the corresponding adapter.',
        );
      }
      queue.add(next);
    }
  }
}
