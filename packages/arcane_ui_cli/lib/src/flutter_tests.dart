import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Flutter can exit with code zero when interrupted during shutdown. Require
/// the runner's final success event from this invocation, even on a retry.
Future<void> verifyFlutterTests(
  String directory,
  Future<void> Function(String, List<String>) run,
) async {
  final temp = await Directory.systemTemp.createTemp('arcane_tests_');
  try {
    final report = File(p.join(temp.path, 'results.json'));
    await run(directory, [
      'flutter',
      'test',
      '--no-pub',
      '--file-reporter=json:${report.path}',
    ]);
    if (await report.exists()) {
      final lines = (await report.readAsLines()).where((s) => s.isNotEmpty);
      final last = lines.isEmpty ? null : jsonDecode(lines.last);
      if (last is Map && last['type'] == 'done' && last['success'] == true) {
        return;
      }
    }
    throw StateError('Flutter did not report a successful test run.');
  } finally {
    await temp.delete(recursive: true);
  }
}
