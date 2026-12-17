import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Keep local device identifiers out of reports intended for CI artifacts.
Map<String, Object?> profileTarget(Object? devices, String id) {
  if (devices is! List) {
    throw const FormatException('Invalid Flutter device list');
  }
  final device = devices
      .whereType<Map>()
      .where((d) => d['id'] == id)
      .firstOrNull;
  if (device == null || device['isSupported'] != true) {
    throw ArgumentError('Choose a connected device ID from arcane doctor.');
  }
  final platform = device['targetPlatform'];
  if (platform is! String ||
      !const {
        'linux',
        'darwin',
        'macos',
        'windows',
        'android',
        'ios',
      }.contains(platform.split('-').first)) {
    throw UnsupportedError('Use the browser performance test for web targets.');
  }
  if (device['emulator'] == true) {
    throw UnsupportedError(
      'Flutter profile mode requires a physical mobile device or a desktop target.',
    );
  }
  return {'targetPlatform': platform, 'sdk': device['sdk']};
}

// Only a positive Mesa software detection identifies an emulated device.
// An OpenGL backend alone does not establish that a GPU handled the work.
Map<String, Object> linuxRendererReport(Object? data) {
  if (data is! Map || !data.containsKey('linuxRenderer')) return {};
  final backend = data['linuxRenderer'];
  final software = data['mesaSoftwareDetected'];
  if ((backend != 'software' && backend != 'opengl') || software is! bool) {
    throw const FormatException('Invalid Linux renderer information');
  }
  return {'linuxRenderer': backend, 'mesaSoftwareDetected': software};
}

Map<String, int> frameReport(Object? data, String name) {
  final values = data is Map ? data[name] : null;
  if (values is! Map) throw FormatException('Missing $name measurements');
  final result = <String, int>{};
  for (final key in [
    if (name == 'scene') ...['paints', 'minCells', 'maxCells'],
    if (name == 'reference') ...['paints', 'widthPx', 'heightPx'],
    'frames',
    'elapsedUs',
    'intervalP95Us',
    'buildOverBudget',
    'rasterOverBudget',
    'buildP95Us',
    'rasterP95Us',
    'p95Us',
    'overBudget',
  ]) {
    final value = values[key];
    if (value is! int || value < 0) throw FormatException('Invalid $name.$key');
    result[key] = value;
  }
  if (result['frames']! < 2 ||
      result['elapsedUs'] == 0 ||
      result['overBudget']! > result['frames']! ||
      result['buildOverBudget']! > result['overBudget']! ||
      result['rasterOverBudget']! > result['overBudget']! ||
      result['buildP95Us']! > result['p95Us']! ||
      result['rasterP95Us']! > result['p95Us']!) {
    throw FormatException('Inconsistent $name frame counts');
  }
  if (name == 'scene' &&
      (result['paints']! < 2 ||
          result['minCells']! < 1 ||
          result['minCells']! > result['maxCells']! ||
          result['maxCells']! > 160 * 56)) {
    throw const FormatException(
      'Missing scene motion or invalid grid dimensions',
    );
  }
  if (name == 'reference' &&
      (result['paints']! < 2 ||
          result['widthPx']! < 1 ||
          result['heightPx']! < 1)) {
    throw const FormatException(
      'Missing reference motion or invalid window size',
    );
  }
  return result;
}

Future<void> profileNative(
  String id,
  Future<void> Function(
    List<String>,
    String, {
    Map<String, String>? environment,
  })
  exec,
) async {
  final devices = await Process.run(
    'flutter',
    ['devices', '--machine'],
    workingDirectory: 'native',
    runInShell: Platform.isWindows,
  );
  if (devices.exitCode != 0) {
    throw ProcessException(
      'flutter',
      ['devices', '--machine'],
      devices.stderr.toString(),
      devices.exitCode,
    );
  }
  final target = profileTarget(jsonDecode(devices.stdout as String), id);
  final output = Directory(p.join('native', 'build', 'arcane_profiles'));
  await output.create(recursive: true);
  // Each drive gets an empty directory. Never report stale timings if the
  // driver succeeds without writing its response.
  final session = await output.createTemp('run-');
  final raw = File(p.join(session.path, 'integration_response_data.json'));
  await exec(
    [
      'flutter',
      'drive',
      '-d',
      id,
      '--profile',
      if (File(p.join('native', '.dart_tool', 'package_config.json'))
          .existsSync())
        '--no-pub',
      '--driver=test_driver/integration_test.dart',
      '--target=integration_test/showcase_test.dart',
    ],
    'native',
    environment: {'FLUTTER_TEST_OUTPUTS_DIR': session.absolute.path},
  );
  if (!await raw.exists()) {
    throw StateError(
      'Flutter returned no integration response in ${session.path}.',
    );
  }
  final data = jsonDecode(await raw.readAsString());
  final renderer = linuxRendererReport(data);
  final metrics = {
    for (final name in ['scroll', 'scene']) name: frameReport(data, name),
    // Older generated hosts only supply the two app exercises.
    if (data is Map && data.containsKey('reference'))
      'reference': frameReport(data, 'reference'),
  };
  final report = File(p.join(session.path, 'profile.json'));
  await report.writeAsString(
    const JsonEncoder.withIndent('  ').convert({
      'recordedUtc': DateTime.now().toUtc().toIso8601String(),
      'mode': 'profile',
      ...target,
      ...renderer,
      'budgetUs': 16667,
      'sampling': 'exercise-only',
      'percentile': 'nearest-rank',
      ...metrics,
    }),
  );
  if (renderer.isNotEmpty) {
    final mesa = renderer['mesaSoftwareDetected'] == true;
    stdout.writeln(
      'Linux renderer ${renderer["linuxRenderer"]}'
      '${mesa ? " on a Mesa software device" : ""}',
    );
  }
  for (final entry in metrics.entries) {
    final values = entry.value;
    String ms(String key) => (values[key]! / 1000).toStringAsFixed(2);
    stdout.writeln(
      '${entry.key} ${ms("elapsedUs")} ms, ${values["frames"]} frames. '
      'p95 in ms — interval ${ms("intervalP95Us")}, build ${ms("buildP95Us")}, raster ${ms("rasterP95Us")}, total ${ms("p95Us")}. '
      'Frames over 16.67 ms — build ${values["buildOverBudget"]}, '
      'raster ${values["rasterOverBudget"]}, total ${values["overBudget"]}.',
    );
  }
  final scene = metrics['scene']!;
  stdout.writeln(
    'Scene paints ${scene["paints"]}, grid cells ${scene["minCells"]} to ${scene["maxCells"]}.',
  );
  stdout.writeln(report.path);
}
