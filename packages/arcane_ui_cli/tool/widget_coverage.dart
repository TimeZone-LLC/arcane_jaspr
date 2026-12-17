import 'dart:io';

import 'package:arcane_ui_cli/src/distribution.dart';
import 'package:arcane_ui_cli/src/template.dart';
import 'package:path/path.dart' as p;

/// Trace the dispatch boundary in a disposable checkout. No hooks ship in
/// either adapter. A hit is evidence of dispatch, not a behavior assertion.
Future<void> main(List<String> args) async {
  if (args.isNotEmpty && !(args.length == 1 && args.single == '--check')) {
    throw ArgumentError('Usage: dart run tool/widget_coverage.dart [--check]');
  }
  final root = await frameworkRoot();
  final docs = p.join(root, 'doc', 'arcane_ui');
  final names = <String>{};
  for (final row in File(
    p.join(docs, 'renderers.csv'),
  ).readAsLinesSync().skip(1)) {
    final name = RegExp(r'^"(\w+)",').firstMatch(row)?[1];
    if (name == null || !names.add(name)) throw FormatException(row);
  }
  if (names.isEmpty) throw StateError('Empty renderer inventory');
  final temp = Directory.systemTemp.createTempSync('arcane_coverage-');
  try {
    bundleFramework(root, p.join(temp.path, 'packages'));
    void copy(String path) {
      final file = File(p.join(temp.path, path));
      file.parent.createSync(recursive: true);
      File(p.join(root, path)).copySync(file.path);
    }

    const showcase = 'showcase/arcane_ui';
    const adapter = 'packages/arcane_ui_flutter';
    for (final path in projectFiles) {
      copy('$showcase/$path');
    }
    for (final file in Directory(
      p.join(root, adapter, 'test'),
    ).listSync(recursive: true, followLinks: false).whereType<File>()) {
      copy(p.relative(file.path, from: root));
    }
    for (final host in ['flutter', 'jaspr']) {
      final name = 'arcane_ui_$host';
      final file = File(
        p.join(temp.path, 'packages', name, 'lib', '$name.dart'),
      );
      instrument(file, names, web: host == 'jaspr');
    }

    // A ResizeObserver can build a widget outside the test's print zone.
    // Report the complete browser set inside the suite's final callback.
    final suite = File(
      p.join(temp.path, showcase, 'web/test/dashboard_browser_test.dart'),
    );
    final tests = suite.readAsStringSync();
    const main = 'void main() {';
    if (main.allMatches(tests).length != 1) {
      throw StateError('Missing browser entry point');
    }
    suite.writeAsStringSync(
      tests.replaceFirst(main, '''$main
      tearDownAll(() {
        for (final name in observedWidgets) {
          print('ARCANE_DISPATCH=\$name');
        }
      });
    '''),
    );

    Future<Set<String>> trace(String path, {bool web = false}) async {
      Future<String> run(List<String> command) async {
        final executable = web ? 'dart' : 'flutter';
        final result = await Process.run(
          executable,
          command,
          workingDirectory: p.join(temp.path, path),
          runInShell: Platform.isWindows,
        );
        if (result.exitCode != 0) {
          throw StateError(
            '$path $executable $command\n${result.stdout}\n${result.stderr}',
          );
        }
        return result.stdout as String;
      }

      await run(['pub', 'get', '--offline']);
      final output = await run([
        'test',
        '-r',
        'expanded',
        if (web) ...[
          '-p',
          'chrome',
          'test/dashboard_browser_test.dart',
        ] else
          '--no-pub',
      ]);
      final hits = RegExp(r'ARCANE_DISPATCH=(\w+)')
          .allMatches(output)
          .map((m) => m[1]!)
          .toSet();
      if (!hits.containsAll(['Text', 'Row', 'Expanded']) ||
          !names.containsAll(hits)) {
        throw StateError('Invalid or missing trace for $path');
      }
      stderr.writeln(
        '$path  ${hits.length} types  ${output.trim().split('\n').last}',
      );
      return hits;
    }

    final [flutter, native, chrome] = await Future.wait([
      trace(adapter),
      trace('$showcase/native'),
      trace('$showcase/web', web: true),
    ]);
    final lines = [
      'shared_widget,flutter_adapter,flutter_showcase,chromium_showcase',
      for (final name in names)
        [
          name,
          flutter.contains(name),
          native.contains(name),
          chrome.contains(name),
        ].join(','),
    ];
    final report = File(p.join(docs, 'widget_coverage.csv'));
    final csv = '${lines.join('\n')}\n';
    final both = flutter.union(native).intersection(chrome);
    stdout.writeln(
      '${both.length}/${names.length} widget types dispatched on both hosts.',
    );
    if (args.isEmpty) {
      report.writeAsStringSync(csv);
    } else if (!report.existsSync() || report.readAsStringSync() != csv) {
      throw StateError(
        'Widget coverage changed. Regenerate and review the diff.',
      );
    }
  } finally {
    temp.deleteSync(recursive: true);
  }
}

void instrument(File file, Set<String> names, {required bool web}) {
  final source = file.readAsStringSync();
  const entry = 'final w = node;';
  const node = 'class _Node extends';
  if (entry.allMatches(source).length != 1 ||
      node.allMatches(source).length != 1) {
    throw StateError('Review the dispatch boundary in ${file.path}');
  }
  // Use the type literal compiled in the same program (e.g. Text0 on JS).
  // Strip generic arguments and verify the instance before recording a hit.
  final emit = web ? 'observedWidgets.add' : '_report';
  final checks = [
    for (final name in names)
      "if (w is a.$name && key == _baseType(a.$name)) { $emit('$name'); return; }",
  ];
  final observer =
      '''
${web ? 'final observedWidgets = <String>{};' : r"void _report(String name) => print('ARCANE_DISPATCH=$name');"}
final _observed = <Type>{};
String _baseType(Type type) => type.toString().split('<').first;
void _observe(a.Widget w) {
  if (!_observed.add(w.runtimeType)) return;
  final key = _baseType(w.runtimeType);
  ${checks.join('\n')}
}
''';
  file.writeAsStringSync(
    source
        .replaceFirst(node, '$observer\n$node')
        .replaceFirst(entry, '$entry\n    _observe(w);'),
  );
}
