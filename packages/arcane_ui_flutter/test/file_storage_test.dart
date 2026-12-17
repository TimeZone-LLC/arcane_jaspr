import 'dart:io';
import 'dart:typed_data';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/attachments.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _SupportPath extends PathProviderPlatform {
  final Directory root;
  _SupportPath(this.root);

  @override
  Future<String> getApplicationSupportPath() async => root.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory support;
  late PlatformServices services;
  SharedFile attachment(String name, List<int> data) =>
      SharedFile.memory(name, Uint8List.fromList(data));

  setUp(() async {
    support = await Directory.systemTemp.createTemp('arcane storage ');
    final original = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _SupportPath(support);
    addTearDown(() async {
      PathProviderPlatform.instance = original;
      await support.delete(recursive: true);
    });
    services = nativeServices();
  });

  test('a saved attachment cannot replace desktop preferences', () async {
    const name = 'shared_preferences.json';
    final settings = File.fromUri(support.uri.resolve(name));
    await settings.writeAsString('{"project":"Board"}');
    final saved = await services.call(Operation.save, attachment(name, [4, 5]));
    expect(saved.ok, isTrue, reason: saved.error.toString());
    expect(await settings.readAsString(), '{"project":"Board"}');
    final loaded = await nativeServices().call(Operation.load, name);
    expect(loaded.ok, isTrue, reason: loaded.error.toString());
    expect(await loaded.value!.bytes(), [4, 5]);
  });

  test('load cannot read unrelated files in application support', () async {
    await File.fromUri(support.uri.resolve('settings.json'))
        .writeAsString('{}');
    final loaded = await services.call(Operation.load, 'settings.json');
    expect(loaded.status, ServiceStatus.failure);
    expect(loaded.value, isNull);
  });

  test(
    'store and save share files, reject broken streams and clear staging data',
    () async {
      const name = 'café 100% #2.png';
      final valid = await services.call(
        Operation.store,
        attachment(name, [1, 2, 3]),
      );
      expect(valid.ok, isTrue, reason: valid.error.toString());
      for (final file in [
        SharedFile(name, 4, () => Stream.value([1])),
        SharedFile(name, 1, () => Stream.value([1, 2])),
        SharedFile(
          name,
          2,
          () => Stream.error(const FileSystemException('interrupted')),
        ),
      ]) {
        expect(
          (await services.call(Operation.save, file)).status,
          ServiceStatus.failure,
        );
        final previous = await services.call(Operation.load, name);
        expect(previous.value!.name, name);
        expect(await previous.value!.bytes(), [1, 2, 3]);
      }
      final saved = await services.call(
        Operation.save,
        attachment(name, [7, 8]),
      );
      expect(saved.ok, isTrue, reason: saved.error.toString());
      final next = await services.call(Operation.load, name);
      expect(await next.value!.bytes(), [7, 8]);
      final contents = await support.list(recursive: true).toList();
      expect(contents.whereType<Directory>(), hasLength(1));
      expect(contents.whereType<File>(), hasLength(1));
    },
  );

  test(
    'file operations reject invalid names without creating attachments',
    () async {
      for (final name in [
        '',
        '.',
        '..',
        '../photo',
        r'..\photo',
        'x:y',
        'a\u0000b',
      ]) {
        expect(
          (await services.call(Operation.store, attachment(name, [1]))).ok,
          isFalse,
        );
        expect((await services.call(Operation.load, name)).ok, isFalse);
      }
      expect(await support.list().toList(), isEmpty);
    },
  );

  test(
    'a preexisting host file at the storage directory is preserved',
    () async {
      final host = File.fromUri(support.uri.resolve('arcane-files'));
      await host.writeAsString('keep');
      final saved = await services.call(
        Operation.save,
        attachment('one.png', [1]),
      );
      expect(saved.ok, isFalse);
      expect(await host.readAsString(), 'keep');
    },
  );

  test(
    'links cannot redirect attachment reads or writes into host storage',
    () async {
      final host = File.fromUri(support.uri.resolve('settings.json'));
      await host.writeAsString('keep');
      final dir = Directory.fromUri(support.uri.resolve('arcane-files'));
      final folderLink = Link(dir.path);
      await folderLink.create(support.path);
      Future<void> check() async {
        expect(
          (await services.call(Operation.load, 'settings.json')).ok,
          isFalse,
        );
        expect(
          (await services.call(
            Operation.save,
            attachment('settings.json', [2]),
          )).ok,
          isFalse,
        );
        expect(await host.readAsString(), 'keep');
      }

      await check();
      await folderLink.delete();
      await dir.create();
      final saved = await services.call(
        Operation.save,
        attachment('settings.json', [1, 2, 3, 4]),
      );
      expect(saved.ok, isTrue);
      final deferred = await services.call(Operation.load, 'settings.json');
      final entry = dir.uri.resolve('settings.json');
      await File.fromUri(entry).delete();
      await Link.fromUri(entry).create(host.path);
      await expectLater(
        deferred.value!.bytes(),
        throwsA(isA<FileSystemException>()),
      );
      await check();
    },
    skip: Platform.isWindows
        ? 'Windows symlinks require additional privileges'
        : false,
  );

  test('Windows filenames cannot alias devices or other attachments', () {
    for (final name in [
      'con.png',
      'Lpt3',
      'NUL',
      'aux .txt',
      'COM¹.txt',
      'a*',
      'a.',
      'a ',
    ]) {
      expect(
        () => validateAttachmentName(name, windows: true),
        throwsArgumentError,
        reason: name,
      );
    }
    for (final name in [
      'CONCERT.txt',
      'com10.png',
      'photos 2026.png',
      'auxiliary.txt',
    ]) {
      validateAttachmentName(name, windows: true);
    }
    validateAttachmentName('aux.png', windows: false);
  });
}
