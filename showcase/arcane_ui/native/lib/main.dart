import 'dart:io';

import 'package:flutter/services.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_app/app.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';

const linkScheme = 'dev.arcane.showcase';

Uri? decodeLink(Uri uri) {
  if (uri.scheme == linkScheme &&
      uri.authority == 'app' &&
      uri.hasAbsolutePath) {
    return Uri.parse(uri.toString().substring('$linkScheme://app'.length));
  }
  return localRoute(uri);
}

Future<bool> cameraAvailable() async {
  const camera = MethodChannel('dev.arcane.ui/camera');
  return await camera.invokeMethod<bool>('available') ?? false;
}

a.PlatformServices showcaseServices() {
  final services = nativeServices(
    cameraAvailable: Platform.isIOS ? cameraAvailable : null,
  );
  if (Platform.isAndroid || Platform.isIOS) {
    services.register(feedbackPulse, (_) async {
      try {
        await HapticFeedback.selectionClick();
        return const a.Result<void>.success(null);
      } on MissingPluginException catch (error) {
        return a.Result<void>.problem(a.ServiceStatus.unavailable, error);
      }
    });
  }
  return services;
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final slots = nativeSlots()
    ..register(hostMark, (text) => Chip(label: Text('Flutter · $text')));
  runApp(
    ArcaneApp(
      restorationScopeId: 'showcase',
      decodeLink: decodeLink,
      services: showcaseServices(),
      slots: slots,
      child: const Showcase(),
    ),
  );
}
