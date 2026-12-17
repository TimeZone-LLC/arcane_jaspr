import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_flutter/src/attachments.dart';
import 'package:arcane_ui_flutter/src/image_recovery.dart';
import 'package:flutter/services.dart' as f;
import 'package:flutter/widgets.dart' as f;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

Future<Result<T>> _attempt<T>(Future<T> Function() action) async {
  try {
    return Result.success(await action());
  } on f.MissingPluginException catch (e) {
    return Result.problem(ServiceStatus.unavailable, e);
  } on f.PlatformException catch (e) {
    if (e.code == 'KeyringLocked') {
      return Result.problem(ServiceStatus.unavailable, e);
    }
    // Apple supplies a stable OSStatus even when the message is localized.
    if (e.code == 'Unexpected security result code') {
      final status = switch (e.details) {
        -128 => ServiceStatus.cancelled, // errSecUserCanceled
        -25293 => ServiceStatus.permissionDenied, // errSecAuthFailed
        // No keychain, protected data locked, or missing entitlement.
        -25291 || -25308 || -34018 => ServiceStatus.unavailable,
        _ => ServiceStatus.failure,
      };
      return Result.problem(status, e);
    }
    final code = e.code.toLowerCase();
    if (code == 'multiple_request' ||
        code == 'cancelled' ||
        code == 'canceled') {
      return Result.problem(ServiceStatus.cancelled, e);
    }
    return Result.problem(
      code.contains('denied') || code.contains('restricted')
          ? ServiceStatus.permissionDenied
          : code.contains('unavailable') || code.contains('no_available')
          ? ServiceStatus.unavailable
          : ServiceStatus.failure,
      e,
    );
  } on FileSystemException catch (e) {
    return Result.problem(
      [1, 5, 13].contains(e.osError?.errorCode)
          ? ServiceStatus.permissionDenied
          : ServiceStatus.failure,
      e,
    );
  }
}

Future<Result<SharedFile>> _pick(Future<XFile?> Function() pick) async {
  final result = await _attempt(pick);
  if (!result.ok) return Result.problem(result.status, result.error);
  final x = result.value;
  if (x == null) return const Result.problem(ServiceStatus.cancelled);
  return _sharedFileResult(x);
}

Future<Result<SharedFile>> _sharedFileResult(XFile file) async => _attempt(
  () async => SharedFile(
    file.name,
    await file.length(),
    file.openRead,
    mimeType: file.mimeType,
    handle: file,
  ),
);

/// Pass [cameraAvailable] to check device hardware before opening the camera.
/// The callback runs only on a capture request and should not ask permission.
PlatformServices nativeServices({Future<bool> Function()? cameraAvailable}) {
  f.AppLifecycleListener? listener;
  late StreamController<AppLifecycle> lifecycle;
  lifecycle = StreamController.broadcast(
    onListen: () {
      listener = f.AppLifecycleListener(
        onStateChange: (value) => lifecycle.add(switch (value) {
          f.AppLifecycleState.resumed => AppLifecycle.active,
          f.AppLifecycleState.inactive => AppLifecycle.inactive,
          f.AppLifecycleState.hidden => AppLifecycle.hidden,
          f.AppLifecycleState.paused => AppLifecycle.paused,
          f.AppLifecycleState.detached => AppLifecycle.detached,
        }),
      );
    },
    onCancel: () {
      listener?.dispose();
      listener = null;
    },
  );
  final services = PlatformServices(lifecycle: lifecycle.stream);
  late final prefs = SharedPreferencesAsync();
  const secure = FlutterSecureStorage();
  const imagePending = 'arcane_ui.image_picker.pending';
  final recovery = Platform.isAndroid
      ? AndroidImageRecovery(
          pending: () async => await prefs.getBool(imagePending) ?? false,
          setPending: (value) => value
              ? prefs.setBool(imagePending, true)
              : prefs.remove(imagePending),
        )
      : null;
  Future<Result<SharedFile>> pickImage(ImageSource source) {
    Future<Result<SharedFile>> pick() => _pick(
      () => ImagePicker().pickImage(source: source, requestFullMetadata: false),
    );
    return recovery?.pick(pick) ?? pick();
  }

  if (recovery != null) {
    services.register(
      Operation.recoverImage,
      (_) => recovery.recover(() async {
        final result = await _attempt(() async {
          final lost = await ImagePicker().retrieveLostData();
          if (lost.exception case final error?) throw error;
          return lost.files?.lastOrNull ?? lost.file;
        });
        if (!result.ok) {
          return Result<SharedFile?>.problem(result.status, result.error);
        }
        final file = result.value;
        if (file == null) return const Result<SharedFile?>.success(null);
        return _sharedFileResult(file);
      }),
    );
  }
  if (Platform.isIOS || Platform.isAndroid) {
    services.register(Operation.camera, (_) async {
      if (cameraAvailable != null) {
        final available = await _attempt(cameraAvailable);
        if (!available.ok) {
          return Result<SharedFile>.problem(available.status, available.error);
        }
        if (available.value != true) {
          return const Result<SharedFile>.problem(ServiceStatus.unavailable);
        }
      }
      return pickImage(ImageSource.camera);
    });
  }
  services.register(Operation.photo, (_) => pickImage(ImageSource.gallery));
  services.register(Operation.validateImage, (bytes) async {
    // Decode a small first frame. A filename, MIME type or header alone
    // cannot establish that the image data is readable.
    if (bytes.isEmpty) return const Result<void>.problem(ServiceStatus.failure);
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 1,
      targetHeight: 1,
    );
    try {
      final frame = await codec.getNextFrame();
      frame.image.dispose();
      return const Result<void>.success(null);
    } finally {
      codec.dispose();
    }
  });
  services.register(Operation.pick, (_) => _pick(() => openFile()));
  services.register(
    Operation.save,
    (file) => _attempt<void>(() async {
      final path = await attachmentFile(file.name, writing: true);
      final temp = await path.parent.createTemp('arcane-');
      try {
        final target = File.fromUri(temp.uri.resolve('data'));
        // XFile can expose Stream<Uint8List>. Calling pipe on that stream
        // narrows its consumer type and rejects a normal file IOSink.
        final sink = target.openWrite();
        try {
          await sink.addStream(file.checkedRead());
          await sink.flush();
        } finally {
          await sink.close();
        }
        if (await target.length() != file.length) {
          throw const FileSystemException('Incomplete file transfer');
        }
        await target.rename(path.path);
      } finally {
        await temp.delete(recursive: true);
      }
    }),
  );
  services.register(
    Operation.store,
    (file) => services.call(Operation.save, file),
  );
  services.register(
    Operation.load,
    (name) => _attempt(() async {
      final file = await attachmentFile(name, writing: false);
      return SharedFile(name, await file.length(), () => readAttachment(name));
    }),
  );
  services.register(
    Operation.copy,
    (text) => _attempt(() => f.Clipboard.setData(f.ClipboardData(text: text))),
  );
  services.register(
    Operation.paste,
    (_) => _attempt(
      () async => (await f.Clipboard.getData('text/plain'))?.text ?? '',
    ),
  );
  services.register(
    Operation.read,
    (key) => _attempt(() => prefs.getString(key)),
  );
  services.register(
    Operation.write,
    (entry) => _attempt(() => prefs.setString(entry.key, entry.value)),
  );
  services.register(
    Operation.secureRead,
    (key) => _attempt(() => secure.read(key: key)),
  );
  services.register(
    Operation.secureWrite,
    (entry) => _attempt(() => secure.write(key: entry.key, value: entry.value)),
  );
  services.register(
    Operation.secureDelete,
    (key) => _attempt(() => secure.delete(key: key)),
  );
  services.register(
    Operation.online,
    (_) => _attempt(() async {
      // The Linux plugin requires NetworkManager and a system D-Bus. A
      // non-loopback address also works on hosts using another network stack.
      if (Platform.isLinux) {
        final interfaces = await NetworkInterface.list();
        return interfaces.any((adapter) => adapter.addresses.isNotEmpty);
      }
      return !(await Connectivity().checkConnectivity()).contains(
        ConnectivityResult.none,
      );
    }),
  );
  services.register(
    Operation.device,
    (_) => Result.success(Platform.operatingSystemVersion),
  );
  services.register(
    Operation.open,
    (url) => _attempt<void>(() async {
      if (!['https', 'http', 'mailto'].contains(url.scheme) ||
          !await launchUrl(url)) {
        throw StateError('Cannot open link');
      }
    }),
  );
  services.register(Operation.share, (text) async {
    final result = await _attempt(
      () => SharePlus.instance.share(
        ShareParams(
          text: text,
          sharePositionOrigin: const f.Rect.fromLTWH(1, 1, 1, 1),
        ),
      ),
    );
    if (!result.ok) return Result<void>.problem(result.status, result.error);
    return switch (result.value!.status) {
      ShareResultStatus.dismissed => const Result<void>.problem(
        ServiceStatus.cancelled,
      ),
      ShareResultStatus.unavailable => const Result<void>.problem(
        ServiceStatus.unavailable,
      ),
      _ => const Result<void>.success(null),
    };
  });
  return services;
}
