import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'deleting one entry preserves other entries across service scopes',
    () async {
      final services = nativeServices();
      final store = {'project': 'Aurora'};
      messenger.setMockMethodCallHandler(channel, (call) async {
        final args = call.arguments as Map;
        final key = args['key'] as String;
        switch (call.method) {
          case 'write':
            store[key] = args['value'] as String;
          case 'read':
            return store[key];
          case 'delete':
            store.remove(key);
          default:
            throw UnsupportedError(call.method);
        }
        return null;
      });
      final scoped = services.scoped();
      const entry = (key: 'workspace', value: 'North');
      expect(scoped.supports(Operation.secureDelete), isTrue);
      expect((await services.call(Operation.secureWrite, entry)).ok, isTrue);
      expect(
        (await scoped.call(Operation.secureRead, entry.key)).value,
        entry.value,
      );
      expect((await scoped.call(Operation.secureDelete, entry.key)).ok, isTrue);
      final deleted = await services.call(Operation.secureRead, entry.key);
      expect(deleted.ok, isTrue);
      expect(deleted.value, isNull);
      expect(store, {'project': 'Aurora'});
    },
  );

  test('Keychain error codes stay distinct from a missing value', () async {
    final services = nativeServices();
    for (final entry in {
      -128: ServiceStatus.cancelled,
      -25293: ServiceStatus.permissionDenied,
      -25291: ServiceStatus.unavailable,
      -25308: ServiceStatus.unavailable,
      -34018: ServiceStatus.unavailable,
      -50: ServiceStatus.failure,
    }.entries) {
      messenger.setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(
          code: 'Unexpected security result code',
          details: entry.key,
        );
      });
      final read = await services.call(Operation.secureRead, 'project');
      expect(read.status, entry.value);
      expect((read.error as PlatformException).details, entry.key);
    }
  });

  test('a locked Linux keyring prevents writes and deletes', () async {
    final services = nativeServices();
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'KeyringLocked');
    });
    const entry = (key: 'project', value: 'North');
    final write = await services.call(Operation.secureWrite, entry);
    final remove = await services.call(Operation.secureDelete, entry.key);
    expect(write.status, ServiceStatus.unavailable);
    expect(remove.status, ServiceStatus.unavailable);
  });
}
