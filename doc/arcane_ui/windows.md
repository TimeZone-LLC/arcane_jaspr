# Validate Arcane UI on Windows

Use the pinned revision in the handoff. Build from source on a Windows x64 desktop with a working display. The earlier cross-compiled preview ran under Wine. It predates the latest shared library and cannot establish native Windows behavior.

Install Git, Flutter 3.47.9 with its bundled Dart SDK, Visual Studio with Desktop development with C++ and a Windows SDK, and Python 3. In Visual Studio Installer, open **Individual components** and install **C++ ATL** for your MSVC build tools (x86 and x64). The secure storage plugin needs the `atlstr.h` header. Enable Developer Mode for plugin symlinks. Confirm that `flutter doctor -v` reports a usable Visual Studio toolchain and `flutter devices` lists Windows. Android and Xcode are unnecessary for this run.

Run these commands in PowerShell from the repository root. Stop on a failing command and preserve its output.

```powershell
$root = (Get-Location).Path
$cli = Join-Path $root 'packages/arcane_ui_cli/bin/arcane.dart'
dart pub get --directory=packages/arcane_ui_cli
Set-Location packages/arcane_ui_flutter
flutter pub get
flutter analyze --no-fatal-infos
flutter test
Set-Location "$root/showcase/arcane_ui"
dart pub get --directory=app
Set-Location native
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter test -d windows integration_test/showcase_test.dart
Set-Location ..
dart $cli check
dart $cli build windows
python test/windows_release.py
dart $cli profile windows
```

Open `native/build/windows/x64/runner/Release/arcane_native.exe` with the default renderer. Keep its DLLs and data folder together. Run on an interactive desktop. Screen capture requires the window to be visible.

- Edit and save a project, switch themes, navigate to Gallery and Ascii, return and restart. Check that the saved name persists. Test keyboard navigation, focus return from a dialog, Narrator, high contrast, enlarged text and resizing. Exercise file selection, cancellation, saving and clipboard. Check unavailable services for clear feedback.
- Review the compact and wide client images in `native/build/windows-frames` and the 32 images in `packages/arcane_ui_flutter/build/theme-review/windows`. Check clipping, missing glyphs, contrast and focus. Keep candidate images separate until reviewed.
- Record GPU, driver, Windows build, display scale and frame timings from `native/build/arcane_profiles/run-*/profile.json`. Report scroll and scene p95 against 16.67 ms separately. If the default renderer is blank, repeat with `$env:ARCANE_WINDOWS_RENDERER = 'skia'` and report both results. Remove the override with `Remove-Item Env:ARCANE_WINDOWS_RENDERER`.
- Return the tested Git SHA, command results, images, profile and any reproducible problems. Zip the complete Release directory. Keep fixes on a separate branch and preserve the existing Arcane Jaspr API.

See the [release guide](release.md) for additional behavior and accessibility checks.

## Build and verify Arcane Docs

Use the same checkout and PowerShell session. Pub fetches the pinned Arcane Lexicon revision automatically. The test opens the reader, searches for Button and interacts with its preview.

For the same typography as the local Mac preview, run the following command before building the reader. It links Akzidenz-Grotesk Pro and ITC Avant Garde from the checkout into both hosts. Use a single NTFS volume for the checkout. A build without these links uses Inter and Space Grotesk. Confirm font rights before distributing builds that include the preview fonts.

```powershell
python "$root/arcane_jaspr_docs/reader/native/fonts/preview.py"
```

```powershell
Set-Location "$root/arcane_jaspr_docs/reader/app"
dart pub get
dart run tool/book.dart --check
dart test
Set-Location ../native
flutter pub get
flutter analyze
flutter test
flutter test -d windows integration_test/docs_test.dart
Set-Location ..
dart $cli check
dart $cli build windows
$release = 'native/build/windows/x64/runner/Release'
Start-Process "$release/arcane_docs_native.exe"
```

Try Jaspr and Lexicon, follow a link, copy a snippet, change the preview theme, save a page and enable dark mode. Resize to a narrow window and reopen the app to check saved pages and appearance. Record any failures with screenshots. After closing the app, package the whole folder with `Compress-Archive -Path "$release/*" -DestinationPath Arcane-Docs-Windows.zip`.
