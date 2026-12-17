import 'dart:convert';
import 'dart:io';

import 'package:arcane_ui_cli/src/distribution.dart';
import 'package:arcane_ui_cli/src/template.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

const packages = [...frameworkPackages, 'arcane_ui_cli'];

String hosted(String source, Map<String, String> versions) {
  final updated = source.replaceAllMapped(
    RegExp(r'\{path: (?:\.\./)+(?:packages/)?(arcane_ui\w*)\}'),
    (m) => versions[m[1]] ?? (throw StateError('Unknown package ${m[1]}')),
  );
  final spec = loadYaml(updated) as YamlMap;
  for (final group in ['dependencies', 'dev_dependencies']) {
    final dependencies = spec[group] as YamlMap?;
    if (dependencies == null) continue;
    for (final entry in dependencies.entries) {
      if (entry.value is Map &&
          entry.value['path'] != null &&
          !(entry.key == 'arcane_app' && entry.value['path'] == '../app')) {
        throw StateError('Unexpected local dependency ${entry.key}');
      }
    }
  }
  return updated;
}

/// Assemble a fresh release tree without modifying development dependencies.
Future<void> main() async {
  final root = await frameworkRoot();
  Directory.current = root;
  final specs = {
    for (final name in packages)
      name: File('packages/$name/pubspec.yaml').readAsStringSync(),
  };
  final versions = <String, String>{
    for (final entry in specs.entries)
      entry.key: "^${loadYaml(entry.value)['version']}",
  };
  // Pub inherits the repository's .pubignore even when invoked from a
  // nested package. Stage outside that tree so its build exclusion cannot
  // hide the prerelease libraries and manifests from their own archives.
  final stage = Directory.systemTemp
      .createTempSync('arcane_prerelease-')
      .absolute;
  for (final name in packages) {
    final pubspec = hosted(
      specs[name]!,
      versions,
    ).replaceFirst('publish_to: none\n', '');
    final destination = copyPackage(root, stage.path, name, pubspec);
    if (name == 'arcane_ui_cli') {
      final resources = <String, String>{};
      for (final path in templateFiles) {
        final content = File(p.join('showcase/arcane_ui', path))
            .readAsStringSync();
        resources[path] = path.endsWith('pubspec.yaml')
            ? hosted(content, versions)
            : content;
      }
      File(p.join(destination.path, 'lib/src/showcase.json'))
          .writeAsStringSync(jsonEncode(resources));
    }
  }
  stdout.writeln(stage.path);
}
