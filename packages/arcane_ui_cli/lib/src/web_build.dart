import 'dart:io';

import 'package:path/path.dart' as p;

/// Jaspr 0.23.5 starts a proxy on port 5567 during static generation.
/// Its --port option changes the application port only. Coordinate independent
/// CLI processes across projects without serializing the other build steps.
Future<void> withJasprBuildLock(Future<void> Function() build) async {
  final path = p.join(Directory.systemTemp.path, 'arcane-jaspr-5567.lock');
  final lock = await File(path).open(mode: FileMode.append);
  try {
    try {
      await lock.lock();
    } on FileSystemException {
      stdout.writeln('Waiting for another Arcane web build to finish.');
      await lock.lock(FileLock.blockingExclusive);
    }
    await build();
  } finally {
    // Closing releases the OS lock even after a failed build. Keep the path
    // stable so all waiting processes continue to lock the same file.
    await lock.close();
  }
}

/// Jaspr can report success after writing only HTML and a build manifest.
Future<void> verifyWebOutput(Directory output) async {
  final requiredFiles = {
    'index.html',
    'main.client.dart.js',
    'packages/arcane_ui_jaspr/fonts/lucide.woff2',
  };
  final manifest = File(p.join(output.path, '.build.manifest'));
  if (await manifest.exists()) {
    // A deferred entry point can exist even when its application code is absent.
    final part = RegExp(r'^main\.client\.dart\.js_\d+\.part\.js$');
    requiredFiles.addAll((await manifest.readAsLines()).where(part.hasMatch));
  }
  final missing = <String>[];
  for (final name in requiredFiles) {
    final file = File(p.join(output.path, name));
    if (!await file.exists() || await file.length() == 0) missing.add(name);
  }
  if (missing.isNotEmpty) {
    throw StateError(
      'Incomplete web build in ${output.path}. Missing or empty files: '
      '${missing.join(', ')}. Move web/build/jaspr and web/.dart_tool/build '
      'aside and run arcane build web again.',
    );
  }
}
