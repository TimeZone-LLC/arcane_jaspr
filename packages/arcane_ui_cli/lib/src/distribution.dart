import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

Future<String> frameworkRoot() async {
  final here = await Isolate.resolvePackageUri(
    Uri.parse('package:arcane_ui_cli/arcane_ui_cli.dart'),
  );
  if (here == null) throw StateError('Resolve the CLI package first.');
  return p.normalize(p.join(p.dirname(here.toFilePath()), '../../..'));
}

const frameworkPackages = [
  'arcane_ui_platform',
  'arcane_ui_theme',
  'arcane_ui',
  'arcane_ui_test',
  'arcane_ui_jaspr',
  'arcane_ui_flutter',
];

/// Share the source and font allowlist between CI projects and Pub staging.
/// Callers choose whether sibling dependencies use paths or hosted versions.
Directory copyPackage(String root, String output, String name, String pubspec) {
  final destination = Directory(p.join(output, name))
    ..createSync(recursive: true);
  final base = p.join(root, 'packages', name);
  for (final path in ['README.md', 'CHANGELOG.md', 'lib', 'bin']) {
    final source = p.join(base, path);
    if (File(source).existsSync()) {
      File(source).copySync(p.join(destination.path, path));
    } else if (Directory(source).existsSync()) {
      for (final file in Directory(
        source,
      ).listSync(recursive: true, followLinks: false).whereType<File>()) {
        if (!file.path.endsWith('.dart') &&
            !p.isWithin(p.join(source, 'fonts'), file.path)) {
          continue;
        }
        final target = File(
          p.join(destination.path, p.relative(file.path, from: base)),
        );
        target.parent.createSync(recursive: true);
        file.copySync(target.path);
      }
    }
  }
  File(p.join(root, 'LICENSE')).copySync(p.join(destination.path, 'LICENSE'));
  File(p.join(destination.path, 'pubspec.yaml')).writeAsStringSync(pubspec);
  return destination;
}

void bundleFramework(String root, String output) {
  for (final name in frameworkPackages) {
    final spec = File(p.join(root, 'packages', name, 'pubspec.yaml'));
    copyPackage(root, output, name, spec.readAsStringSync());
  }
}
