import 'dart:io';

import 'package:arcane_ui_cli/arcane_ui_cli.dart';
import 'package:arcane_ui_cli/src/migration.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory folder;
  late Directory lib;
  late String root;

  File create(String name, String body) {
    final file = File(p.join(lib.path, name));
    file.parent.createSync(recursive: true);
    return file..writeAsStringSync(body);
  }

  setUp(() async {
    root = await frameworkRoot();
    folder = Directory.systemTemp.createTempSync('arcane multiple files ');
    lib = Directory(p.join(folder.path, 'lib'))..createSync();
    addTearDown(() => folder.deleteSync(recursive: true));
  });

  Future<void> resolve({bool legacy = true}) async {
    File(p.join(folder.path, 'pubspec.yaml')).writeAsStringSync('''
name: field_notes
environment:
  sdk: ^3.13.0
dependencies:
  arcane_ui: {path: '$root/packages/arcane_ui'}
  ${legacy ? "arcane_jaspr: {path: '$root'}" : ''}
''');
    final process = await Process.run(Platform.resolvedExecutable, [
      'pub',
      'get',
      '--offline',
    ], workingDirectory: folder.path);
    expect(process.exitCode, 0, reason: process.stderr.toString());
  }

  Future<String> run(File file) async {
    final process = await Process.run(Platform.resolvedExecutable, [
      file.path,
    ], workingDirectory: folder.path);
    expect(process.exitCode, 0, reason: process.stderr.toString());
    return process.stdout.toString();
  }

  test('migrates barrel exports, consumers and parts together', () async {
    await resolve();
    final api = create('api.dart', """
export 'package:arcane_jaspr/arcane_jaspr.dart' show AToast;
""");
    final header = create('src/header.dart', """
import 'package:field_notes/api.dart';
part 'detail.dart';
AToast header() => detail;
""");
    final detail = create('src/detail.dart', """
part of 'header.dart';
const AToast detail = AToast(message:'Saved');
""");
    final app = create('app.dart', """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
import 'src/header.dart';
void main() {
  final a.Widget view = header();
  print((view as a.AToast).message);
}
""");
    final nested = create('other/example.dart', "import 'dart:io';");
    create('other/pubspec.yaml', 'name: other');
    final generated = create('snapshot.g.dart', """
// GENERATED CODE - DO NOT MODIFY BY HAND
import 'dart:io';
""");
    create('build/tmp.dart', "import 'dart:io';");
    create('.dart_tool/tmp.dart', "import 'dart:io';");
    final original = await run(app);
    expect(original.trim(), 'Saved');
    await runArcane(['migrate', lib.path]);
    expect(api.readAsStringSync(), contains('arcane_jaspr'));
    await runArcane(['migrate', lib.path, '--write']);
    expect(
      api.readAsStringSync(),
      contains("export 'package:arcane_ui/arcane_ui.dart' show ArcaneToast;"),
    );
    expect(header.readAsStringSync(), contains('ArcaneToast header()'));
    expect(
      detail.readAsStringSync(),
      contains("const ArcaneToast detail = ArcaneToast("),
    );
    expect(app.readAsStringSync(), contains('as a.ArcaneToast'));
    expect(await run(app), original);
    expect(nested.readAsStringSync(), contains('dart:io'));
    expect(generated.readAsStringSync(), contains('dart:io'));
    await runArcane(['migrate', lib.path, '--write']);
    expect(header.readAsStringSync(), contains('ArcaneToast header()'));
  }, timeout: const Timeout(Duration(minutes: 8)));

  test(
    'checks unchanged consumers and leaves every file intact on error',
    () async {
      await resolve();
      const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart';
const title = Text('Notes', colorCustom:'#abc');
""";
      final title = create('title.dart', source);
      final button = create('button.dart', """
import 'package:arcane_jaspr/arcane_jaspr.dart';
const action = Button.primary(label:'Save');
""");
      final consumer = create('z_screen.dart', """
import 'title.dart';
String? browserColor() => title.colorCustom;
""");
      await expectLater(
        migrate(root, lib, write: true),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'consumer',
            contains('z_screen.dart'),
          ),
        ),
      );
      expect(title.readAsStringSync(), source);
      expect(button.readAsStringSync(), contains('arcane_jaspr'));
      expect(consumer.readAsStringSync(), contains('colorCustom'));
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );

  test('resolves nested relative imports in a checkout preview', () async {
    create('label.dart', "const label = 'Save';");
    final button = create('controls/button.dart', """
import 'package:arcane_jaspr/arcane_jaspr.dart';
import '../label.dart';
const action = Button.primary(label:label);
""");
    await migrate(root, lib, write: true);
    expect(
      button.readAsStringSync(),
      contains('package:arcane_ui/arcane_ui.dart'),
    );
  }, timeout: const Timeout(Duration(minutes: 4)));

  test(
    'installed CLI preserves defaults across multiple old imports',
    () async {
      await resolve(legacy: false);
      final first = create('a.dart', """
import 'package:arcane_jaspr/arcane_jaspr.dart';
final a = Button(href:'/one',onPressed:(){});
""");
      final second = create('b.dart', """
import 'package:arcane_jaspr/arcane_jaspr.dart';
final b = Button(href:'/two',onPressed:(){});
""");
      await migrate(folder.path, lib, write: true);
      for (final file in [first, second]) {
        expect(
          file.readAsStringSync(),
          contains('preserveDefaultAction: true'),
        );
      }
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );

  test('a selective export cannot silently lose a browser-only name', () async {
    const source =
        "export 'package:arcane_jaspr/arcane_jaspr.dart' show ArcaneScripts;";
    final api = create('api.dart', source);
    await expectLater(migrate(root, lib, write: true), throwsFormatException);
    expect(api.readAsStringSync(), source);
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('blocks host imports and rejects unexpected CLI arguments', () async {
    const code = "import 'package:arcane_jaspr/arcane_jaspr.dart';";
    final screen = create('screen.dart', code);
    create('web.dart', "import 'dart:html';");
    await expectLater(
      runArcane(['migrate', lib.path, '--write']),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'file',
          contains('web.dart'),
        ),
      ),
    );
    await expectLater(
      runArcane(['migrate', lib.path, '--write', 'extra.dart']),
      throwsArgumentError,
    );
    await expectLater(runArcane(['migrate']), throwsArgumentError);
    expect(screen.readAsStringSync(), code);
  });
}
