import 'dart:io';

import 'package:arcane_ui_cli/src/web_build.dart';

Future<void> main(List<String> args) async {
  try {
    await withJasprBuildLock(() async {
      stdout.writeln('building');
      if (args.contains('hold')) {
        await stdin.first;
        throw StateError('simulated failure');
      }
    });
  } on StateError catch (error) {
    if (error.message != 'simulated failure') rethrow;
    stdout.writeln('failed');
  }
}
