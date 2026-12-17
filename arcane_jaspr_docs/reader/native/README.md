# Arcane Docs for Flutter

This host runs the shared [reader](../app) on macOS, Android, iOS and Windows. Run these commands here with a Flutter SDK on your path.

```sh
flutter pub get
flutter run -d macos
flutter test
flutter test integration_test/docs_test.dart -d macos
```

Use a device ID from `flutter devices` for another target. Windows builds need Visual Studio with the C++ desktop workload and ATL. The macOS target uses local ad hoc signing. A physical iPhone requires a signing team in Xcode.

For a local Android preview, run `ARCANE_ANDROID_SIGNING=preview flutter build apk --release`. For distribution, set `ARCANE_ANDROID_SIGNING=release` and supply the key properties described in [Android signing](../../../doc/arcane_ui/android-signing.md). The preview uses a debug key.
