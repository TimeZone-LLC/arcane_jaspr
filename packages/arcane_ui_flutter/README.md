# arcane_ui_flutter

Flutter widget adapter for Arcane UI, including platform services, native navigation, restoration and Ascii painting.

Wrap a shared widget in `ArcaneApp(child: screen)` and pass it to Flutter’s `runApp`. Provide `restorationScopeId` to opt into restoration. Register platform widgets with `nativeSlots()`. Configure camera and photo purpose strings on iOS before using capture.

The generated iOS runner checks the rear camera through a Flutter method channel before showing the picker. Custom hosts can pass an asynchronous `cameraAvailable` callback to `nativeServices`. Return false when the device lacks a camera. Capture then returns `ServiceStatus.unavailable`. A dismissed picker returns `ServiceStatus.cancelled`. The adapter requests the image without full metadata.

### Protected storage

Use `Operation.secureRead`, `Operation.secureWrite` and `Operation.secureDelete` for individual entries. A locked keyring or missing Apple entitlement returns `ServiceStatus.unavailable`. Only a successful read with a null value indicates an absent entry.

- The generated iOS runner uses the default private Keychain group in all three configurations. Set your own signing team and bundle ID for physical devices.
- For team-signed macOS builds, set the Runner target’s Code Signing Entitlements to `Runner/KeychainDebugProfile.entitlements` for Debug and Profile and `Runner/KeychainRelease.entitlements` for Release. Use a provisioning profile with Keychain access. Leave ad hoc builds on their default entitlements. macOS can terminate ad hoc binaries that request Keychain access before the app starts.
- Android templates exclude the plugin’s device-bound encrypted preferences from cloud backup and device transfer. If you change the storage namespace, update the XML exclusions in `android/app/src/main/res/xml` too.

Native file operations use the private `arcane-files` subdirectory of application support. Loading by name only searches this directory. If you used the earlier preview, import known attachments through `Operation.store` after checking your own records. The adapter leaves the original support directory contents in place because plugins store settings there too.

The native sharing service uses share_plus 13.3.1 or a compatible 13.x version with built-in Kotlin support. The plugin requires at least iOS 13 and macOS 10.15. Keep the higher deployment targets in the generated app. The adapter supplies an origin for tablet popovers. A dismissed sheet reports cancellation. An unavailable result means the platform could not confirm the outcome, including on platforms that hand off to email.

This preview targets Dart 3.13. Use matching preview versions across the shared app and hosts. The Windows x64 preview was cross-compiled and exercised under Wine. Native Windows and physical phone verification remain open.
