import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

Future<void> run(String dir, List<String> command) async {
  stdout.writeln('${p.basename(dir)}  ${command.join(' ')}');
  final process = await Process.start(
    command.first,
    command.skip(1).toList(),
    workingDirectory: dir,
    mode: ProcessStartMode.inheritStdio,
    runInShell: Platform.isWindows,
  );
  if (await process.exitCode != 0) throw StateError('Failed in $dir');
}

void verifyNativeSetup(String app) {
  String source(String path) =>
      File(p.join(app, 'native', path)).readAsStringSync();
  final name = p.basename(app);
  final windows = source('windows/runner/main.cpp');
  final linux = source('linux/runner/my_application.cc');
  if (!windows.contains('L"${name}_native"') ||
      !windows.contains('ARCANE_WINDOWS_RENDERER') ||
      !linux.contains('"${name}_native"') ||
      !linux.contains('ARCANE_LINUX_RENDERER')) {
    throw StateError('Missing generated desktop name or renderer selection');
  }
  for (final test in ['windows_release.py', 'linux_accessibility.py']) {
    if (!File(p.join(app, 'test', test)).existsSync()) {
      throw StateError('Missing desktop release test $test');
    }
  }
  final manifest = source('android/app/src/main/AndroidManifest.xml');
  final signing = source('android/app/build.gradle.kts');
  final applicationId = 'dev.arcane.${name}_native';
  if (!signing.contains('namespace = "$applicationId"') ||
      !signing.contains('applicationId = "$applicationId"') ||
      !signing.contains('ARCANE_ANDROID_SIGNING') ||
      !signing.contains('ARCANE_ANDROID_KEY_PROPERTIES') ||
      !signing.contains('signingConfig = signer')) {
    throw StateError('Missing Android application ID or signing configuration');
  }
  if ('android.permission.INTERNET'.allMatches(manifest).length != 1) {
    throw StateError('Expected one network permission for Android avatars');
  }
  for (final (attribute, resource, copies) in [
    ('fullBackupContent', 'backup_rules', 1),
    ('dataExtractionRules', 'data_extraction_rules', 2),
  ]) {
    final rules = source('android/app/src/main/res/xml/$resource.xml');
    if (!manifest.contains('android:$attribute="@xml/$resource"') ||
        'path="FlutterSecureStorage.xml"'.allMatches(rules).length != copies ||
        'path="FlutterSecureKeyStorage.xml"'.allMatches(rules).length !=
            copies) {
      throw StateError(
        'Missing Android secure storage exclusions in $resource',
      );
    }
  }
  for (final path in [
    'ios/Runner/Runner.entitlements',
    'macos/Runner/KeychainDebugProfile.entitlements',
    'macos/Runner/KeychainRelease.entitlements',
  ]) {
    if (!source(path).contains('<key>keychain-access-groups</key>')) {
      throw StateError('Missing Keychain configuration in $path');
    }
  }
  // A restricted entitlement on an ad hoc Mac build passes codesign
  // verification, but macOS refuses to launch it.
  for (final config in ['DebugProfile', 'Release']) {
    final path = 'macos/Runner/$config.entitlements';
    if (source(path).contains('<key>keychain-access-groups</key>')) {
      throw StateError('Unexpected Keychain entitlement in ad hoc $path');
    }
  }
  for (final config in ['Debug', 'Release']) {
    final settings = source('ios/Flutter/$config.xcconfig');
    if (!settings.contains('#include "Generated.xcconfig"') ||
        !settings.contains(
          'CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements',
        )) {
      throw StateError('Missing iOS runner configuration in $config');
    }
  }
  if (!source('ios/Runner/AppDelegate.swift')
          .contains('dev.arcane.ui/camera') ||
      !source('lib/main.dart').contains('dev.arcane.ui/camera')) {
    throw StateError('Missing iOS camera availability channel');
  }
}

Future<void> main(List<String> args) async {
  final options = args.toList();
  final themes = options.remove('--themes');
  final stage = p.normalize(p.absolute(options.single));
  final packages = <String, String>{};
  for (final item in Directory(stage).listSync().whereType<Directory>()) {
    final spec = File(p.join(item.path, 'pubspec.yaml'));
    if (!spec.existsSync()) continue;
    final name = loadYaml(spec.readAsStringSync())['name'] as String;
    if (name.startsWith('arcane_ui')) packages[name] = item.path;
  }
  if (packages.length != 7) throw StateError('Expected seven staged packages');
  // Pub ignores overrides files when building the publishable archive.
  // Include only reachable siblings to keep standalone Dart independent.
  final temporary = Directory.systemTemp.createTempSync('arcane_smoke_');
  final overrides = <File>[];
  void resolveLocally(String dir) {
    final names = <String>{};
    void collect(String path, {bool dev = false}) {
      final spec = loadYaml(
        File(p.join(path, 'pubspec.yaml')).readAsStringSync(),
      );
      for (final group in ['dependencies', if (dev) 'dev_dependencies']) {
        final dependencies = spec[group] as YamlMap?;
        if (dependencies == null) continue;
        for (final name in dependencies.keys.cast<String>()) {
          if (packages.containsKey(name) && names.add(name)) {
            collect(packages[name]!);
          }
          if (name == 'arcane_app') collect(p.join(path, '../app'));
        }
      }
    }

    collect(dir, dev: true);
    if (names.isEmpty) return;
    final file = File(p.join(dir, 'pubspec_overrides.yaml'))
      ..createSync(exclusive: true);
    overrides.add(file);
    file.writeAsStringSync(
      'dependency_overrides:\n${names.map((n) => "  $n: {path: '${packages[n]!.replaceAll("'", "''")}'}").join('\n')}\n',
    );
  }

  try {
    for (final entry in packages.entries) {
      resolveLocally(entry.value);
      final tool = entry.key == 'arcane_ui_flutter' ? 'flutter' : 'dart';
      await run(entry.value, [tool, 'pub', 'publish', '--dry-run']);
      await run(entry.value, ['dart', 'analyze', 'lib']);
    }
    final cli = p.join(packages['arcane_ui_cli']!, 'bin', 'arcane.dart');
    final app = p.join(temporary.path, 'field_notes');
    await run(temporary.path, [
      'dart',
      cli,
      'create',
      'field_notes',
      '--no-pub',
      '--ci',
    ]);
    verifyNativeSetup(app);
    final workflow = File(p.join(app, '.github/workflows/arcane.yml'));
    if (!workflow.existsSync() ||
        Directory(p.join(app, 'packages')).existsSync()) {
      throw StateError(
        'Expected a workflow with hosted framework dependencies',
      );
    }
    for (final part in ['app', 'web', 'native']) {
      final spec = loadYaml(
        File(p.join(app, part, 'pubspec.yaml')).readAsStringSync(),
      ) as YamlMap;
      for (final group in ['dependencies', 'dev_dependencies']) {
        final deps = spec[group] as YamlMap?;
        if (deps == null) continue;
        for (final entry in deps.entries) {
          if (entry.key.toString().startsWith('arcane_ui') &&
              entry.value is! String) {
            throw StateError(
              'Expected a hosted version for ${entry.key} in $part',
            );
          }
        }
      }
    }
    for (final part in ['app', 'web', 'native']) {
      final dir = p.join(app, part);
      resolveLocally(dir);
      await run(dir, [part == 'native' ? 'flutter' : 'dart', 'pub', 'get']);
    }
    if (themes) {
      await run(app, ['dart', cli, 'verify-themes']);
    } else {
      await run(app, ['dart', cli, 'build', 'web']);
      await run(p.join(app, 'native'), ['flutter', 'test']);
      await run(p.join(app, 'web'), ['dart', 'test']);
    }
    final webFont = File(
      p.join(
        app,
        'web/build/jaspr/packages/arcane_ui_jaspr/fonts/lucide.woff2',
      ),
    );
    if (!webFont.existsSync() || webFont.lengthSync() == 0) {
      throw StateError('The generated site is missing the icon font');
    }
  } finally {
    for (final file in overrides) {
      if (file.existsSync()) file.deleteSync();
    }
    temporary.deleteSync(recursive: true);
  }
}
