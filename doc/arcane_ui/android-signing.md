# Sign an Android build

The showcase and newly generated Arcane projects can use an existing Android signing key. Keep the keystore and its properties file outside source control. Use your existing upload key for an app enrolled in Play App Signing.

## Configure the key

Create a private Java properties file containing these four fields. Replace all example values. Resolve relative keystore paths from the properties file’s directory. On Windows use forward slashes or escaped backslashes.

```properties
storeFile=upload.jks
storePassword=REPLACE_WITH_STORE_PASSWORD
keyAlias=REPLACE_WITH_KEY_ALIAS
keyPassword=REPLACE_WITH_KEY_PASSWORD
```

Gradle looks for `native/android/key.properties` by default. Set `ARCANE_ANDROID_KEY_PROPERTIES` to a file path to override it. Relative override paths start in `native/android`. In CI, mount both files from a protected secret store and restrict access to the release job.

## Build and verify

Run from the generated project root or `showcase/arcane_ui`. Set the application ID and version for your app before distribution.

```sh
export ARCANE_ANDROID_SIGNING=release
export ARCANE_ANDROID_KEY_PROPERTIES="$HOME/.config/arcane/key.properties"
arcane build android
apksigner verify --verbose --print-certs native/build/app/outputs/flutter-apk/app-release.apk
```

In the repository checkout, replace `arcane build android` with `dart ../../packages/arcane_ui_cli/bin/arcane.dart build android`. Use `apksigner` from Android SDK Build Tools and compare the signer certificate’s SHA-256 fingerprint with the registered certificate. To produce an app bundle with the same signing configuration, run `flutter build appbundle --release` inside `native`.

| Configuration | Release build behavior |
|---|---|
| `ARCANE_ANDROID_SIGNING=release` | Requires the properties file, all four values and an existing keystore. Invalid credentials or an incorrect alias fail signing. |
| Signing mode unset, default properties file present or override path supplied | Uses the same release requirements. |
| Signing mode unset and no configuration supplied | Builds a local preview with the Android debug key. |
| `ARCANE_ANDROID_SIGNING=preview` | Explicitly selects the debug key, including when a local properties file exists. |

Always set `ARCANE_ANDROID_SIGNING=release` in a distribution job so missing secrets stop the build. Other mode values fail configuration. A file named `app-release.apk` can still be a debug-signed preview. These commands leave the artifact on disk and do not publish it.
