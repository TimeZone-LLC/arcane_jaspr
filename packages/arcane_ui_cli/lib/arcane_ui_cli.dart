import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';
import 'package:watcher/watcher.dart';
import 'package:arcane_ui_cli/src/boundaries.dart';
import 'package:arcane_ui_cli/src/inventory.dart';
import 'package:arcane_ui_cli/src/distribution.dart';
import 'package:arcane_ui_cli/src/flutter_tests.dart';
import 'package:arcane_ui_cli/src/template.dart';
import 'package:arcane_ui_cli/src/profile.dart';
import 'package:arcane_ui_cli/src/migration.dart';
import 'package:arcane_ui_cli/src/web_build.dart';

export 'package:arcane_ui_cli/src/distribution.dart' show frameworkRoot;

const usage = '''
arcane create <new_directory> [--no-pub] [--ci]
arcane doctor
arcane check
arcane verify-themes [--webkit]
arcane profile <device-id>
arcane run web macos [device-id ...] [--snapshot]
arcane build web android ios macos windows linux
arcane inventory [--check]
arcane migrate <file.dart|directory> [--write]
''';
const targets = ['web', 'android', 'ios', 'macos', 'windows', 'linux'];
Future<void> runArcane(List<String> args) async {
  final root = await frameworkRoot();
  final rest = args.skip(1).toList();
  switch (args.firstOrNull) {
    case 'inventory':
      final checkout = [Directory.current.path, root]
          .where(
            (path) =>
                File(p.join(path, 'lib', 'arcane_jaspr.dart')).existsSync() &&
                File(p.join(path, 'packages', 'arcane_ui', 'pubspec.yaml'))
                    .existsSync(),
          )
          .firstOrNull;
      if (checkout == null) {
        throw StateError(
          'Run inventory from a resolved arcane_jaspr checkout.',
        );
      }
      await inventory(checkout, check: rest.contains('--check'));
    case 'create':
      final resolve = !rest.remove('--no-pub');
      final ci = rest.remove('--ci');
      if (rest.length != 1 || rest.first.startsWith('-')) {
        throw ArgumentError(
          'Use arcane create <new_directory> [--no-pub] [--ci]',
        );
      }
      await generate(root, rest.single, resolve: resolve, ci: ci);
    case 'doctor':
      for (final command in [
        ['dart', '--version'],
        ['jaspr', '--version'],
        ['flutter', 'doctor'],
        ['flutter', 'devices'],
        ['flutter', 'emulators'],
      ]) {
        try {
          await _exec(command, '.');
        } on ProcessException catch (e) {
          stderr.writeln(e);
          exitCode = 1;
        }
      }
    case 'profile':
      if (rest.length != 1 || rest.first.startsWith('-')) {
        throw ArgumentError('Use arcane profile <device-id>');
      }
      await checkProject();
      await profileNative(rest.single, _exec);
    case 'verify-themes':
      final webkit = rest.remove('--webkit');
      if (rest.isNotEmpty) {
        throw ArgumentError('arcane verify-themes [--webkit]');
      }
      await verifyThemes(webkit: webkit);
    case 'check':
      await checkProject();
    case 'migrate':
      final write = rest.remove('--write');
      if (rest.length != 1 || rest.single.startsWith('-')) {
        throw ArgumentError('arcane migrate <file.dart|directory> [--write]');
      }
      final target = rest.single;
      await migrate(
        root,
        Directory(target).existsSync() ? Directory(target) : File(target),
        write: write,
      );
    case 'run':
      final snapshot = rest.remove('--snapshot');
      await _run(rest, snapshot);
    case 'build':
      if (rest.isEmpty || !rest.every(targets.contains)) {
        throw ArgumentError('Choose from $targets');
      }
      await checkProject();
      for (final target in rest) {
        if (target == 'web') {
          await _buildWeb();
          continue;
        }
        final platform = switch (target) {
          'ios' => 'macos',
          'android' => Platform.operatingSystem,
          _ => target,
        };
        if (platform != Platform.operatingSystem) {
          throw UnsupportedError('Use the $platform CI runner for $target');
        }
        await _exec([
          'flutter',
          'build',
          target == 'android' ? 'apk' : target,
          '--release',
          if (target == 'ios') '--no-codesign',
        ], 'native');
        if (target == 'macos') await _verifyMacBundle();
      }
    case null || '--help' || 'help':
      stdout.writeln(usage);
    default:
      throw ArgumentError(usage);
  }
}

/// Flutter can finish an incremental build with a stale outer signature.
Future<void> _verifyMacBundle() async {
  const output = 'build/macos/Build/Products/Release';
  final name = (await File(
    'native/macos/Flutter/ephemeral/.app_filename',
  ).readAsString()).trim();
  if (!name.endsWith('.app') || name != p.basename(name)) {
    throw StateError('Invalid macOS app name in .app_filename');
  }
  final bundle = p.join(output, name);
  try {
    await _exec([
      'codesign',
      '--verify',
      '--strict',
      '--deep',
      bundle,
    ], 'native');
  } on ProcessException catch (error) {
    throw StateError(
      'macOS signature verification failed for native/$bundle. '
      'Move the generated app out of the Release folder and run arcane build macos again. '
      'If verification still fails, check signing in Xcode. $error',
    );
  }
}

Future<Process> _start(
  List<String> command,
  String dir,
  String label, {
  void Function(String)? onLine,
  Map<String, String>? environment,
}) async {
  final child = await Process.start(
    command.first,
    command.skip(1).toList(),
    workingDirectory: dir,
    environment: environment,
    runInShell: Platform.isWindows,
  );
  void pipe(Stream<List<int>> stream, IOSink sink) => stream
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .listen((line) => sink.writeln('[$label] $line'));
  if (onLine == null) {
    pipe(child.stdout, stdout);
  } else {
    child.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(onLine);
  }
  pipe(child.stderr, stderr);
  return child;
}

Future<void> _buildWeb() => withJasprBuildLock(() async {
  await _exec(['jaspr', 'build'], 'web');
  await verifyWebOutput(Directory('web/build/jaspr'));
});

Future<void> _exec(
  List<String> command,
  String dir, {
  Map<String, String>? environment,
}) async {
  final child = await _start(
    command,
    dir,
    command.first,
    environment: environment,
  );
  final code = await child.exitCode;
  if (code != 0) {
    throw ProcessException(
      command.first,
      command.skip(1).toList(),
      'Failed in $dir',
      code,
    );
  }
}

Future<void> generate(
  String root,
  String destination, {
  bool resolve = true,
  bool ci = false,
}) async {
  final dir = Directory(p.absolute(destination));
  if (dir.existsSync() || File(dir.path).existsSync()) {
    throw FileSystemException('Choose a new directory', dir.path);
  }
  final name = p.basename(dir.path);
  if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(name)) {
    throw ArgumentError('Use a lower_case project name');
  }
  final asset = await Isolate.resolvePackageUri(
    Uri.parse('package:arcane_ui_cli/src/showcase.json'),
  );
  final bundle = asset == null ? null : File.fromUri(asset);
  final hosted = bundle != null && bundle.existsSync();
  final sources = hosted
      ? (jsonDecode(bundle.readAsStringSync()) as Map).cast<String, String>()
      : {
          for (final path in templateFiles)
            path: File(p.join(root, 'showcase', 'arcane_ui', path))
                .readAsStringSync(),
        };
  dir.createSync(recursive: true);
  await _exec([
    'flutter',
    'create',
    '--empty',
    '--no-pub',
    '--platforms=android,ios,macos,windows,linux',
    '--org=dev.arcane',
    '--project-name=${name}_native',
    'native',
  ], dir.path);
  final scheme = "dev.arcane.${name.replaceAll('_', '-')}";
  final packageRoot = p.join(
    ci && !hosted ? dir.resolveSymbolicLinksSync() : root,
    'packages',
  );
  if (ci) {
    // Hosted templates already have version constraints. Checkout templates
    // need their local dependencies inside the generated repository.
    if (!hosted) bundleFramework(root, packageRoot);
    File(p.join(dir.path, '.github', 'workflows', 'arcane.yml'))
      ..createSync(recursive: true)
      ..writeAsStringSync(sources[workflowTemplate]!);
  }
  for (final relative in projectFiles) {
    final file = File(p.join(dir.path, relative))..createSync(recursive: true);
    final packages = p
        .relative(
          packageRoot,
          from: p.join(
            dir.resolveSymbolicLinksSync(),
            relative.split('/').first,
          ),
        )
        .replaceAll('\\', '/');
    var source = sources[relative]!;
    if (relative.endsWith('yaml')) {
      source = source.replaceAllMapped(
        RegExp(r'path: \.\./\.\./\.\./packages/(\w+)'),
        (m) => 'path: ${jsonEncode("$packages/${m[1]}")}',
      );
      if (relative == 'native/pubspec.yaml') {
        source = source.replaceFirst(
          'name: arcane_native',
          'name: ${name}_native',
        );
      }
    }
    if (relative.startsWith('native/') && relative.endsWith('.dart')) {
      source = source.replaceAll(
        'package:arcane_native/',
        'package:${name}_native/',
      );
    }
    if (relative == 'native/lib/main.dart') {
      source = source.replaceAll('dev.arcane.showcase', scheme);
    }
    if (relative == 'native/android/app/build.gradle.kts') {
      source = source.replaceAll(
        'dev.arcane.arcane_native',
        'dev.arcane.${name}_native',
      );
    }
    if (relative == 'native/linux/runner/my_application.cc' ||
        relative == 'native/windows/runner/main.cpp') {
      source = source.replaceAll('"arcane_native"', '"${name}_native"');
    }
    file.writeAsStringSync(source);
  }
  // Flutter's Profile configuration also uses Release.xcconfig. Append the
  // runner setting without replacing includes installed by the toolchain.
  for (final config in ['Debug', 'Release']) {
    File(p.join(dir.path, 'native/ios/Flutter/$config.xcconfig'))
        .writeAsStringSync(
          '\nCODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements\n',
          mode: FileMode.append,
        );
  }
  for (final path in [
    'ios/Runner/Info.plist',
    'macos/Runner/DebugProfile.entitlements',
    'macos/Runner/Release.entitlements',
  ]) {
    final file = File(p.join(dir.path, 'native', path));
    final source = sources['native/$path']!;
    final entries = RegExp(
      r'<key>(NSCameraUsageDescription|NSPhotoLibraryUsageDescription|com\.apple\.security\.(files\.user-selected\.read-only|network\.client))</key>\s*(<string>[^<]*</string>|<true/>)',
    ).allMatches(source);
    final original = file.readAsStringSync();
    final insert = entries
        .where((m) => !original.contains(m[1]!))
        .map((m) => '\t${m[0]}')
        .join('\n');
    final end = original.lastIndexOf('</dict>');
    file.writeAsStringSync(original.replaceRange(end, end, '$insert\n'));
  }
  void insertManifest(
    String relative,
    String anchor,
    String pattern, {
    RegExp? existing,
  }) {
    final file = File(p.join(dir.path, 'native', relative));
    final original = file.readAsStringSync();
    if (existing?.hasMatch(original) ?? false) return;
    final example = sources['native/$relative']!;
    final declaration = RegExp(
      pattern,
      dotAll: true,
    ).firstMatch(example)?.group(0);
    if (declaration == null || !original.contains(anchor)) {
      throw FormatException(
        'Could not configure the platform manifest in $relative',
      );
    }
    final start = original.indexOf(anchor);
    final indent = original.substring(
      original.lastIndexOf('\n', start) + 1,
      start,
    );
    file.writeAsStringSync(
      original.replaceFirst(
        anchor,
        '${declaration.replaceAll("dev.arcane.showcase", scheme)}\n$indent$anchor',
      ),
    );
  }

  insertManifest(
    'ios/Runner/Info.plist',
    '<key>NSCameraUsageDescription</key>',
    r'<key>CFBundleURLTypes</key>.*?</dict>\s*</array>',
  );
  insertManifest(
    'android/app/src/main/AndroidManifest.xml',
    '<application',
    r'<uses-permission android:name="android.permission.INTERNET" />',
    existing: RegExp(
      r"""<uses-permission\s+[^>]*android:name\s*=\s*["']android\.permission\.INTERNET["']""",
    ),
  );
  insertManifest(
    'android/app/src/main/AndroidManifest.xml',
    'android:label=',
    r'android:fullBackupContent="@xml/backup_rules"\s+android:dataExtractionRules="@xml/data_extraction_rules"',
  );
  insertManifest(
    'android/app/src/main/AndroidManifest.xml',
    '</activity>',
    r'<intent-filter>\s*<action android:name="android.intent.action.VIEW".*?</intent-filter>',
  );
  for (final folder in [
    'screens',
    'components',
    'services',
    'models',
    'themes',
  ]) {
    Directory(p.join(dir.path, 'app/lib', folder)).createSync();
  }
  Directory(p.join(dir.path, 'test')).createSync();
  File(p.join(dir.path, 'arcane.yaml'))
      .writeAsStringSync('name: $name\ntargets: $targets\n');
  File(p.join(dir.path, '.gitignore'))
      .writeAsStringSync('.dart_tool/\nbuild/\nnode_modules/\n.idea/\n*.iml\n');
  if (!resolve) {
    stdout.writeln(
      'Created $name. Resolve dependencies in app, web and native.',
    );
    return;
  }
  for (final package in ['app', 'web', 'native']) {
    await _exec([
      package == 'native' ? 'flutter' : 'dart',
      'pub',
      'get',
    ], p.join(dir.path, package));
  }
  stdout.writeln(
    'Created $name. Run arcane build web to generate client options.',
  );
}

File _packageLibrary(String project, String name) {
  final config = File(p.join(project, '.dart_tool', 'package_config.json'))
      .absolute;
  if (!config.existsSync()) {
    throw StateError('Resolve the $project dependencies first.');
  }
  final packages = jsonDecode(config.readAsStringSync())['packages'] as List;
  final entry = packages.where((e) => e['name'] == name).firstOrNull;
  if (entry == null) {
    throw StateError('The $project host does not resolve $name.');
  }
  final root = config.uri.resolve(entry['rootUri'] as String);
  final directory = root.path.endsWith('/')
      ? root
      : root.replace(path: '${root.path}/');
  return File.fromUri(
    directory.resolve(entry['packageUri'] as String).resolve('$name.dart'),
  );
}

/// Inspect the packages actually selected by the app and its hosts, including
/// applications generated from a versioned CLI outside the framework checkout.
Future<void> verifyThemes({bool webkit = false}) async {
  await checkProject();
  final shared = _packageLibrary('app', 'arcane_ui');
  for (final project in ['web', 'native']) {
    if (_packageLibrary(project, 'arcane_ui').resolveSymbolicLinksSync() !=
        shared.resolveSymbolicLinksSync()) {
      throw StateError(
        'Resolve the same arcane_ui library in app and $project.',
      );
    }
  }
  final symbols = await exportsOf(shared.path, project: 'app/lib');
  final matrix = rendererMatrix(
    symbols,
    _packageLibrary('web', 'arcane_ui_jaspr'),
    _packageLibrary('native', 'arcane_ui_flutter'),
  );
  stdout.writeln(
    '${matrix.length} shared widget types have dispatch paths on both hosts.',
  );
  await _exec(['dart', 'run', 'tool/verify.dart'], 'app');
  await verifyFlutterTests('native', (dir, command) => _exec(command, dir));
  await _buildWeb();
  await _exec(['dart', 'test'], 'web');
  await _exec([
    'dart',
    'test',
    '-p',
    'chrome',
    'test/dashboard_browser_test.dart',
  ], 'web');
  if (!Directory('test/node_modules/playwright').existsSync() ||
      !Directory('test/node_modules/axe-core').existsSync()) {
    await _exec([
      'npm',
      'install',
      '--ignore-scripts',
      '--no-audit',
      '--no-fund',
    ], 'test');
  }
  await _exec(['npm', 'test'], 'test');
  if (webkit) await _exec(['npm', 'run', 'test:webkit'], 'test');
  stdout.writeln(
    'Local theme checks passed. Physical device and platform certification remain separate.',
  );
}

Future<void> checkProject() async {
  final config = loadYaml(File('arcane.yaml').readAsStringSync()) as YamlMap;
  final supported = config['targets'] as List;
  if (supported.any((target) => !targets.contains(target))) {
    throw const FormatException('Unsupported target in arcane.yaml');
  }
  YamlMap readSpec(String dir) =>
      loadYaml(File('$dir/pubspec.yaml').readAsStringSync()) as YamlMap;

  final app = readSpec('app');
  final appName = app['name'] as String;
  for (final dir in ['app', 'web', 'native']) {
    final spec = dir == 'app' ? app : readSpec(dir);
    final deps = (spec['dependencies'] as YamlMap).keys.cast<String>().toSet();
    final forbidden = switch (dir) {
      'app' => {
        'flutter',
        'jaspr',
        'web',
        'universal_web',
        'arcane_jaspr',
        'arcane_ui_flutter',
        'arcane_ui_jaspr',
      },
      'web' => {'flutter', 'arcane_ui_flutter'},
      _ => {'jaspr', 'arcane_ui_jaspr'},
    };
    validateDependencies(dir, spec['name'] as String, deps, forbidden);
    if (dir == 'app') continue;
    final adapter = dir == 'web' ? 'arcane_ui_jaspr' : 'arcane_ui_flutter';
    for (final requiredPackage in [appName, adapter]) {
      if (!deps.contains(requiredPackage)) {
        throw FormatException(
          'Missing dependency on $requiredPackage in $dir/pubspec.yaml',
        );
      }
    }
  }
  validateImports('app/lib');
  await _exec(['dart', 'analyze', 'lib'], 'app');
}

Future<void> _run(List<String> devices, bool snapshot) async {
  if (devices.isEmpty || devices.toSet().length != devices.length) {
    throw ArgumentError('Choose unique target IDs');
  }
  await checkProject();
  final jobs = <String, Process>{};
  final sessions = <String, String>{};
  var nextId = 0;
  void flutterEvent(String device, String line) {
    if (!line.startsWith('[{')) {
      stdout.writeln('[$device] $line');
      return;
    }
    final events = jsonDecode(line) as List;
    for (final event in events) {
      final name = event['event'];
      final params = event['params'];
      if (name == 'app.started') {
        sessions[device] = params['appId'] as String;
        stdout.writeln('[$device] Ready for hot reload');
      } else if (name == 'app.log') {
        stdout.writeln('[$device] ${params['log']}');
      } else if (name == 'app.progress' && params['message'] != null) {
        stdout.writeln('[$device] ${params['message']}');
      } else if (event['error'] != null || event['result'] != null) {
        stdout.writeln('[$device] ${event['error'] ?? event['result']}');
        if (event['error'] != null ||
            (event['result'] is Map && event['result']['code'] != 0)) {
          stderr.writeln(
            '[$device] Reload failed. Check the compiler output and use R for changes requiring restart.',
          );
        }
      }
    }
  }

  void send(String device, String method, [bool full = false]) {
    final app = sessions[device];
    if (app == null) return;
    jobs[device]!.stdin.writeln(
      jsonEncode([
        {
          'id': ++nextId,
          'method': method,
          'params': {
            'appId': app,
            if (method == 'app.restart') ...{
              'fullRestart': full,
              'debounce': true,
              'pause': false,
            },
          },
        },
      ]),
    );
  }

  final stopped = Completer<int>();
  Timer? timer;
  final watchers = <StreamSubscription>[];
  try {
    for (final id in devices) {
      if (id.startsWith('-')) throw ArgumentError.value(id, 'device');
      final web = id == 'web';
      final flags = [if (snapshot) '--dart-define=ARCANE_SNAPSHOT=true'];
      final child = await _start(
        web
            ? ['jaspr', 'serve', '--mode', 'refresh', ...flags]
            : ['flutter', 'run', '--machine', '-d', id, ...flags],
        web ? 'web' : 'native',
        id,
        onLine: web ? null : (line) => flutterEvent(id, line),
      );
      jobs[id] = child;
      child.exitCode.then((code) {
        if (!stopped.isCompleted) stopped.complete(code);
      });
    }
    void reload(bool full) {
      for (final entry in jobs.entries) {
        if (entry.key != 'web') send(entry.key, 'app.restart', full);
      }
    }

    watchers.add(
      ProcessSignal.sigint.watch().listen((_) {
        if (!stopped.isCompleted) stopped.complete(0);
      }),
    );
    watchers.add(
      DirectoryWatcher(p.absolute('app/lib')).events.listen((event) {
        if (!event.path.endsWith('.dart')) return;
        timer?.cancel();
        timer = Timer(const Duration(milliseconds: 250), () => reload(false));
      }),
    );
    if (stdin.hasTerminal) {
      watchers.add(
        stdin.transform(utf8.decoder).transform(const LineSplitter()).listen((
          key,
        ) {
          if (key == 'q' && !stopped.isCompleted) stopped.complete(0);
          if (key == 'R' || key == 'r') reload(key == 'R');
        }),
      );
    }
    stdout.writeln(
      'Jaspr refreshes browser modules. Flutter reloads shared edits. Enter R to restart native hosts or q to quit. Restart this command after plugin or manifest edits.',
    );
    exitCode = await stopped.future;
  } finally {
    timer?.cancel();
    for (final watcher in watchers) {
      await watcher.cancel();
    }
    for (final device in sessions.keys) {
      send(device, 'app.stop');
    }
    for (final job in jobs.entries) {
      if (job.key == 'web') {
        await _stopWeb(job.value);
      }
      await job.value.exitCode.timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          job.value.kill();
          return -1;
        },
      );
    }
  }
}

Future<void> _stopWeb(Process launcher) async {
  if (Platform.isWindows) {
    await Process.run('taskkill', ['/PID', '${launcher.pid}', '/T', '/F']);
    return;
  }
  // The generated launcher can run the snapshot directly or use an
  // intermediate 'dart pub global run' when the active SDK has changed.
  // Jaspr itself must receive the interrupt to shut down its build daemon.
  var pid = launcher.pid;
  try {
    for (var depth = 0; depth < 3; depth++) {
      final children = await Process.run('pgrep', [
        '-P',
        '$pid',
        '-f',
        'jaspr.* serve',
      ]);
      if (children.exitCode != 0) break;
      final child = int.tryParse(children.stdout.toString().trim());
      if (child == null) break;
      pid = child;
    }
  } on ProcessException {
    // A minimal host might not provide pgrep.
  }
  if (pid == launcher.pid || !Process.killPid(pid, ProcessSignal.sigint)) {
    launcher.kill(ProcessSignal.sigint);
  }
}
