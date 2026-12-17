import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:arcane_app/app.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:web/web.dart' as web;

void registerFeedback(PlatformServices services) {
  final navigator = web.window.navigator;
  if (!navigator.has('vibrate')) return;
  services.register(
    feedbackPulse,
    (_) => navigator.vibrate(15.toJS)
        ? const Result<void>.success(null)
        : const Result<void>.problem(ServiceStatus.unavailable),
  );
}
