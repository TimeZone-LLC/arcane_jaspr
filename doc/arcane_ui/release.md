# Prerelease checks

The development manifests use local paths and disable publication. Stage a fresh directory from the checkout with the commands below. The stage lives in the system temporary directory outside the repository so the root .pubignore cannot hide its manifests. Keep it there while checking the packages. The stage contains the public Dart sources, package metadata, changelogs, the repository license and a copy of the showcase resources for the CLI. Each package gets its version from its own pubspec.

```sh
cd packages/arcane_ui_cli
dart pub get
dart test
stage="$(dart run tool/stage.dart)"
dart run tool/verify_stage.dart "$stage"
```

The verifier runs Pub dry runs and analyzes each library. It resolves unpublished siblings using temporary overrides. Pub reports hints for these dependencies. The verifier generates a separate application using the bundled templates, checks its shared package, builds the static site and runs its server and Flutter tests. It removes its temporary overrides and generated project. No package is uploaded.

### Install from a local registry

Run `dart run tool/verify_registry.dart "$stage"` in packages/arcane_ui_cli with the same staging directory. This additional check requires Dart, Flutter, tar, a loopback port and network access for third-party dependencies. It uses a fresh temporary Pub cache, so it leaves the user’s installed CLI and executable path unchanged.

The [registry check](../../packages/arcane_ui_cli/tool/verify_registry.dart) serves seven local archives over IPv4 loopback. It retains the staged version constraints and directs only sibling package references to the local registry in temporary manifests. It activates the CLI from that registry, generates a project, checks the resolved package sources and runs the standalone verifier, web server tests and Flutter widget tests. The verifier runs a migration with a conflicting local CommandItem class and checks that the installed CLI identifies the conflict and leaves the source untouched. It also runs a sample against the original checkout, previews the migration through the installed CLI and compares the preview with the written file. It repeats the migration to check that a second write leaves the file unchanged. It then runs the converted code in the generated shared application, checking physical gaps, physical sheet edges, indexed accordion requests, controlled tab requests, floating callbacks and pointer routing, parent-owned sidebars, dynamic slider bounds, nested calendar callbacks, time drafts, external search results, notification ordering, selection callbacks, pagination labels, enum choices and progress values. Only the temporary migration sample uses path overrides for the original Jaspr and ShadCN packages. The generated application resolves the seven preview packages through the local registry, including the CLI used for generation. Closing the server removes the temporary archives, cache and project. The original staged directory stays available for inspection.

This verifies local hosted resolution and executable installation. Separate checks are still needed for pub.dev publisher access, actual archive contents, hosted version availability and the full browser suite.

After staging, run `dart pub publish --dry-run` at the Arcane Jaspr repository root. The archive listing must exclude build/prerelease-*, showcase, doc/arcane_ui and packages/arcane_ui*. The root .pubignore controls these exclusions. A zero warning count alone does not establish which files Pub included.

## Checkout builds

The [Arcane UI workflow](../../.github/workflows/arcane-ui.yml) runs the shared contracts, browser tests, package installation and native builds. Pushes to `arcane-ui/preview` leave Windows to [a separate Windows machine](windows.md). Pull requests and the default branch include Windows. Linux artifacts contain a tarball and Apple artifacts contain a ZIP so extraction preserves executable permissions and framework symlinks. Use `tar -xzf linux.tar.gz` or `ditto -xk macos.zip output` after downloading and extracting the Actions artifact.

## Build a generated application on separate runners

Run `arcane create field_notes --ci` for a new project. Inspect [the workflow template](../../showcase/arcane_ui/test/build-workflow.yml) or .github/workflows/arcane.yml inside the project. Use a repository with the application at its root. With a checkout-generated app, include the local packages/ directory, including its two font assets and their licenses. With a staged generator, verify the required versions are available from Pub. The prerelease verifier uses temporary local overrides and checks that generated manifests retain their hosted constraints.

The workflow accepts manual dispatch only. Once the workflow is on the default branch, a maintainer can choose Arcane application builds in GitHub Actions and select Run workflow. Repository contents are read-only for this workflow. Review the six job logs individually. The Linux web job runs the standalone shared verifier, builds with Jaspr and tests the site in Chromium and WebKit. Flutter jobs build on Windows, macOS and Linux, with separate Android and iOS jobs. Each successful job saves its build as an artifact. The APK uses the generated development signing configuration. The iOS bundle is unsigned. Neither is ready for store distribution.

The [native template](../../showcase/arcane_ui/native/pubspec.yaml) pins shared_preferences_foundation to 2.5.7. On this toolchain, a fresh install of 2.6.2 pulled in objective_c 9.6.4, whose build hook failed while looking up the iPhone SDK. Flutter reported a signing error even with signing disabled. Check the first failing build step in Xcode before changing signing settings. To retest this constraint, generate a fresh project with `--no-pub`, remove only the shared_preferences_foundation line and run `flutter pub get` followed by `flutter build ios --release --no-codesign` in native. Verify preference storage on both Apple targets before removing the constraint from the template.

The CLI and generated macOS build verify the app and every nested framework with `codesign --verify --strict --deep`. An incremental build can leave the outer signature out of date after replacing App.framework. Move the generated .app bundle out of native/build/macos/Build/Products/Release and run `arcane build macos` again. If the fresh build still fails verification, inspect the signing settings in Xcode. Local verification does not establish distribution signing or notarization.

For a local portability check, create a checkout project with `--ci --no-pub`, move its directory, resolve app and web with `dart pub get` and native with `flutter pub get`, then run `arcane check`. Use `actionlint .github/workflows/arcane.yml` from the project root. A hosted run and a Windows executable check are still required for certification.

## Verify themes in a generated project

Install Node.js, npm and Chromium alongside the Dart, Jaspr and Flutter tools. Resolve dependencies in app, web and native. Set CHROME_EXECUTABLE to a Chromium executable accessible to both Dart tests and Playwright. With the CLI installed, run the following from the application root.

```sh
arcane verify-themes
```

To include WebKit, run `npm install && npx playwright install webkit` from the test directory and use `arcane verify-themes --webkit` at the application root. The Flutter run must emit a successful completion event even when the process exits with code zero.

The command checks the shared package, requires both hosts to resolve the same shared library and inspects their renderer branches. It runs the app's theme validator, Flutter tests, Jaspr static build, server tests, Chromium tests and Playwright suites. It installs missing Playwright and axe-core dependencies in the application's test directory. Keep the generated test files in sync when changing screens and theme names. Jaspr 0.23.5 uses port 19843 by default for the application and always uses 5567 for its static build proxy. Passing `--port` changes only the application port.

After a static build, the CLI checks the generated host's index.html, main.client.dart.js, deferred JavaScript parts listed in .build.manifest and Lucide font. An incomplete build can display the initial dashboard while every button is unresponsive. Move the generated directories web/build/jaspr and web/.dart_tool/build aside, run `arcane build web` again and repeat the browser checks before deploying.

The [Arcane CLI](../../packages/arcane_ui_cli/lib/src/web_build.dart) coordinates the static step across processes that share a temporary directory. A waiting command resumes when the running command releases its operating system lock. The empty file `arcane-jaspr-5567.lock` may remain after the build completes. Its presence does not indicate a running build. Keep the file in place so waiters share the same lock. Schedule direct Jaspr invocations, older CLIs and jobs with separate temporary directories one at a time on a shared host. Check running development servers if the proxy port is still busy.

For the same checks against a fresh bundled application, append `--themes` to the stage verifier command above. The Linux workflow uses this option. The default smoke test can run without a browser. Neither test publishes artifacts or certifies physical devices.

## Android release signing

Follow the [Android signing guide](android-signing.md) to select a keystore and verify the resulting certificate. The showcase and generated projects build development previews when no signing settings are supplied. Set `ARCANE_ANDROID_SIGNING=release` in a distribution job so a missing configuration stops the build.

## Linux accessibility

From the project root after a Linux release build, run `/usr/bin/python3 test/linux_accessibility.py native/build/linux/*/release/bundle/*_native`. The [test](../../showcase/arcane_ui/test/linux_accessibility.py) uses the packaged executable in a temporary home, Xvfb display and D-Bus session. On Ubuntu install at-spi2-core, python3-pyatspi, xdotool, dbus-x11, xauth and xvfb alongside the Linux build dependencies.

The test reads the external AT-SPI tree, activates a button with the keyboard and its accessibility action, verifies modal isolation and focus return, and toggles a checkbox. A screen reader still needs to verify speech and reading order. The test uses the starter dashboard labels. Update the scenario when changing the application.

## Verify a Windows release

Use Flutter 3.47.9, Visual Studio with Desktop development with C++, plugin symlink support and Python 3. From the showcase or a generated project, run `arcane build windows` followed by `python test/windows_release.py`. Both Windows workflows run this check automatically. It copies the release to a separate path containing spaces, verifies the engine, AOT code, ICU data and asset manifest, then opens the app. Flutter shows the window after its first frame. The test resizes it twice, checks that the event loop responds and requests a normal exit.

Keep the entire Release directory together. Check text and icons, keyboard selection, project edits after reopening, the gallery and moving Ascii scene. The test reads the app client area after each resize and rejects blank surfaces or frames without enough contrast across multiple rows. Inspect the two BMPs under native/build/windows-frames or in the windows-release-frames CI artifact for incorrect text, clipping and missing elements. Use an unobscured desktop while running the test. Review the theme images independently.

Windows uses Flutter’s default graphics backend. If ANGLE cannot initialize on a virtual desktop, set `$env:ARCANE_WINDOWS_RENDERER = "skia"` in PowerShell before launching the app. Skia can use software rendering if no EGL device is available. Clear the variable for GPU profiling. A run under Wine can exercise the Windows binary and plugins but cannot establish native Windows GPU or assistive technology behavior.

## Test the checkout

- Add a runnable `rendererTest` in [the CLI tests](../../packages/arcane_ui_cli/test/cli_test.dart) for each automatic renderer conversion. The suite resolves the examples against the original library, compares the constructor calls with the supported inventory and runs each program before and after migration. Check interaction behavior separately in the hosts.
- Resolve the root project and the original renderer packages before running `dart run bin/arcane.dart inventory --check` from the CLI directory. The knowledge-base renderer needs its Lexicon sibling. Inspect changes in compatibility.csv, constructors.csv, renderers.csv and browser.csv. Run `dart run tool/icons.dart --check` in the CLI directory to verify icon names, aliases and adapter assets.
- Run `dart test` in packages/arcane_ui. In showcase/arcane_ui/web run `jaspr build`, `dart test` and `dart test -p chrome test/dashboard_browser_test.dart`. In the neighboring test directory run `npm install --ignore-scripts` and `npm test` with CHROME_EXECUTABLE set to Chromium.
- In showcase/arcane_ui/test run `npx playwright install webkit` followed by `npm run test:webkit`. On Linux include `--with-deps` when the browser libraries are missing. The [WebKit test](../../showcase/arcane_ui/test/webkit.cjs) opens Gallery in a 320 pixel touch viewport with double text size. Check the Ascii theme's Priority selector. The complete prompt should be readable on two lines with the picker arrow visible. Choose Urgent, rotate, then follow Project dashboard and go Back. Verify the selection and session count survive. Run on physical iOS Safari separately.
- Run `flutter test` in packages/arcane_ui_flutter on macOS, Linux and Windows. Windows runs the same interaction, geometry and contrast checks and writes candidate images in build/theme-review/windows. The repository workflow checks their names and dimensions and saves them in the windows-theme-review artifact. Review these images on Windows before accepting a baseline. If test/goldens/windows exists, tests also require every Windows golden to match. A missing file in a partial set fails. Keep the review images separate from approved baselines. Set ARCANE_CAPTURE_THEMES to 1 to exercise the capture path on macOS or Linux.
- On macOS and Linux, the tests compare the screenshots with the checked-in platform references. Linux, macOS 26 and macOS 27 use exact comparisons. The macOS 26 runner differed from macOS 27 by 0.11–0.32% of pixels across the fixtures, so its 32 references live in `test/goldens/macos26`. CI saves failing comparisons for review. The 32 visual fixtures per platform cover controls, field feedback, menus, notifications and avatars in all eight themes. Each fixture checks the active surface and primary colors and runs Flutter’s text contrast guideline in dark, high contrast, combined and default modes. The 128 checks per platform cover eligible visible text. The screenshot comparisons use the default appearance. If Flutter flags a small badge, inspect the foreground and background in the image. The checker samples four logical pixels beyond the text bounds and can pick up the surrounding surface. These exact comparisons use SDK Roboto for text, Material Icons for native controls and the packaged Lucide font for shared icons. Review actual platform typography separately. Only regenerate images with `flutter test --update-goldens` after inspecting an intentional change. Review web computed appearance before running `node accessibility.cjs --update`.
- Run `flutter test` in showcase/arcane_ui/native and use `flutter test -d DEVICE_ID integration_test/showcase_test.dart` on a device. Build one native target at a time per checkout. See the [runner configuration](../../.github/workflows/arcane-ui.yml) for each OS.

The [Flutter focus test](../../packages/arcane_ui_flutter/test/theme_config_test.dart) samples the middle of all four edges of a primary and outline button in each preset and a seeded theme. It compares pixels before and after Tab and requires at least two per edge to change by 3:1 or more. It also checks that moving focus leaves button geometry unchanged. The [browser test](../../showcase/arcane_ui/test/accessibility.cjs) checks Tab and Shift+Tab between Add session and Reset sessions in all four color modes. It compares the external outline with the painted background behind it. Check clipping and contrast separately on custom images and gradients.

### Verify dashboard recovery

The dashboard waits for stored tasks before showing the queue controls. Project, session and queue reads run independently. A late session count must leave a confirmed reset at zero. A failed project save should retain the saved name and the current draft.

Run the native showcase tests and the Chromium dashboard suite with delayed storage responses. The tests cover ordered writes, malformed records, failed saves and retries. The [hydration check](../../showcase/arcane_ui/test/hydration.cjs) uses an isolated browser profile. It verifies that a queue with duplicate names survives a reload and a failed retry unchanged. After replacing the invalid value with two valid tasks, it retries the read and checks the saved order and completion state across another reload.

If stored data cannot be read, use **Retry loading queue** once access is available or the record has been repaired. If a write fails, keep the dashboard open and use **Retry saving queue**. This saves the current list without applying the last edit again. On a host without a storage writer, changes are temporary.

Use the keyboard to open a task, rename it and save. Check that focus returns to the same Edit button and its accessible name includes the new task name. With a damaged record, press Enter on **Retry loading queue**. Focus should stay on the retry button if the read fails. Repeating the action while storage is busy must not start a second read. After recovery, focus should be on **Add task**. Verify this after retrying a failed save as well.

### Verify photo replacement

Choose a valid photo and confirm the preview appears. Try to replace it with a text file named `bad.png` and then cancel a second replacement. Each attempt should leave the valid photo in place. Save and compare the resulting bytes with the first photo. The [browser scenario](../../showcase/arcane_ui/test/hydration.cjs) performs this check using an in-memory PNG. The [Flutter tests](../../showcase/arcane_ui/native/test/showcase_test.dart) also cover an invalid startup recovery, revoked picker access and the native decoder. See [the photo validation contract](README.md#check-a-photo-before-replacing-an-attachment).

The [iOS UI test](../../showcase/arcane_ui/native/ios/RunnerUITests/NavigationTests.swift) exercises the missing-camera message, chooses the most recent photo, saves it, cancels a replacement and saves again after rotation. Run the fixture scenario on a disposable English-language iPhone simulator only. The workflow imports the app icon using `simctl addmedia` and sets `TEST_RUNNER_ARCANE_PHOTO_FIXTURE=1` for xcodebuild. Without an explicit fixture the test skips photo selection. The [pixel comparison](../../showcase/arcane_ui/test/ios_attachment.swift) reads the saved PNG under Library/Application Support/arcane-files and compares all pixels in sRGB because the system picker may re-encode it. Physical camera capture and permission prompts need a device.

### Review accessibility results

In the gallery, open the project menu from the keyboard, enter Review cadence and move past the disabled third option. Check that selecting Every 4 weeks also updates the cycle button. Open the menu again and press Escape once from the child choices, then once from the root. Confirm that the trigger regains focus. Try switching from keyboard to pointer while the menu is open. On a touch device, verify that the lower choices are reachable by scrolling.

Run `dart test test/avatar_test.dart` in packages/arcane_ui. The five built-in badges must reach 3:1 contrast against the surface and background in each appearance. The count text must reach 4.5:1 on the fill. In the release site, the Gallery checks compare the computed online, away and offline fills with their rings in each theme and appearance. For a custom color, verify the actual fill and label in context. Keep a visible text or shape cue when a decision depends on status.

In Review schedule, focus Assign Mira Chen and press Enter. Verify that the reviewer changes and focus stays on the avatar. Choose Alex Ross with the pointer and confirm that the selector updates. Check the separate Kai Lee status and verify that assistive software announces the overflow count as two more people. Check portrait replacement with invalid bytes and a valid image. The browser suite also verifies keyboard scrolling in a 60 pixel group, non-overlapping targets across the width matrix and no unwanted vertical scroll at 160 percent text.

Run the panel tests on both desktop hosts. Check that Tab and Shift+Tab stay in a modal and leave a nonmodal panel. In a command palette with escapeCloses disabled, enter a query and press Escape. Verify that the query and focus remain, then use Close. Repeat with restoreFocus disabled. Check that native Back still requests dismissal. Exercise the named bottom constructors with an explicit close action. Check a leading sheet and a left drawer in both reading directions. Only the sheet should switch sides. Resize an open drawer with `width: '50vh'` and `height: '25vw'` from an 800 × 600 window to 600 × 800. Check that the drawer changes from 300 × 200 to 400 × 150 and stays on its original edge. Repeat at compact width with enlarged text. Confirm that the destructive prompt announces a question and starts on Cancel with assistive software.

On each phone and mobile browser, open Gallery → Find a command. Activate the search box and type `summary`. With the system keyboard open, verify that the caret, matching action and close control are reachable. Dismiss the keyboard without activating the action. The draft must remain. Repeat in landscape and at enlarged text size. In Dashboard → Add task, check that the editor stays in view when suggestions change the keyboard height. Cancel the draft. Check again with the browser zoomed in. Verify that panning works and closing the keyboard restores the available space. The automated tests simulate keyboard insets and viewport changes. They do not cover every keyboard or browser.

The browser suite checks the dashboard, gallery and Ascii playground with all eight themes in normal, dark, high-contrast and combined dark and high-contrast modes. It also audits the task dialog, the reset confirmation and the empty search state. The review title is checked when invalid, accepted and locked. The root and nested project menus, a single notification and three stacked notifications are checked at 320 pixels with enlarged text. All eight themes also run with the image chooser pending. The picker must disable while busy and re-enable after cancellation. The loading preview also runs at 320 pixels with enlarged text and reduced motion. Its five shapes must fit, have no animation and remain hidden from the accessibility tree. The context menu for Review #1 must stay within the viewport at the same text size. The reminder form is checked with a missing title and an open time picker. The drawer is checked with the sidebar expanded and collapsed. Jump to page is checked while open. Open Review capacity → Allocation breakdown at 320 pixels with enlarged text. Focus the report and use the arrow keys to reach the last column. Check that the page itself stays within the viewport. Set the review hours to 7 and confirm 70 percent allocated, 1 flexible hour and 3 unallocated hours. Select a star with Enter, then choose another with the pointer. Only the new value should be pressed. Each star must have at least a 44 by 44 pixel target without horizontal page overflow. Edit the allocation note and exceed 120 characters. Save must remain unavailable until the note fits. Cancel and reopen to verify that the discarded draft stays gone. Type CLEAR in the confirmation dialog, press Escape and verify the rating remains. At 320 pixels with enlarged text, edit the workspace name, cancel and open Workspace names. Verify both sections and the footer are readable. Press Escape to close the menu. Open Review templates. Check that Template help stays within the viewport and Escape returns focus. Advance to the handover tip and move Agenda after Handover using both the handle and the move buttons. Open Review highlights. Check that motion stops when the pointer enters the cards, when the controls receive focus and when reduced motion is enabled. Use Previous to wrap from the first to the last card. Drag left to return to the first card. Check that hidden controls leave the tab order. Inspect the 136 axe results in `web/build/accessibility.json`. The layout checks use seven widths. At 320 pixels, both hosts exercise all three screens in every theme at 160 and 200 percent text size. In the Ascii theme, check that the required marker beside Reminder title stays inside its label when the text wraps. Check the saved draft and selected radio after switching themes. These automated checks still need keyboard and screen-reader review on actual devices.

In Review workspace, drag the divider and check the Brief panel stays between 30 and 65 percent. Focus the divider and try Home, End and Enter. The collapsed panel should have no keyboard targets. Restore it and verify its prior width. In Review history, check independent scrolling, restoration after reopening and the compact layout at 320 pixels with enlarged text.

Open Gallery → Review cover. Check that the image is described as Sunset over a mountain lake and that the title and caption stay below it at 160 percent text size. The sample embeds both resolutions to work offline. Browsers can reuse a larger cached image. To test network selection, serve the same artwork from distinct URLs with 360w and 1080w descriptors. Start each check with an empty browser cache. At 320 pixels and device pixel ratio 1 expect the small asset. At twice that density or 840 pixels wide expect the large one. Delay each response to inspect the preview. When it finishes, the preview must clear and the card height must stay the same. Try a broken URL followed by a valid one.

In Gallery → Planning, enter a multiline draft into Review notes. Narrow the window below the requested minimum width and expand it again. Check the draft and text selection, then resize the editing area vertically in a desktop browser. The default sample limits width to 640 and height to 112–320 logical pixels. Check that the caret and last line remain reachable when text scrolls inside the field.

In Gallery → Records, open the last page and choose Sessions per page. Search for 10 and select 10 sessions. Page 2 should show the last five records, including session 15. Clear the page size. Page 4 should show sessions 10 through 12. Verify that the selector announces its current value and that closing an unfinished search keeps the previous size. Return to the first page.

In Gallery → Records, select session 2. Verify that Select all shows a mixed state and that reversing the Session sort keeps the same row checked. Select all three sessions, move to page 2 and confirm that its checkboxes are clear. Return to the first page and clear all three. At double text size on a narrow screen, scroll the columns horizontally and check that the page itself stays within the window.

In Gallery → Planning board, drag Outline to the right and down on a screen with multiple columns and rows. Check that Escape restores its starting position and releasing the pointer keeps the new position. Repeat in Win95 and confirm only the outline moves before release. Use Shift with an arrow key and verify the position announcement. Activate the handle and move the tile using the directional buttons. Reopen the board, then use Reset positions. On a narrow phone, drag slowly upward on the second handle. Only the tile should move. A swipe on its media should scroll the page. Cancel a gesture and check that the tile returns to its last saved position.

In Gallery, resize Review capacity across 536 logical pixels of available content width. The allocation indicators should switch between one and two columns. The browser suite checks the actual grid tracks at every width and theme. On Flutter, check right-to-left tile order and reading-width centering at 160 percent text.

In Gallery, open Find a command. Confirm that the search field has focus. Press Down twice to reach Show navigation, skipping Publish project. Escape must return focus to the trigger. Open the palette again, type summary and press Enter. The Project details sheet must stay open until you close it. At 320 pixels and 160 percent text, check the full list and the empty state.

Add a session in Dashboard. Open Gallery and find the Breadcrumb navigation landmark. Verify that Project dashboard is a link and Gallery components is the current page. Activate the link with Enter. Check that the session count survives and that Back returns to the gallery. Repeat with a touch device, enlarged text and screen readers. On the web, a modified click should open the dashboard in another tab without changing the active page.

In Gallery, choose Open menu. Focus Project dashboard with the arrow keys and press Space. The menu should close and show the dashboard. Go Back to the gallery. On the web, use a modified click to open the destination in another tab. Confirm that the original tab stays on the gallery. A missing native route handler must leave the choice disabled.

In Gallery, open Jump to page with the keyboard. Tab to Project overview and press Escape. Verify that focus returns to the trigger. Open the drawer from Open menu. Close Queue items, collapse the sidebar, then expand it. The queue must remain closed. Open it again and choose a task. Its name should appear in Edit task on the dashboard. At 320 pixels with enlarged text, check that every action is reachable and the panel stays inside the viewport.

Open Review history and verify that the branch sits in the indentation outside the scroll area. Resize from a desktop width to 375 pixels and back. Preserve the scroll position. For a disclosure containing a text field, toggle showTreeLines without closing the disclosure. Check the draft in Flutter and Chromium, including a right-to-left browser layout.

The shared choice test searches for pm and supplies Evening as the only matching session. Verify that selecting it leaves the dialog open and that reopening shows two selected sessions. Clear both. The first two messages should appear with Cleared below Waiting. Inspect must leave the message visible until Dismiss. The server renders the same edge order without starting an expiry timer.

The parent-owned picker tests run in Flutter and Chromium. Move the review calendar from April to May and select May 12. Clear the date. In the time dialog switch from AM to PM, cancel and verify that reopening shows AM. Switch again, confirm 12:15 PM and clear the saved time. The server test checks the initial text and verifies that rendering triggers no edits.

In Review reminder, submit an empty title and check its error announcement. Enter a title, notes and repeat option. Open the time picker with Enter, change the period, then press Escape. Reopen it and confirm the original value is intact. Set noon, generate a preview and check the time, audience and notes. Try an incomplete color, then type six valid hexadecimal digits. The preview is local and sends no alerts.

## Measure widget coverage

The [renderer inventory](renderers.csv) records how the adapters route each public shared widget. The [coverage report](widget_coverage.csv) records which types actually reached the adapter during three test suites. Each column represents one suite. For Flutter, count a hit in either the adapter or the native showcase. The browser column covers the Chromium showcase.

After resolving the CLI, Flutter adapter and showcase dependencies, set CHROME_EXECUTABLE to the Chromium executable if needed. From packages/arcane_ui_cli run the following command.

```sh
dart run tool/widget_coverage.dart --check
```

The [coverage tool](../../packages/arcane_ui_cli/tool/widget_coverage.dart) copies the framework, showcase and Flutter fixtures into a temporary directory. It resolves packages offline and traces the widget type when each adapter builds a node. The tool checks both the Dart type and its name in the running program because JavaScript can rename types. It discards the temporary copy after the tests. Omit `--check` to regenerate the CSV after a deliberate change. Review added and lost hits alongside the test changes.

The [checkout workflow](../../.github/workflows/arcane-ui.yml) checks these review tables against the renderer and compatibility inventories. The Linux job runs the instrumented suites again and compares the new results to the checked-in report.

A false entry can mean a parent consumed the child directly or a wrapper supplied its appearance to another control. Check the parent before adding a test. A true entry alone says nothing about focus, callback order, state retention or screen reader output. Server rendering, [hydration](../../showcase/arcane_ui/test/hydration.cjs), [accessibility](../../showcase/arcane_ui/test/accessibility.cjs) and physical device checks provide separate evidence.

For example, [Flutter RichText](../../packages/arcane_ui_flutter/lib/arcane_ui_flutter.dart) converts shared TextSpan children directly into native spans. The [native typography test](../../showcase/arcane_ui/native/test/showcase_test.dart) checks that two spans produce OneTwo. TextSpan therefore has evidence on Flutter even when its own dispatch column is false. Similarly, the [menu test](../../packages/arcane_ui/test/menu_test.dart) checks that opening a menu with a DeleteIconButton trigger leaves the delete callback untouched. A standalone delete press needs its own check.

### Compare the original components

Of the 231 original component classes in [compatibility.csv](compatibility.csv), 191 have names in the shared widget inventory. Review the other 40 through their public entry points or the components that consume them.

| Entry point | Original classes | What to verify |
|---|---|---|
| Screen subclasses and host setup | AbstractStatefulScreen, AbstractStatelessScreen, ArcaneApp, ArcaneWindow | Mount a concrete subclass with the shared theme in each host. Check disposal and navigation. |
| Form state and field factories | ArcaneFieldDirectProvider, ArcaneFieldMapProvider, ArcaneFieldMetadata, ArcaneFieldProvider, ArcaneFormContext, ArcaneInput, ArcaneFieldStyles | Change a field binding, edit and reset the form. Keep stylesheet rules in the web host. |
| Styling and icon factories | ArcaneIcon, Icons, Border, BoxDecoration, TextStyle | Check the rendered glyph, text and complete border. Use ArcaneIcon factories for Icons. |
| Choice controls | ArcaneRangeSlider, ArcaneSelectOption, ComboboxOption, RadioOption, ToggleGroupItem, DateRange | Use ArcaneSlider.range for two endpoints. Verify disabled items, selected values and date ordering. |
| Navigation and groups | ArcaneAccordionItem, ArcaneDisclosureItem, ArcaneTabBarItem, ArcaneTabItem, BreadcrumbItem, TocEntry, ArcaneNotFoundAction | Reorder items and check the active row and destination. |
| Menus and results | ActionSheetItem, ArcaneMegaMenuSection, ArcaneMenubarMenu, CommandGroup, CommandItem, SearchResult | Change results while open and activate a single current action. |
| Charts, tables and notifications | ArcaneChartPoint, DataColumn, KeyValueRow, ToastData, ToastManager | Check plotted and sorted values, then verify notification ordering and dismissal per owner. |

The `duplicate FAQ` test in both showcase suites uses [GuideProbe](../../packages/arcane_ui_test/lib/arcane_ui_test.dart). Open the first answer, expand Recovery and switch editions. The same answer must stay open after reordering. Pressing the selected edition again must leave the change count at one. Open both answers, then close one and verify that the other stays visible.

## Review the other shared widgets

Use these checks alongside the stateful widget table below. Each public widget has one primary review entry. The rows describe expected results and where to look for relevant tests. They do not certify every variant or every platform.

The [native showcase](../../showcase/arcane_ui/native/test/showcase_test.dart), [Flutter conformance suite](../../showcase/arcane_ui/native/test/conformance_test.dart) and [Chromium showcase](../../showcase/arcane_ui/web/test/dashboard_browser_test.dart) support filtering by test name. For example, run the following commands from the checkout root.

```sh
(cd showcase/arcane_ui/native && flutter test test/showcase_test.dart --name 'album shelf|lost record|catalogue')
(cd showcase/arcane_ui/web && dart test -p chrome test/dashboard_browser_test.dart -n 'album shelf|lost record|catalogue')
(cd showcase/arcane_ui/web && dart test test/server_test.dart -n 'catalogue controls|radio input names')
```

| Widget | Action and expected result |
|---|---|
| Builder, LayoutBuilder, ResponsiveBuilder, ArcaneDirection, Theme, ArcaneThemeProvider | Resize a live screen, change direction and switch system appearance. Descendants must see the new constraints and preferences without losing edits. |
| PlatformSlot, Screen, ScreenFrame, FillScreen, SafeArea | Mount the screen with and without a host override. Check fallback content, safe insets and available height with a keyboard visible. |
| ErrorBoundary, ArcaneNotFoundPage, TextSpan, ArcaneTableMd, StaticTable | In the lost record scenario, trigger a failed lookup, recover to the saved table and verify the surrounding title and both sibling actions. |
| Routes, AuthGuard, GuestGuard, NavigationRegion, NavigationAction | Change accounts on a guarded route. Check the route replacement, a local link and Back. |
| ArcaneScaffold, ArcanePage, Bar, CenterBody, Tile, Section | Use Back and the empty state action, resize the screen and confirm the page has one main landmark. |
| ArcaneBreadcrumbs, BreadcrumbTrail, ArcaneToc, ArcaneItem | Follow a breadcrumb and a nested contents entry. Verify the current page and the selected destination. |
| ArcaneSidebarExpanded, ArcaneSidebarCollapsed, ArcaneSidebarGroup, ArcaneSidebarSection, ArcaneSidebarItem, ArcaneSidebarSeparator | Collapse the sidebar, select an entry by its accessible name and expand again. Confirm disabled entries cannot navigate. |
| Column, Row, Flex, Flexible, Expanded, Spacer, ArcaneGap, Gutter, Wrap, Collection | Reverse the flow and change text scale. Check physical gaps, wrapping, remaining space and baseline alignment. |
| Align, ArcaneAspectRatio, AspectRatio, SizedBox, Center, Padding, Container, ArcaneBox | Check the wide and square boxes in the recovered record, auto margins and a complete rounded border. |
| Stack, Positioned, FabSocket, Fab | Open the floating action after recovering a record. Verify its position and that one press adds one record. |
| Carpet, ResponsiveGrid, ResizableLayout | Reduce the available width to 320, resize the divider with the keyboard and restore the previous size. No content should force a wider page. |
| ScrollTargets | Open two documents with the same section name. Each contents link should scroll only its own document. |
| ArcaneScrollArea, ArcaneScrollRailLayout, ArcaneScrollRail, SingleChildScrollView | Scroll the history rail independently. Reopen it and check restoration and compact stacking. |
| ListView, ArcaneVirtualScroll | Scroll to the end of a long list, replace its data with a shorter list and check the final visible record and scroll position. |
| Text, RichText, Markdown, ArcaneKbd, ArcaneSeparator | Check inline styles and headings, escaped markup, key combinations and wrapping captions at enlarged text sizes. |
| ArcaneGlyph, Icon, Logo, Badge, ArcaneStatusBadge | Verify names on icon-only buttons, decorative icons hidden from assistive technology and legible status text across themes. |
| ArcaneAvatar, ArcaneAvatarBadge, ArcaneAvatarGroup, AvatarGroupViewport | Start with a failed image, replace its source and select one avatar. Check overflow count, disabled actions and the fallback initials. |
| Image, CardImage, ArcaneImageCard, ArcaneCarouselSection, CardCarousel, OnHover | Hover over the first photo, leave it, scroll to the final card and activate it. Check image description, finite card width and event order. |
| GalleryBoard, GalleryGrip, GalleryRegion, CarouselTrack, CarouselRegion | Cancel a drag, try a short move and then reorder a tile. Verify hidden slides cannot receive focus and visible captions remain reachable. |
| Card, ArcaneStructuredCard, CardSection, FeatureCard, IconCard, CtaCard, FlexiCardRun | Activate each card and its inner action separately. Check the target, single callback and keyboard focus. |
| PricingCard, PricingGrid, TestimonialCard, RatingStars | Choose each tier, check the review attribution and request a rating. The pressed star changes only after approval. |
| StatCard, StatCardRow, ArcaneChart, ArcaneSpecRow, KeyValueTable | Compare visible values and chart proportions. The catalogue example displays 9 and 18 with progress at one half and full. |
| Button, ButtonGroup, ButtonPanel, IconButton, DeleteIconButton, OnGesture | Activate by pointer and keyboard. Try a cancelled long press and a standalone delete action. Each intended action fires once. |
| ArcaneDropdownMenu, IconButtonMenu, OutlineButtonMenu, TextButtonMenu, PopupMenu, DeleteMenuButton, ArcaneContextMenu | Open a menu with a destructive trigger. Opening must leave the record intact. A context menu preserves the primary form action. |
| ArcaneNavDropdown, ArcaneDropdownItem, ArcaneDropdownDivider, ArcaneDropdownSectionHeader, ArcaneMegaMenu, ArcaneMenubar, ArcaneToolbar | Change the current record while the panel is open. Select the updated destination and check arrows, Escape and focus return. |
| ArcaneDialog, ArcaneActionSheet, ArcaneConfirmDialog, ArcaneAlertDialog, ArcaneDrawer, ArcaneSheet, Panel | Verify cancellation and confirmation are distinct, alert acknowledgement closes once and the panel remains usable above the keyboard. |
| ArcanePopover, ArcaneTooltip, Tooltip, FloatingSurface | Move a trigger near the viewport edge. Check placement, accessible description, Escape and focus return. |
| AlertBody, ArcaneEmptyState, ArcaneToastRegion, ToastStack, ToastSurface | Trigger a failure, retry from the empty state and dismiss one of two notifications. Keep the other visible until its own timeout. |
| ArcaneForm, ArcaneFormField, ArcaneFormScope, ArcaneFormSection, FormActions, FormHeader | Submit an invalid draft, correct it, submit again and reset. Verify validation, callback count and the restored values. |
| ArcaneFieldContent, ArcaneFieldDescription, ArcaneFieldError, ArcaneFieldGroup, ArcaneFieldLabel, ArcaneFieldLegend, ArcaneFieldScope, ArcaneFieldSeparator, ArcaneFieldSet, ArcaneFieldTitle, ArcaneFieldWrapper, FieldLayout | Disable a nested fieldset, check focus order and ensure each label and error describes the intended control exactly once. |
| ArcaneBoolField, ArcaneColorField, ArcaneDateField, ArcaneEnumField, ArcaneStringField, ArcaneTimeField | Rebind a field and submit an invalid color or time. Keep the draft separate from the last accepted typed value. |
| ArcaneInputGroup, InputGroupButton, TextInput, TextArea, OtpField, OtpSlots | Edit at compact width, change selection, paste a code and check the caret, focus and completion count. |
| ArcaneCheckbox, ArcaneToggleSwitch, Checkbox, ToggleSwitch, ArcaneRadio, ArcaneRadioGroup, RadioCards | Decline a request, then accept it from the parent. Check each live value, the original server markup and keyboard operation after hydration. |
| ArcaneCycleButton, ArcaneToggleButton, ArcaneToggleButtonGroup, ArcaneToggleGroup, ControlGroup | Change a selection, press the selected edition again and disable the group. Check pressed state and callback count. |
| ArcaneSelect, Selector, ChoiceTrigger, CommandRegion, DatePicker | Filter results, select with Enter and cancel a date draft. Stale results cannot commit a choice. |
| ArcaneSlider, Slider, SliderTrack | Change bounds and switch between single and range input. Check keyboard steps and accessible names and values for both endpoints. |
| ArcaneFaqAccordion, ArcaneDisclosureGroup, DisclosureContent, DisclosureTrigger, Expander | Reorder repeated questions while one is open. Check independent answers, expanded state and content retained through a parent update. |
| ArcaneTabBar, ArcanePagination, PageButton, DataTableView | Skip disabled tabs, change the page size and sort while records are selected. Check selection by record identity. |
| ArcaneCheckItem, ArcaneCheckList, ArcaneFeatureRow, ListMarker | Compare included and excluded features, check marker descriptions and wrap long list entries without clipping the glyphs. |
| ArcaneProgressBar, ArcaneCircularProgress, ProgressBar, FancyProgressBar, ArcaneLoadingSpinner, ArcaneSpinner | Check determinate values, indeterminate announcements and reduced motion. |
| ArcaneSkeleton, ArcaneSkeletonCard, ArcaneSkeletonText | Check placeholder size, decorative semantics and suspension when motion is reduced or the element leaves view. |
| ArcaneSlotCounter, ArcaneSlotCounterCard, ArcaneSlotCounterRow | Compare a fixed value and an animated value. Announce settled digits and honor reduced motion. |
| ProseTable | Check HTML column headers and record labels. In Flutter, resize the fallback layout and exercise the controls inside its cells. |
| MinimalismButton | Select a type family. Check the 44-pixel tab height and confirm the callback fires once. |
| AsciiButton, AsciiSceneSelect | Activate the step button and change the compact scene picker. Verify the selected value and the accessible name. |
| MinimalismDatum, MinimalismOrbit, MinimalismReveal, MinimalismText | Check static data, keyboard focus during reveal, cursor cleanup and reduced motion. |
| AsciiArt, AsciiDivider, AsciiFrame, AsciiHeading, AsciiImage, AsciiRadialMeter, AsciiText | Check labels, meter values, heading semantics and conversion of a two-tone image. Keep decorative characters out of the accessibility tree. |
| AsciiField, AsciiMotionScope, AsciiNebula, AsciiSignal | Pause a running scene, resume it and scroll it out of view. Compare frame counts and retained controls. |

## Review stateful widgets

The [renderer inventory](renderers.csv) lists the concrete public widgets routed through StatefulWidget. A host can mount a widget without testing its behavior. Use the table below to choose the action to verify when changing one of those widgets. Each row covers a specific interaction. Other variants, assistive technology and platform integrations need separate review.

Run the [Flutter adapter tests](../../packages/arcane_ui_flutter/test/), [native showcase tests](../../showcase/arcane_ui/native/test/) and [Chromium tests](../../showcase/arcane_ui/web/test/dashboard_browser_test.dart) as described above. The [hydration tests](../../showcase/arcane_ui/test/hydration.cjs) exercise the dashboard after the static page loads. Shared scenarios live in [arcane_ui_test](../../packages/arcane_ui_test/lib/arcane_ui_test.dart).

| Widget | Action and expected result |
|---|---|
| ScrollTarget | Jump to an offscreen heading. Rename or remove it and confirm that the old link leaves the scroll position unchanged. |
| ArcaneAccordion, ArcaneDisclosure | Expand a section, change its contents and check the parent selection and editor state. |
| ArcaneAlert | Dismiss an alert and keep the accepted value. |
| ArcaneAuthProvider | Change accounts and check that the route guard reevaluates access. |
| ArcaneCalendar, ArcaneDatePicker, ArcaneTimePicker | Navigate, cancel, confirm and clear. Controlled pickers wait for the parent to accept changes. |
| ArcaneCombobox, ArcaneSelectDialog | Resolve two searches out of order. Only the latest result can be selected. |
| ArcaneCommand | Press Enter immediately after editing. The action must match the new query. |
| ArcaneField, ArcaneFormProvider | Change the bound key, submit invalid data and reset. Check the values and validation messages. |
| ArcaneFlexiCards, ArcaneFlexiCardsSimple | Expand cards by pointer or focus and check that a child action runs once. |
| ArcaneGallery | Move and reset a tile. Check that its button and caption still work. |
| ArcaneHoverCard | Enter and leave the trigger, then move focus between the trigger and content. Check dismissal. |
| ArcaneInfiniteCarousel | Pause motion and check that a hidden slide cannot take focus. |
| ArcaneOtpInput | Paste a code, edit a digit and check the caret and completion callback. |
| ArcaneResizable, MutableText, Search | In the dashboard, collapse and restore Brief, edit the workspace title and filter records. Check the hydrated page too. |
| ArcaneSidebar, ArcaneTabs | Request a change and verify the controlled selection follows the parent. |
| ArcaneSonner, ArcaneToast | Dismiss one notification and preserve the remaining queue and timers. |
| DataTable | Sort, select a row and activate a nested button. Check that each action runs independently. |
| SliverScreen, ArcaneSidebarSubMenu, ArcaneInlineHeroBanner, ArcaneTopAnnouncementBar, ArcaneNavigableCarousel, ArcaneHeroCarousel | Open Stories, move to the second slide, use Read notes and dismiss the notice. Check that the submenu stays open on the same slide and both callbacks ran once. |
| DialogText, ConfirmText | Exceed the length limit, cancel and try an incorrect confirmation phrase. Only an exact match can confirm. |
| DialogEmail | Check the email input type, replace the initial address and save once. |
| DialogDate, DialogDateMulti, DialogTime | Change the day, select a second day twice and remove the original, then clear the time. Each dialog commits only on Done. |
| DialogDateRange | Choose the later date first. Done remains disabled until the second date, then returns the dates in order. |

Run the dialog and announcement cases separately from the checkout root with the following commands.

```sh
(cd showcase/arcane_ui/native && flutter test test/showcase_test.dart --name 'announcement dismissal|editor dialogs')
(cd showcase/arcane_ui/native && flutter test test/conformance_test.dart --name 'cancel discards text|date range replaces')
(cd showcase/arcane_ui/web && dart test -p chrome test/dashboard_browser_test.dart -n 'announcement dismissal|editor dialogs')
```

## Verify restoration

The native integration test opens project details from command search, saves and clears an allocation note, toggles Review history, opens a review with a long press, filters related records, then resumes the search and chart flow. It also exercises connectivity, device information, preferences and complete and incomplete file transfers. Android also round-trips a generated test identifier through encrypted storage under the test key `arcane.integration.roundtrip`. The Android and iOS jobs run the integration test before the process restoration or link tests.

Run the following from the checkout root with a disposable Android API 36 emulator at 1080 × 2400 and 420 dpi. Use its actual serial number. The test stops only the showcase, starts it normally, increments the session counter, opens Gallery, backgrounds the activity and ends its process. It requires a new process to reopen Gallery and verifies system Back returns to the saved session. A Flutter widget test alone cannot check the platform's predictive Back decision.

```sh
(cd showcase/arcane_ui/native && flutter build apk --release)
emulator=emulator-5554
adb -s "$emulator" install -r showcase/arcane_ui/native/build/app/outputs/flutter-apk/app-release.apk
python3 showcase/arcane_ui/test/android_restoration.py "$emulator"
```

For keyboard and modal accessibility checks, use the same disposable emulator with an English software keyboard enabled. Start on the dashboard. The script opens the command palette in Gallery and types `summary` six times, clearing the field between attempts. Each draft must be complete. Android must report a separate search label and distinct, vertically ordered targets for the field, result and Close button above the keyboard. The draft must survive keyboard dismissal. The script closes the dialog through the visible button and verifies that Gallery becomes accessible again. An empty accessibility tree is a failure even if the dialog is clearly visible on screen.

```sh
adb -s "$emulator" shell settings put secure show_ime_with_hard_keyboard 1
python3 -B showcase/arcane_ui/test/android_keyboard.py "$emulator"
```

Run the following optional camera check with the restoration script above. Append `--camera` to the Python command on an English AOSP emulator with Camera2 configured for a virtual scene. Complete its first-run setup first. The additional check opens the camera, ends the background app process, takes a simulated photo, accepts it and requires the relaunched app to save the recovered image. Repeat the flow twice to check independent process restarts. Verify the first relaunch shows a savable image each time. Shared code should call recoverImage once. Only the Android adapter retries empty results for an interrupted picker. Run the adapter tests for cancellation, overlapping requests, timeouts and failures. CI uses the disposable API 36 emulator with an emulated rear camera. Only the Camera2 app receives camera and microphone permissions in this fixture. Verify real permission prompts separately on hardware.

Build the simulator app with `flutter build ios --simulator --debug` in the native host. The [iOS workflow](../../.github/workflows/arcane-ui.yml) runs the same Dart integration suite through [RunnerTests](../../showcase/arcane_ui/native/ios/RunnerTests/RunnerTests.swift) with `TEST_RUNNER_ARCANE_INTEGRATION=1` and `FLUTTER_TARGET=integration_test/showcase_test.dart`. XCTest reads the Flutter plugin results directly and fails on a missing, empty or failed report. Use `FLUTTER_TARGET=lib/main.dart` for the separate navigation and photo tests so they launch the regular app.

## Verify offscreen motion

From packages/arcane_ui_flutter, run `flutter test test/visibility_test.dart test/scene_test.dart`. The [visibility tests](../../packages/arcane_ui_flutter/test/visibility_test.dart) check that the host stops requesting frames after the last moving control leaves the viewport. They also move a retained scene across a clip and a scaled window edge, hide the scene without scrolling and suspend a signal while a sample is pending. The first sample after resuming should advance the series by 100 milliseconds.

After building the web showcase, run `npm test` from showcase/arcane_ui/test. In Gallery, Preview loading state should start the pulse when the placeholder becomes visible. The hydration test simulates a hidden tab, restores the page and checks cleanup when the placeholder is removed. The Chromium suite also scrolls the four control types out and back twice. Check the status and progress labels independently of animation.

## Measure browser frame intervals

Open the Ascii playground on both hosts. Lower intensity and verify that the field, chart and text slow down together. Reload the screen and check the saved settings. Enable reduced motion at the system level while the app still allows animation. Check that the chart stops, the label is readable and the field still responds to touch. Cancel or release the gesture and check that the original cells return. The hydration test sends 65 moves before the next display frame, checks for a single bounds read and compares the result with a touch at the final position. A move cancelled in the same frame must leave the field unchanged. The native and browser fixtures also check that text below the viewport starts its reveal only when it enters view.

Run `node performance.cjs` alongside the Playwright tests after building the release site. It scrolls 100 records over two seconds, then observes four seconds of a visible Ascii scene. It reports the number of mounted rows, the largest text layer including line breaks, DOM mutation batches and the interval between animation callbacks in `web/build/performance.json`. At 375 by 540 pixels it moves the scene offscreen and measures the visible chart alone for four seconds. The chart must change its meter value while the field stays frozen. Playback resumes when the field is visible again. After timing, the test delays scene measurement inside the update, verifies the grid shrinks and waits for full detail to recover. A second test uses a mutation observer to delay the browser after the text is written. The grid must shrink again and return to full detail when reduced motion is enabled. The test checks that the compositor hint is present during playback and released when paused or offscreen. A callback interval over 25 ms immediately after a grid update counts as a slow sample. Intervals while hidden or paused are excluded. The test also measures the text bounds in a 1,728 by 960 pixel field. The scene must reach at least 95 percent of each dimension within 160 columns and 56 rows. Browser callback intervals and Flutter frame spans measure different parts of the rendering process. Neither establishes performance on physical phones.

## Measure Ascii drawing costs

From packages/arcane_ui, compile the [benchmark](../../packages/arcane_ui/tool/scene_benchmark.dart) with `dart compile exe tool/scene_benchmark.dart -o scene_benchmark`. Run the executable on an idle machine. Use the same SDK and architecture when comparing runs. The benchmark alternates the text and direct drawing paths, checks that the visible cells match and reports the median time per frame across eight timed batches for each of three grid sizes. Each batch draws every effect four times.

The Flutter painter reads nonblank cells directly and caches the nineteen ink colors until the palette changes. The benchmark measures CPU time through cell submission. Use the device profile below for glyph lookup, GPU work and the full frame budget.

## Record device evidence

The [shared scene test](../../packages/arcane_ui_test/lib/arcane_ui_test.dart) stops the clock and switches through every effect. The browser and Flutter suites compare each captured field with the initial frame from a fresh grid. The browser also compares all color layers with the expected character data. A paused frame keeps its resolution when a user switches effects.

Run `arcane doctor` to get the device ID. From the showcase root or a generated project, run `arcane profile DEVICE_ID` on a desktop or signed physical device. The command runs Flutter drive in profile mode and writes a fresh `native/build/arcane_profiles/run-*/profile.json` alongside Flutter's raw response. Run the moving scene with reduced motion off in the app and on the test device. A stationary scene cannot establish animation performance. The test checks that at least two paints were submitted and the captured grid changed.

On Linux, install the development headers for GTK 3 and libepoxy. The [runner](../../showcase/arcane_ui/native/linux/runner/my_application.cc) uses OpenGL by default. When EGL identifies a Mesa software device, the runner draws directly with Skia to avoid emulating OpenGL on the CPU. Check `linuxRenderer` and `mesaSoftwareDetected` in the profile. A false detection flag can mean the driver lacks device queries. Confirm hardware acceleration separately before certifying GPU performance. Use `FLUTTER_LINUX_RENDERER=opengl arcane profile linux` to compare the same host or run plugins requiring GL textures. Explicit Impeller or Flutter GPU requests also select OpenGL.

The [timing helper](../../packages/arcane_ui_test/lib/src/frame_statistics.dart) selects frames by the engine frame numbers at the beginning and end of each exercise. Flutter can report frames in batches. The extra 1.05 seconds after each exercise allow late reports to arrive. Frames begun during that wait and before the exercise are excluded. Run `dart test` in packages/arcane_ui_test to check these boundaries.

After the two app exercises, the [integration test](../../showcase/arcane_ui/native/integration_test/showcase_test.dart) removes the showcase and moves a white square across a solid background for two seconds. Keep the same window size throughout the run. The `reference` measurements show how this Flutter engine and rendering backend handle a simple animation. If the reference also misses the budget, check the rendering backend and system load and repeat on representative hardware. If only the app is slow, inspect its build and raster stages separately. Each exercise samples different frames. Subtracting their percentiles cannot isolate the cost of a widget.

Read the fields in profile.json together. Older generated hosts may omit the reference exercise.

| Field | Meaning |
|---|---|
| elapsedUs and frames | Exercise time and number of reported frames in the window |
| intervalP95Us | 95th percentile interval between reported frame vsync timestamps |
| buildP95Us and rasterP95Us | 95th percentile durations of the two engine stages |
| p95Us | 95th percentile pipeline span, including latency |
| buildOverBudget, rasterOverBudget and overBudget | Counts over 16,667 microseconds for build, raster and total span. The sets can overlap |
| paints | Number of paints by the scene or the reference painter |
| minCells and maxCells | Smallest and largest character grids submitted during the scene exercise |
| widthPx and heightPx | Physical window dimensions during the reference exercise |

Percentiles use the nearest rank. Engine frames include unrelated animation, so use paints to count the scene's own updates. Earlier reports without `sampling: exercise-only` included frames outside the exercise. Rerun those measurements before comparing results. The repository workflow saves a separate report for each desktop. The CLI records platform, OS description and UTC time. The report omits the device name and serial number. A missing or incomplete response fails the command. Timings above the target remain visible for review.

For a direct toolchain run from the native host, use `flutter drive -d DEVICE_ID --profile --driver=test_driver/integration_test.dart --target=integration_test/showcase_test.dart`. Record model, OS, refresh rate, rendering backend, thermal state and the scroll and scene results separately. The test scrolls through 100 rows of a 10,000-item list, filters to record 9876, checks that the scroll offset returns to zero, opens that record and selects the Chart tab. It then measures the Ascii ticker. Total pipeline span includes latency. Check build and raster durations, missed frames and user interaction against the 16.7 ms target at 60 Hz.

To repeat a macOS measurement with the same executable, run `arcane profile macos` first. From the checkout's showcase/arcane_ui/native directory, run the following before another build replaces the profile bundle.

```sh
app="$PWD/build/macos/Build/Products/Profile/arcane_native.app"
out="$(mktemp -d "${TMPDIR:-/tmp}/arcane-repeat.XXXXXXXX")"
shasum -a 256 "$app/Contents/Frameworks/App.framework/Versions/A/App"
FLUTTER_TEST_OUTPUTS_DIR="$out" flutter drive --no-pub --profile -d macos \
  --use-application-binary="$app" --driver=test_driver/integration_test.dart \
  --target=integration_test/showcase_test.dart
cat "$out/integration_response_data.json"
```

Use a fresh output directory for each run. Compare the hashes and retain all results. This direct run writes the raw Flutter timings without the CLI metadata. Record any warning about bringing the app to the foreground. A successful integration check can still miss the frame budget. Repeat with a visible foreground window and an idle host before attributing a slowdown to a code change.

Open **Gallery → Open menu → Show drawer**. Increase the system text size, rotate the phone, and check the Work queue again. Verify that it stays inside the safe area, that the selected task is still reachable, and that you can dismiss the drawer and return to the menu.

With VoiceOver or TalkBack enabled, open **Gallery → Review capacity** and turn on **Set a minimum**. Move through both thumbs. Verify that each announces its name, current value and available adjustments. Adjust each end until the values meet, then move them apart again. Confirm the other thumb stays in place. Switch back to a single value and check that only one adjustable control remains.

On a physical phone, verify capture, preview, save, cancellation, permission denial, missing hardware, backgrounding and a cold launch. Check VoiceOver or TalkBack announcements, focus return and keyboard dismissal. Verify that a selected photo remains readable through save and a failed replacement leaves the old file intact. Test the custom URL scheme on a cold launch and while editing. Review secure storage with the signed app's real entitlements.

## Publication order

Confirm the package names, repository metadata, license, publisher ownership and version numbers. Check each hosted dependency without local overrides as its prerequisite becomes available. Start with arcane_ui_theme and arcane_ui_platform, then arcane_ui, then arcane_ui_test and both adapters. Release arcane_ui_cli after its generated projects can resolve the published versions. Verify a new installation outside the repository.

Keep the prerelease designation until all six builds, component coverage, native extensions, theme certification, physical-device tests and critical accessibility and state checks are accounted for. Preserve Arcane Jaspr 6.1.0 and its documentation until verified replacement paths exist.
