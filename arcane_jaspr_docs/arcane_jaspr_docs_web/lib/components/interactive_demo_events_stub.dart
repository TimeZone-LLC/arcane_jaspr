typedef DemoStyleListenerDisposer = void Function();

DemoStyleListenerDisposer registerDemoStyleListener(void Function() callback) =>
    () {};

Future<bool> copyDemoCode(String code) async => false;
