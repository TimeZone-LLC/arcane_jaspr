import 'package:arcane_ui/arcane_ui.dart';

/// Android can restart the activity before the picker finishes its media scan.
/// Persist only a pending flag, never a path or image. A normal cold start
/// still checks for a result once, including results from older app versions.
class AndroidImageRecovery {
  final Future<bool> Function() pending;
  final Future<void> Function(bool) setPending;
  final Future<void> Function(Duration) wait;
  bool _busy = false;

  AndroidImageRecovery({
    required this.pending,
    required this.setPending,
    this.wait = Future<void>.delayed,
  });

  Future<Result<T>> _exclusive<T>(Future<Result<T>> Function() job) async {
    if (_busy) {
      return Result.problem(
        ServiceStatus.failure,
        StateError('Image picker is busy'),
      );
    }
    _busy = true;
    try {
      return await job();
    } finally {
      _busy = false;
    }
  }

  Future<Result<SharedFile>> pick(
    Future<Result<SharedFile>> Function() action,
  ) => _exclusive(() async {
    await setPending(true);
    try {
      return await action();
    } finally {
      await setPending(false);
    }
  });

  Future<Result<SharedFile?>> recover(
    Future<Result<SharedFile?>> Function() read,
  ) => _exclusive(() async {
    final interrupted = await pending();
    var result = await read();
    if (!interrupted) return result;
    // Allow up to three seconds for the asynchronous Android result.
    // Stop immediately on an explicit error, cancellation or success.
    for (final ms in const [50, 150, 300, 500, 1000, 1000]) {
      if (!result.ok || result.value != null) break;
      await wait(Duration(milliseconds: ms));
      result = await read();
    }
    await setPending(false);
    return result;
  });
}
