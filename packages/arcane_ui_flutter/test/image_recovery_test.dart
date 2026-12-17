import 'dart:async';
import 'dart:typed_data';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_flutter/src/image_recovery.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late bool pending;
  late List<Duration> delays;
  late AndroidImageRecovery recovery;
  final file = SharedFile.memory('example.jpg', Uint8List.fromList([1, 2, 3]));

  setUp(() {
    pending = false;
    delays = [];
    recovery = AndroidImageRecovery(
      pending: () async => pending,
      setPending: (value) async {
        pending = value;
      },
      wait: (duration) async => delays.add(duration),
    );
  });

  test('normal starts make one check with no delay', () async {
    var reads = 0;
    final response = await recovery.recover(() async {
      reads++;
      return const Result.success(null);
    });
    expect(response.ok, isTrue);
    expect(reads, 1);
    expect(delays, isEmpty);
  });

  test(
    'a late media scan is recovered exactly once after process death',
    () async {
      pending = true;
      var reads = 0;
      Future<Result<SharedFile?>> scan() async =>
          Result.success(++reads == 4 ? file : null);
      expect((await recovery.recover(scan)).value, same(file));
      expect(pending, isFalse);
      expect(delays, hasLength(3));
      expect((await recovery.recover(scan)).value, isNull);
      expect(reads, 5);
      expect(delays, hasLength(3));
    },
  );

  test(
    'abandoned captures stop waiting and clear the recovery marker',
    () async {
      pending = true;
      final response = await recovery.recover(
        () async => const Result.success(null),
      );
      expect(response.value, isNull);
      expect(
        delays.fold(Duration.zero, (total, d) => total + d),
        const Duration(seconds: 3),
      );
      expect(pending, isFalse);
    },
  );

  test('errors are preserved and never retried', () async {
    pending = true;
    final response = await recovery.recover(
      () async => const Result.problem(ServiceStatus.permissionDenied),
    );
    expect(response.status, ServiceStatus.permissionDenied);
    expect(pending, isFalse);
    expect(delays, isEmpty);
  });

  test('a live picker owns the marker until it finishes or throws', () async {
    final started = Completer<void>();
    final done = Completer<Result<SharedFile>>();
    final operation = recovery.pick(() {
      started.complete();
      return done.future;
    });
    await started.future;
    expect(pending, isTrue);
    final overlap = await recovery.recover(
      () async => fail('A second request would consume the pending result'),
    );
    expect(overlap.status, ServiceStatus.failure);
    expect(pending, isTrue);
    done.complete(const Result.problem(ServiceStatus.cancelled));
    expect((await operation).status, ServiceStatus.cancelled);
    expect(pending, isFalse);
    await expectLater(
      recovery.pick(() async => throw StateError('Picker closed')),
      throwsStateError,
    );
    expect(pending, isFalse);
    expect(
      (await recovery.pick(() async => Result.success(file))).value,
      same(file),
    );
    expect(pending, isFalse);
  });
}
