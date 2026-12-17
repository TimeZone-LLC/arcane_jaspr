import 'dart:io';

import 'package:arcane_ui_cli/src/flutter_tests.dart';
import 'package:test/test.dart';

void main() {
  test(
    'only a completed Flutter run succeeds and reports are isolated',
    () async {
      final reports = <String>{};
      Future<void> simulate(String? event) =>
          verifyFlutterTests('native', (dir, args) async {
            expect(dir, 'native');
            final path = args.last.substring('--file-reporter=json:'.length);
            expect(reports.add(path), isTrue);
            if (event != null) await File(path).writeAsString(event);
          });
      await simulate('{"type":"start"}\n{"type":"done","success":true}\n');
      for (final event in [
        null,
        '',
        '{"type":"testDone"}',
        '{"type":"done","success":false}',
      ]) {
        await expectLater(simulate(event), throwsStateError);
      }
      expect(reports.any((path) => File(path).existsSync()), isFalse);
    },
  );
}
