# Arcane Docs reader

Search Arcane Jaspr and Lexicon, save articles, and try 56 interactive component examples with matching Dart source. The shared Dart app in `app/` runs in the Jaspr web host and the Flutter native host. The [existing documentation site](../README.md) has its own build and deployment.

## Switch themes

Use the **Reader theme** menu beside the palette icon. On narrow screens, open **Browse docs** first. Choose ShadCN, Ascii, Minimalism, Neon, Neubrutalism, NeuComic, Win95 or Knowledge base. Choose **Arcane Docs** to restore the original appearance. Both collections share this setting. The reader saves the theme and light or dark mode on the current device.

Component examples follow the reader by default. Use **Preview theme** to compare another preset without changing the article. Choose **Use reader theme** to follow the reader again.

## Refresh the book

Use Dart 3.13 or a compatible Flutter SDK. From `reader/app/` run the following after editing articles or updating Lexicon.

```sh
dart pub get
dart run tool/book.dart
```

The generator combines [Jaspr Markdown](../arcane_jaspr_docs_web/content/) with `example/content/` from the Git revision pinned in `app/pubspec.yaml`. Commit the generated `app/lib/book.dart` with the changes. The reader can search this bundle without a content server.

When changing [component examples](app/lib/demos/examples.dart), regenerate `app/lib/demos/snippets.dart` from `reader/app/` with `dart run test/demos_test.dart --update`.

## Run and build

Start each host from its own directory. For web, run in `reader/web/`.

```sh
dart pub global activate jaspr_cli 0.23.5
dart pub get
dart pub global run jaspr_cli:jaspr serve
```

Use `dart pub global run jaspr_cli:jaspr build` for static output in `web/build/jaspr/`. Serve that directory over HTTP. Article links use hash routes such as `#/jaspr/docs/components/button`.

For native, run `flutter pub get` and `flutter devices` in `reader/native/`. Substitute a listed emulator, simulator or device ID for `DEVICE_ID`.

| Target | Run | Build |
| --- | --- | --- |
| Android | `flutter run -d DEVICE_ID` | `flutter build apk` |
| iOS on macOS | `flutter run -d DEVICE_ID` | `flutter build ios --simulator` |
| macOS | `flutter run -d macos` | `flutter build macos` |
| Windows | `flutter run -d windows` | `flutter build windows` |

The mobile builds use Flutter 3.47.9. The macOS release configuration limits Dart inlining to avoid a Dart 3.13.7 compiler crash in Flutter's macOS window callbacks. The setting applies only to the reader's macOS host.

- Android uses the debug key for local previews. For distribution, set `ARCANE_ANDROID_SIGNING=release` and point `ARCANE_ANDROID_KEY_PROPERTIES` to a private signing properties file.
- iOS Simulator works without signing. For an iPhone, select a development team and a provisioned bundle identifier in Xcode.
- [Windows validation](../../doc/arcane_ui/windows.md#build-and-verify-arcane-docs) requires a Windows host. The [target list](arcane.yaml) excludes Linux.

## Verify

| Directory | Command | Coverage |
| --- | --- | --- |
| `app/` | `dart run tool/book.dart --check` | Bundled book matches its sources |
| `app/` | `dart test` | Markdown, preview controls and source snippets |
| `web/` | `dart test` | Server-rendered introduction |
| `native/` | `flutter test` | Navigation, compact layouts and rendered theme contrast |
| `native/` | `flutter test integration_test/docs_test.dart -d DEVICE_ID` | Search and preview flow on a running target |

After the static build, run the browser checks in `reader/test/` with Node.js and npm. The test starts its own local server.

```sh
npm install
npx playwright install chromium webkit
npm test
npm test -- --webkit
```

The browser suite checks text contrast on the rendered sidebar, tabs, introduction and code panel across all eight presets in light and dark modes. Run `npm test -- --screenshots` to save the desktop captures under `web/build/reader-themes/`. Flutter tests sample navigation pixels and save native captures under `native/build/reader-themes/`.

## Reader limits

The reader translates Lexicon markup into a portable Markdown subset and renders shared widgets. Raw HTML is never inserted into the page. The Ascii image converter uses a bundled sample landscape. Use the [website](../README.md) to convert a local image file. Saved pages and appearance preferences stay on the current device or browser.
