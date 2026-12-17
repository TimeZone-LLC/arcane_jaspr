import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  test(
    'both hosts must depend on the package named in app/pubspec.yaml',
    () async {
      final root = Directory.systemTemp.createTempSync('arcane project ');
      addTearDown(() => root.deleteSync(recursive: true));
      void write(String file, String contents) {
        File(p.join(root.path, file))
          ..createSync(recursive: true)
          ..writeAsStringSync(contents);
      }

      void host(String dir, String shared) {
        final adapter = dir == 'web' ? 'arcane_ui_jaspr' : 'arcane_ui_flutter';
        write('$dir/pubspec.yaml', '''
name: reader_$dir
dependencies:
  $shared: {path: ../app}
  $adapter: any
''');
      }

      Future<ProcessResult> check() => Process.run(
        Platform.resolvedExecutable,
        [p.absolute('bin', 'arcane.dart'), 'check'],
        workingDirectory: root.path,
      );

      write('arcane.yaml', 'name: reader\ntargets: [web, macos]\n');
      write('app/pubspec.yaml', 'name: reader_content\ndependencies: {}\n');
      write('app/lib/content.dart', "const title = 'Reader';\n");
      host('web', 'reader_content');
      host('native', 'reader_content');
      final valid = await check();
      expect(valid.exitCode, 0, reason: '${valid.stderr}\n${valid.stdout}');

      for (final dir in ['web', 'native']) {
        host(dir, 'arcane_app');
        final stale = await check();
        expect(stale.exitCode, isNonZero);
        expect(stale.stderr, contains('reader_content in $dir/pubspec.yaml'));
        host(dir, 'reader_content');
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
