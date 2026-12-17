import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:arcane_ui_cli/src/web_build.dart';
import 'package:test/test.dart';

void main() {
  test('web builds require the client, icon font and deferred code', () async {
    final output = await Directory.systemTemp.createTemp('arcane output ');
    addTearDown(() => output.delete(recursive: true));
    Future<File> write(String name, String data) async {
      final file = File.fromUri(output.uri.resolve(name));
      await file.create(recursive: true);
      return file.writeAsString(data);
    }

    const client = 'main.client.dart.js';
    const font = 'packages/arcane_ui_jaspr/fonts/lucide.woff2';
    const part = '${client}_1.part.js';
    await write('index.html', '<html></html>');
    await write('.build.manifest', '$client\n$part\n$font');
    await expectLater(
      verifyWebOutput(output),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'missing assets',
          allOf(contains(client), contains(font), contains(part)),
        ),
      ),
    );
    await write(client, 'client');
    await write(font, 'font');
    await write(part, '');
    await expectLater(verifyWebOutput(output), throwsStateError);
    await write(part, 'deferred code');
    await verifyWebOutput(output);
    await write('.build.manifest', '$client\n$font');
    await File.fromUri(output.uri.resolve(part)).delete();
    await verifyWebOutput(output);
  });

  test(
    'overlapping web builds wait and a failed build releases the proxy',
    () async {
      final temp = await Directory.systemTemp.createTemp('arcane proxy ');
      addTearDown(() => temp.delete(recursive: true));
      Future<Process> start({bool hold = false}) async {
        final process = await Process.start(
          Platform.resolvedExecutable,
          ['test/fixtures/web_build.dart', if (hold) 'hold'],
          environment: {
            'TMPDIR': temp.path,
            'TEMP': temp.path,
            'TMP': temp.path,
          },
        );
        addTearDown(() async {
          process.kill();
          await process.exitCode;
        });
        process.stderr.transform(utf8.decoder).listen(stderr.write);
        return process;
      }

      final first = await start(hold: true);
      final output = StreamIterator(
        first.stdout.transform(utf8.decoder).transform(const LineSplitter()),
      );
      expect(await output.moveNext(), isTrue);
      expect(output.current, 'building');
      final second = await start();
      final next = StreamIterator(
        second.stdout.transform(utf8.decoder).transform(const LineSplitter()),
      );
      expect(await next.moveNext(), isTrue);
      expect(next.current, startsWith('Waiting for another Arcane web build'));
      first.stdin.writeln('release');
      await first.stdin.close();
      expect(await output.moveNext(), isTrue);
      expect(output.current, 'failed');
      expect(await next.moveNext(), isTrue);
      expect(next.current, 'building');
      expect(await first.exitCode, 0);
      expect(await second.exitCode, 0);
      await next.cancel();
      await output.cancel();
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
