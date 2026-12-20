import 'dart:io';

import 'package:arcane_ui_cli/arcane_ui_cli.dart';
import 'package:arcane_ui_cli/src/distribution.dart';
import 'package:arcane_ui_cli/src/template.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  test(
    'CI checkout packages include fonts and resolve all sibling paths',
    () async {
      final root = await frameworkRoot();
      final dir = Directory.systemTemp.createTempSync('arcane ci ');
      addTearDown(() => dir.deleteSync(recursive: true));
      bundleFramework(root, dir.path);
      expect(
        dir.listSync().map((e) => p.basename(e.path)),
        unorderedEquals(frameworkPackages),
      );
      for (final name in frameworkPackages) {
        final base = p.join(dir.path, name);
        expect(File(p.join(base, 'lib', '$name.dart')).existsSync(), isTrue);
        expect(File(p.join(base, 'LICENSE')).lengthSync(), greaterThan(0));
        for (final excluded in [
          'build',
          '.dart_tool',
          'test',
          'pubspec.lock',
        ]) {
          expect(
            FileSystemEntity.typeSync(p.join(base, excluded)),
            FileSystemEntityType.notFound,
          );
        }
        final spec = loadYaml(
          File(p.join(base, 'pubspec.yaml')).readAsStringSync(),
        ) as YamlMap;
        final deps = spec['dependencies'] as YamlMap?;
        if (deps == null) continue;
        for (final entry in deps.entries) {
          if (entry.value is! YamlMap || entry.value['path'] == null) continue;
          final target = p.normalize(
            p.join(base, entry.value['path'] as String),
          );
          expect(target, p.join(dir.path, entry.key as String));
          expect(File(p.join(target, 'pubspec.yaml')).existsSync(), isTrue);
        }
      }
      for (final (host, ext) in [('flutter', 'ttf'), ('jaspr', 'woff2')]) {
        final fonts = p.join(dir.path, 'arcane_ui_$host', 'lib', 'fonts');
        for (final name in ['lucide.$ext', 'LICENSE.txt']) {
          expect(File(p.join(fonts, name)).lengthSync(), greaterThan(0));
        }
      }
    },
  );

  test(
    'manual workflow covers all native targets plus standalone web',
    () async {
      final root = await frameworkRoot();
      final file = File(p.join(root, 'showcase/arcane_ui', workflowTemplate));
      final doc = loadYaml(file.readAsStringSync()) as YamlMap;
      expect(doc['on'], 'workflow_dispatch');
      expect(doc['permissions']['contents'], 'read');
      final jobs = doc['jobs'] as YamlMap;
      expect(jobs['web']['runs-on'], 'ubuntu-24.04');
      final matrix =
          jobs['native']['strategy']['matrix']['include'] as YamlList;
      expect(
        matrix.map(
          (entry) => entry['target'] == 'apk' ? 'android' : entry['target'],
        ),
        unorderedEquals(targets.where((target) => target != 'web')),
      );
      expect(
        matrix.singleWhere((job) => job['target'] == 'windows')['runner'],
        'windows-latest',
      );
    },
  );

  test('generated native tests include their local imports', () async {
    final root = await frameworkRoot();
    final imports = RegExp(r"^import '([^']+)'", multiLine: true);
    for (final path in projectFiles.where(
      (name) => name.startsWith('native/') && name.endsWith('_test.dart'),
    )) {
      final source = File(p.join(root, 'showcase/arcane_ui', path));
      for (final match in imports.allMatches(source.readAsStringSync())) {
        final uri = Uri.parse(match[1]!);
        if (uri.hasScheme) continue;
        final relative = Uri.parse(path).resolveUri(uri).path;
        expect(projectFiles, contains(relative), reason: 'Imported by $path');
      }
    }
  });

  test(
    'generated browser checks ship with the workflow that runs them',
    () async {
      final root = await frameworkRoot();
      final showcase = p.join(root, 'showcase', 'arcane_ui');
      final manifest = loadYaml(
        File(p.join(showcase, 'test/package.json')).readAsStringSync(),
      ) as YamlMap;
      final workflow = File(p.join(showcase, workflowTemplate))
          .readAsStringSync();
      for (final script in ['test', 'test:webkit']) {
        final command = manifest['scripts'][script] as String;
        expect(
          workflow,
          contains(script == 'test' ? 'npm test' : 'npm run $script'),
        );
        final files = RegExp(r'node ([\w.-]+\.cjs)').allMatches(command);
        expect(files, isNotEmpty);
        for (final match in files) {
          final path = 'test/${match[1]}';
          expect(projectFiles, contains(path));
          expect(File(p.join(showcase, path)).existsSync(), isTrue);
        }
      }
      expect(projectFiles, contains('test/site.cjs'));
      final imports = RegExp(r"""require\(\s*['"](\.\.?/[^'"]+)['"]\s*\)""");
      for (final path in projectFiles.where((path) => path.endsWith('.cjs'))) {
        final source = File(p.join(showcase, path)).readAsStringSync();
        for (final match in imports.allMatches(source)) {
          final relative = Uri.parse(path).resolve(match[1]!).path;
          expect(projectFiles, contains(relative), reason: 'Required by $path');
          expect(File(p.join(showcase, relative)).existsSync(), isTrue);
        }
      }
      expect(workflow, contains('playwright install --with-deps webkit'));
    },
  );

  test('rejects duplicate and unknown generation options', () async {
    for (final args in [
      ['--ci', '--ci', 'demo'],
      ['--unknown'],
      ['demo', '--help'],
    ]) {
      await expectLater(runArcane(['create', ...args]), throwsArgumentError);
    }
  });
}
