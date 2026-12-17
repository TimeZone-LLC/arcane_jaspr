import 'dart:async';
import 'dart:typed_data';

enum ServiceStatus {
  success,
  cancelled,
  permissionDenied,
  unavailable,
  failure,
}

final class Result<T> {
  final ServiceStatus status;
  final T? value;
  final Object? error;
  const Result.success(this.value)
    : status = ServiceStatus.success,
      error = null;
  const Result.problem(this.status, [this.error])
    : assert(status != ServiceStatus.success),
      value = null;
  bool get ok => status == ServiceStatus.success;
}

class SharedFile {
  final String name;
  final String? mimeType;
  final int length;
  final Stream<List<int>> Function() openRead;
  final Object? handle;
  const SharedFile(
    this.name,
    this.length,
    this.openRead, {
    this.mimeType,
    this.handle,
  });
  factory SharedFile.memory(String name, Uint8List data, {String? mimeType}) =>
      SharedFile(
        name,
        data.length,
        () => Stream.value(data),
        mimeType: mimeType,
      );

  /// Keep writes streaming and reject misreported lengths before commit.
  Stream<List<int>> checkedRead() async* {
    if (length < 0) throw const FormatException('Negative file length');
    var remaining = length;
    await for (final part in openRead()) {
      remaining -= part.length;
      if (remaining < 0) throw const FormatException('Excess file data');
      yield part;
    }
    if (remaining != 0) throw const FormatException('Incomplete file transfer');
  }

  Future<Uint8List> bytes({int limit = 16 * 1024 * 1024}) async {
    if (length > limit) throw StateError('File exceeds $limit bytes');
    final buffer = BytesBuilder();
    await for (final part in checkedRead()) {
      buffer.add(part);
    }
    return buffer.takeBytes();
  }
}

enum AppLifecycle { active, inactive, hidden, paused, detached }

typedef WriteEntry = ({String key, String value});

/// An application may define additional operations with plugin-specific types.
final class Operation<I, O> {
  final String name;
  const Operation(this.name);
  static const restoreSnapshot = Operation<String, String?>('restoreSnapshot');
  static const writeSnapshot = Operation<WriteEntry, void>('writeSnapshot');

  /// Returns a pending image after host recreation, or null if none exists.
  static const recoverImage = Operation<void, SharedFile?>('recoverImage');
  static const camera = Operation<void, SharedFile>('camera');
  static const photo = Operation<void, SharedFile>('photo');

  /// Check that this host can decode the first frame before replacing a
  /// preview. Supply the same bounded bytes that will be shown and saved.
  static const validateImage = Operation<Uint8List, void>('validateImage');
  static const pick = Operation<void, SharedFile>('pick');
  static const save = Operation<SharedFile, void>('save');
  static const store = Operation<SharedFile, void>('store');
  static const load = Operation<String, SharedFile>('load');
  static const copy = Operation<String, void>('copy');
  static const paste = Operation<void, String>('paste');
  static const share = Operation<String, void>('share');
  static const open = Operation<Uri, void>('open');
  static const read = Operation<String, String?>('read');
  static const write = Operation<WriteEntry, void>('write');
  static const secureRead = Operation<String, String?>('secureRead');
  static const secureWrite = Operation<WriteEntry, void>('secureWrite');

  /// Remove one entry from the host's protected store.
  static const secureDelete = Operation<String, void>('secureDelete');
  static const online = Operation<void, bool>('online');
  static const device = Operation<void, String>('device');
}

class PlatformServices {
  final Stream<AppLifecycle> lifecycle;
  PlatformServices({this.lifecycle = const Stream.empty()});
  final _handlers = <Object, Future<Result<Object?>> Function(dynamic)>{};

  /// Add per-host handlers without binding the lifetime of the caller's
  /// service registry to a particular window or restoration bucket.
  PlatformServices scoped() =>
      PlatformServices(lifecycle: lifecycle).._handlers.addAll(_handlers);

  bool supports<I, O>(Operation<I, O> op) => _handlers.containsKey(op);
  void register<I, O>(
    Operation<I, O> op,
    FutureOr<Result<O>> Function(I) handler,
  ) {
    _handlers[op] = (dynamic input) async => handler(input as I);
  }

  Future<Result<O>> call<I, O>(Operation<I, O> op, I input) async {
    final handler = _handlers[op];
    if (handler == null) return Result<O>.problem(ServiceStatus.unavailable);
    try {
      return await handler(input) as Result<O>;
    } catch (e) {
      return Result<O>.problem(ServiceStatus.failure, e);
    }
  }
}

/// Keep file-system paths private to the host.
String safeName(String name) {
  if (name.isEmpty ||
      name == '.' ||
      name == '..' ||
      RegExp(r'[\\/:\x00-\x1f]').hasMatch(name)) {
    throw ArgumentError.value(name, 'name');
  }
  return name;
}
