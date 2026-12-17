import 'package:flutter/services.dart';

/// Use the same family names as the original site. A clean checkout has only
/// the open alternatives. Optional local faces travel in the app's asset bundle.
Future<void> loadReaderFonts() async {
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  final files = manifest.listAssets();
  await Future.wait([
    for (final (family, fallback) in [
      ('Akzidenz-GroteskPro', 'Inter'),
      ('ITCAvantGardeStd', 'SpaceGrotesk'),
    ])
      _loadFamily(family, fallback, files),
  ]);
}

Future<void> _loadFamily(String family, String fallback, List<String> files) {
  final local = files.where((file) => file.startsWith('fonts/local/$family-'));
  final loader = FontLoader(family);
  final faces = local.isNotEmpty
      ? local
      : [
          for (final weight in [400, 500, 600, 700])
            'fonts/$fallback-$weight.ttf',
        ];
  for (final file in faces) {
    loader.addFont(rootBundle.load(file));
  }
  return loader.load();
}
