# arcane_ui_cli

Project generation, application checks, multi-device development, builds and migration tools for Arcane UI.

Install the Dart and Flutter SDKs and activate jaspr_cli 0.23.5. Run `arcane doctor`, then `arcane create field_notes`. In the new directory run `arcane check`, `arcane build web` and `arcane run web macos` on macOS. Use a device ID from doctor on other systems. The inventory command requires the Arcane Jaspr repository.

For a project with manual GitHub Actions builds, use `arcane create field_notes --ci`. The checkout generator includes local copies of the six framework dependencies so the project can move to another machine. The staged generator uses version constraints for hosted packages. The generated workflow builds web, Android, unsigned iOS, macOS, Windows and Linux artifacts. It does not submit builds or publish packages when you create the project.

Run `arcane verify-themes` in a generated project to validate the theme presets, renderer coverage and the web and Flutter tests. Install Node.js and npm, then set CHROME_EXECUTABLE to your Chromium executable. The command installs missing Playwright and axe-core dependencies in the project test folder. For mobile touch and desktop slider checks in WebKit, run `npm install && npx playwright install webkit` inside `test`, then run `arcane verify-themes --webkit` from the project root.

Use `arcane profile DEVICE_ID` on a desktop or physical phone. The generated app exercises the dashboard, virtual list and Ascii scene. Each run writes a new profile.json under native/build/arcane_profiles with separate scroll and scene measurements. The device ID comes from `arcane doctor`.

## Migrate an application

Work in a copy of the project. Add both `arcane_jaspr` and `arcane_ui` and run `dart pub get`. Preview a single file with `arcane migrate lib/controls.dart`, or migrate connected libraries together.

```sh
arcane migrate lib
arcane migrate lib --write
```

Review the printed proposal before using `--write`. Directory mode checks all selected Dart files together, including relative imports, package imports, re-exports, parts and unchanged consumers. It skips hidden entries, build directories, links, nested packages and files starting with the Dart generated-code header. A failed analysis leaves the source unchanged.

The migrator handles direct renderer imports as well as the main package import. For example, it converts `ArcaneNativeSelect` and `ArcaneNativeSelectOption` from `component/input/native_select.dart` into `ArcaneSelect` and `ArcaneSelectOption`. Highlighted specification rows and included or excluded feature rows keep their original flags. Review custom CSS and any unsupported arguments in the diagnostics.

Direct imports of PasswordPolicy, Colors, IconData, spacing presets and named family palettes can move into shared code. ArcaneDecoration accepts typed colors, borders and padding. The CLI converts literal hex colors, solid or dashed pixel borders with hex colors, and pixel padding. Resolve named palettes such as `ShadcnTheme.midnight.resolve()` before passing them into a shared provider. Review custom stylesheet options manually.

Keep platform code outside the selected directory. Move converted files into the generated app, leave browser dependencies in the web host and run `arcane check` from the project root.

This preview targets Dart 3.13. Use matching preview versions across the shared app and hosts. The Windows x64 preview was cross-compiled and exercised under Wine. Native Windows and physical phone verification remain open.
