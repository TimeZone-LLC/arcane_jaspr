import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.fluttercommunity.plus/share');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'text sharing supplies a popover origin and maps the platform result',
    () async {
      final services = nativeServices();
      final calls = <MethodCall>[];
      String? response;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return response;
      });
      for (final entry in {
        'chosen-target': ServiceStatus.success,
        '': ServiceStatus.cancelled,
        null: ServiceStatus.unavailable,
      }.entries) {
        response = entry.key;
        final result = await services.call(Operation.share, 'Review notes');
        expect(result.status, entry.value);
        expect(calls.last.method, 'share');
        final arguments = calls.last.arguments as Map;
        expect(arguments['text'], 'Review notes');
        expect(arguments['originWidth'], greaterThan(0));
        expect(arguments['originHeight'], greaterThan(0));
      }
      expect(calls, hasLength(3));
    },
  );

  test('a missing or denied share sheet is reported to the caller', () async {
    final services = nativeServices();
    final missing = await services.call(Operation.share, 'Notes');
    expect(missing.status, ServiceStatus.unavailable);
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'permission_denied');
    });
    final denied = await services.call(Operation.share, 'Notes');
    expect(denied.status, ServiceStatus.permissionDenied);
  });
}
