import 'dart:io';

import 'package:arcane_ui_cli/arcane_ui_cli.dart';

Future<void> main(List<String> args) async {
  try {
    await runArcane(args);
  } catch (e) {
    stderr.writeln(e);
    exitCode = 1;
  }
}
