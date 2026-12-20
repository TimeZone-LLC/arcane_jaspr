# Arcane Docs reader

Search Arcane Jaspr and Lexicon, save articles, and try 83 live examples. The shared Dart app in `app/` runs in the Jaspr web host and the Flutter native host. The [existing documentation site](../README.md) has its own build and deployment.

## Switch themes

Jaspr starts in light Ascii Original. Lexicon starts in dark Neon Green. The header offers a stylesheet and a palette. On phones, open the navigation menu first. The reader stores the selected variant separately for each collection. Mode and saved pages are shared on the device. The bottom of the navigation tree has the collection switcher and saved pages. Searching covers both collections.

Theme and palette controls use the same `ArcaneDropdownMenu` as the dropdown example. They keep the toolbar’s closed appearance. Open menus line up with the start of the control when space permits, and the selected item shares the same label column as the other choices.

The reader reserves space for the page outline only when it is visible. Component demos and navigation share the article width. NeuComic and NeuBrutalism center wide examples at up to 1088 logical pixels and keep ordinary articles within 760.

The style registry in `app/lib/original_styles.dart` comes from the computed CSS of the original sites. Jaspr has 33 variants across seven families. Lexicon has 21 variants across five. The font notices and optional local font setup are in [native/fonts](native/fonts/local/README.md).

Each collection has one **Home** link under **Pages**. Search for **Ascii**, **Minimalism** or **Styling** to open the standalone demos. The showcases start in the reader’s color mode. A local paper or ink choice lasts until you change the reader’s mode.

In Lexicon, **Docs** opens the original documentation index at `#/lexicon/docs`. **Home** at `#/lexicon` opens with the same introduction, then shows the animated theme example and the three linked documentation sections. They share a palette and can be saved separately. In **Saved pages**, choose **Arcane Lexicon** for the index or **Arcane Lexicon Home** for the showcase. Search results for the index open **Docs**.

Article footers follow the original reading order. Choosing the current page again returns you to the top. **Edit this page** opens the matching Markdown file in the preview branch on GitHub.

Open **Pages → Home** and switch stylesheets to see the selected theme in motion. Ascii offers 15 animated backgrounds, 23 interactive illustrations, lettering and a station console. Minimalism has an orbit, editable type specimens and replay controls. Windows 95 opens Display Properties with five screen savers. Neon lets you change the waveform and gain. Shadcn tracks a publishing checklist. NeuComic redraws a comic panel with each sound effect. NeuBrutalism lets you shift the pattern and invert its colors. Each of these five Jaspr homepages includes a component lab and a collapsible **Documentation guide** with the original introduction and links. Use the motion controls to pause playback. System reduced motion takes priority.

Ascii Home uses the full page width. The toolbar and the animation’s own pause button control the same playback state. Switching themes keeps the Ascii setting and lets the other theme run its own animations. Open **Browse docs** to search or choose an article from the drawer. On wide screens the sidebar stays open while reading articles. In Minimalism, **Use ink** and **Use paper** sit beside **Replay text** and change the showcase locally.

The Jaspr reader includes 83 examples. There are 66 documented examples and 17 more in the component lab. In a component preview, choose **Arcane Jaspr** for the original source or **Arcane UI** for the shared implementation. On Ascii article pages, expand **View code** first. On Ascii and Minimalism Home, the component lab opens with the original source visible. Choosing another example updates both the preview and its code.

Component examples follow the reader by default. On the Button page, hold the primary button to see the selected theme’s press treatment, then release to increment the counter. Use **Preview theme** to compare another preset without changing the article. Choose **Use reader theme** to follow the reader again.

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

With the static reader served locally, test the animated Home pages at desktop and phone widths in both browsers. Replace the URL with the root of your reader build.

```sh
node home.cjs http://127.0.0.1:19848/reader/
node home.cjs --webkit http://127.0.0.1:19848/reader/
```

To compare the original controls with the shared reader across seven stylesheets, serve the combined archive on port 19848. Run these checks from `reader/test/`. Each command also accepts the original site and reader URLs as its first two arguments.

```sh
for control in button selection choice field grid component; do
  node "${control}_styles.cjs"
  node "${control}_styles.cjs" --dark
done
node button_styles.cjs --touch
node button_styles.cjs --touch --dark
node minimalism_fields.cjs
node minimalism_fields.cjs --dark
node minimalism_touch.cjs
node minimalism_touch.cjs --dark
node dropdown_menu.cjs
node dropdown_menu.cjs --dark
for test in combobox_popup select_popup date_popup dialog_panels command_choices floating_panels \
    ascii_frames ascii_card ascii_cadence ascii_playback lexicon_home_ascii \
    carousel_geometry minimalism_motion reader_pickers \
    form_touch lexicon_article_icons lexicon_disclosures lexicon_endings lexicon_links lexicon_tables; do
  node "${test}.cjs"
  node "${test}.cjs" --dark
  node "${test}.cjs" --webkit
  node "${test}.cjs" --webkit --dark
done
node home_geometry.cjs
node home_geometry.cjs --dark
for test in article_viewports home_viewports sidebar_scrollbars scroll_area lexicon_table_scroll \
    compact_previews printed_actions progress_actions calendar_viewports \
    toolbar_brand outline_styles stretch_actions style_specimens; do
  node "${test}.cjs"
  node "${test}.cjs" --dark
done
node progress_actions.cjs --hidden-scrollbars
node progress_actions.cjs --hidden-scrollbars --dark
for test in code_geometry reader_pickers preview_origins dropdown_menu calendar_viewports \
    contents_spacing lexicon_block_labels style_specimens; do
  node "${test}.cjs" --scrollbars
  node "${test}.cjs" --scrollbars --dark
done
node stretch_actions.cjs --hidden-scrollbars
node stretch_actions.cjs --hidden-scrollbars --dark
node component_titles.cjs
node component_titles.cjs --dark
node ascii_studies.cjs
node ascii_studies.cjs --dark
node landing_geometry.cjs
node landing_geometry.cjs --dark
node landing_links.cjs
node landing_links.cjs --dark
node home_labs.cjs
node home_labs.cjs --dark
node image_study.cjs
node image_study.cjs --dark
node hourglass.cjs
node hourglass.cjs --dark
node selection_focus.cjs
node selection_focus.cjs --dark
node preview_origins.cjs
node preview_origins.cjs --dark
node skeleton_motion.cjs
node skeleton_motion.cjs --dark
node lettering.cjs
node lettering.cjs --dark
node palette_styles.cjs
node palette_styles.cjs --dark
node ascii_rules.cjs
node ascii_rules.cjs --dark
node toolbar_spacing.cjs
node toolbar_spacing.cjs --dark
node toolbar_glyphs.cjs
node toolbar_glyphs.cjs --dark
node initial_appearance.cjs
node initial_appearance.cjs --webkit
node sidebar_spacing.cjs
node sidebar_spacing.cjs --dark
node sidebar_labels.cjs
node sidebar_labels.cjs --webkit --dark
node contents_spacing.cjs
node contents_spacing.cjs --dark
node navigation_feedback.cjs
node navigation_feedback.cjs --dark
node code_geometry.cjs
node code_geometry.cjs --dark
node lexicon_columns.cjs
node lexicon_columns.cjs --dark
node lexicon_breadcrumbs.cjs
node lexicon_breadcrumbs.cjs --dark
node lexicon_breadcrumbs.cjs --jaspr
node lexicon_breadcrumbs.cjs --jaspr --dark
node lexicon_prose.cjs
node lexicon_prose.cjs --dark
node lexicon_index.cjs
node lexicon_index.cjs --dark
node lexicon_steps.cjs
node lexicon_steps.cjs --dark
node article_headings.cjs --scrollbars
node article_headings.cjs --dark
node article_headings.cjs --webkit
node article_headings.cjs --webkit --dark
node article_positions.cjs
node article_positions.cjs --dark
node article_spacing.cjs
node article_spacing.cjs --dark
node article_spacing.cjs --tables
node article_spacing.cjs --tables --dark
node article_footer.cjs
node article_footer.cjs --dark
node reader_links.cjs
node reader_links.cjs --webkit
node lexicon_blocks.cjs
node lexicon_blocks.cjs --dark
node lexicon_block_labels.cjs
node lexicon_block_labels.cjs --dark
```

The popup checks compare the reader with the original themes at 375px and 1440px. They check the date picker’s 42 day cells, month navigation, focus and selection, including touch scrolling on a 667×320 screen. They also cover combobox filtering, keyboard and pointer selection, command shortcuts, popovers, hover cards, and opening and dismissing dialogs, prompts, sheets and drawers. The Select check opens the code example picker in all seven Jaspr themes at desktop and phone widths. It also compares NeuComic and NeuBrutalism with their original menus. Web and Flutter use the themed menu for all `ArcaneSelect` fields. On the web, named and required fields retain form submission and validation.

The reader limits drawers to the viewport on small screens. Minimalism and Shadcn drawers can use the full viewport height even when the example is shorter. Neon uses its card color behind open panels to keep the content legible. The Lexicon block checks compare Markdown tab labels, code and frame labels, color values and file tree indentation.

The Lexicon article checks compare the reading column, inline icons, file tree markers and card spacing at 320, 375, 768 and 1440 pixels. The desktop check also compares hover and press feedback.

The card checks cover Ascii padding on both sides of the 500px breakpoint. The carousel check compares wrapping, card spacing and whether you can scroll to the last card on a phone.

Chromium normally hides scrollbars in headless mode. The viewport checks enable them to compare Home and article positions near layout breakpoints. They also check the width left for text in the sidebar and Scroll Area example. Use `--scrollbars` to check the heights of code panels, the spacing of grouped buttons and the page position when a menu or drawer opens.

The compact preview checks compare the positions of both resizable panes, verification digits, alerts, switches, disclosures, charts and tables at 320, 375, 912 and 1440 pixels. The calendar check compares the original week layout and navigation buttons, allowing the days to expand into the surrounding padding when the original labels would overlap. The Lexicon checks exercise both grouped and standalone disclosures and compare reading times with the published text.

The toolbar picker checks compare document scrollbar styles with the originals. They also verify that opening a menu preserves the page width and scroll position, that each row responds across its full width, and that Escape returns focus without moving the phone drawer. The touch checks compare fields, actions, switches and verification digits at 320, 375 and 768 pixels.

The navigation checks compare sidebar rows and hover and press styles with the original sites. They also check touch cancellation, keyboard activation and navigation to repeated headings. The Lexicon prose check measures the distance between headings around lists, quotes, callouts and a theme reference table at 375 and 1440 pixels.

The lab checks compare the Ascii example list and reset control and the expanded Minimalism index at 320, 375 and 1440 pixels. The Windows 95 hourglass check compares all 15 frames and their durations with the original GIF and APNG at 1×, 2× and 3× display densities.

The image study check opens the file picker with offline fixtures, compares the generated text and checks cancellation, invalid files, inversion, copying and restoration of the sample.

The preview origin test compares fractional positions and sizes of the preview frame and its contents. The skeleton motion test samples opacity at seven points in the original animation cycle.

The palette test switches through the 33 Jaspr and 21 Lexicon variants. It compares the introduction and installation pages against their original renders, including the fonts Chromium used, heading geometry, text and background colors, the installation icon, contents typography and inline code spacing.

The lettering test compares the eight rows and five colors of the ASCII heading with the original at 1440, 375 and 320 pixels. It checks the font and rendered dimensions in each layout.

The dropdown comparison checks the opened panel, command labels, hover colors and selection indicators against each original theme. The following reader-only checks accept a single reader URL. They verify that a long press opens the context menu, a drag cancels the hold, keyboard focus returns to the trigger, check marks stay clear of labels, and the last command remains reachable in short landscape windows.

```sh
node menu_surfaces.cjs
node menu_surfaces.cjs --dark
node context_touch.cjs
node context_touch.cjs --webkit
node menu_viewports.cjs
node menu_viewports.cjs --scrollbars
node menu_viewports.cjs --webkit --dark
node panel_touch.cjs
node panel_touch.cjs --webkit --dark
```

The panel touch check taps the edges of drawer close controls and compares paired action heights on a 320px phone viewport across all seven themes.

The Ascii menus stay inside the viewport. The Windows 95 phone layout gives the example the full reading column. Neon reserves 16px for context menu check marks so they don't overlap the text.

The component comparison measures 56 examples in each of the seven Jaspr themes. It flags differences greater than one CSS pixel in width or height. It also checks typography, sidebar backgrounds, chart frames, splitter, tab and menu keyboard controls, disclosure state, pagination, grouped search, progress and slider interaction. Set `ARCANE_COMPONENT_CAPTURES` to save paired screenshots for reviewing colors, type and artwork.

For a strict comparison, save light and dark captures to the same directory. Run `node component_pixels.cjs /path/to/captures` from `test`. It compares all 784 pairs, reports the bounds of differing pixels or mismatched image sizes, and exits with an error on any difference. The comparison includes antialiasing and animation frames. Use `skeleton_motion.cjs` to compare the animation timing separately.

Run `node component_styles.cjs --guides` and `node component_styles.cjs --guides --dark` for the ten concept and style demos. Save them in the same directory and run `node component_pixels.cjs --guides /path/to/captures` to compare all 924 pairs.

The grid comparison checks both tables, avatar groups and calendars. It compares example bounds, cell text, type and padding, then exercises the date selection and month controls. Set `ARCANE_GRID_CAPTURES` to a directory to save matched screenshots of each original and reader sample.

Run `npm run test:interactions` to check press, hold, release, cancellation, keyboard and disabled states in the shared web adapter. Flutter button and field tests live in `packages/arcane_ui_flutter/test`. The reader’s Flutter tests check the sidebar colors and breadcrumb position against the source sites at 1160 px and save captures under `native/build/reader-themes/`.

## Package both websites and the reader

Keep the two website checkouts side by side as `arcane_jaspr` and `arcane_lexicon`. Build the shared web host as above, then run the following from the directory containing the two repositories.

```sh
(cd arcane_jaspr/arcane_jaspr_docs/arcane_jaspr_docs_web && dart pub get && dart pub global run jaspr_cli:jaspr build --dart-define=BASE_URL=/arcane_jaspr)
(cd arcane_lexicon/example && dart pub get && dart pub global run jaspr_cli:jaspr build --dart-define=BASE_URL=/arcane_lexicon)
node arcane_lexicon/tool/extract_theme_css.mjs arcane_lexicon/example/build/jaspr
python3 arcane_jaspr/arcane_jaspr_docs/reader/tool/package_web.py arcane_jaspr arcane_lexicon Web.zip
```

The packager checks for the reader’s JavaScript, font stylesheets and font files before replacing the archive. If an incremental build leaves only `index.html`, run `dart run build_runner clean` in `reader/web` and build the static site again.

Serve the extracted archive at the origin root with directory index support. The root opens `/arcane_jaspr/docs/`. The Lexicon site is at `/arcane_lexicon/` and the shared web reader is at `/reader/`. Old hash links continue to open in the reader.

For visual comparison, serve the original sites at the same paths on a separate origin. The comparison used Jaspr `a463bb4d` and Lexicon `a141a13e`. From `reader/test/`, run `node static_fidelity.cjs REFERENCE_ORIGIN SIBLING_CHECKOUTS_DIRECTORY`. This compares Chromium pixels for the two websites. It does not test Flutter rendering. Run `node extract_original.cjs REFERENCE_ORIGIN` to regenerate the reader’s style registry when deliberately updating the reference.

## Reader limits

Flutter and the shared web reader draw their own navigation and article widgets. Text metrics, metadata and component examples can differ from the original sites. The reader translates Lexicon markup into a portable Markdown subset and renders shared widgets. Raw HTML is never inserted into the page. On Ascii Home, **Choose image** converts a local PNG, JPEG or WebP up to 16 MiB and 16 megapixels. The reader converts the first frame locally and scales the longer edge to at most 640 pixels. **Restore sample** restores the original ringed planet. Saved pages and appearance preferences stay on the current device or browser.

### Compare reader layout with the original site

Run `node article_positions.cjs` and `node article_positions.cjs --dark` from `test/` to compare the vertical positions of article headings and edit links at 375 and 1440 pixels. Add `--scrollbars` to measure the space taken up by visible scrollbars. The check reads routes from the generated book and tests each collection’s stylesheets. It flags movement over one CSS pixel, including repeated headings. When the original Windows 95 sidebar crowds the phone column, it checks the reader for overflow and usable width. Both sites need the same fonts.

Run `node home_geometry.cjs` and `node home_geometry.cjs --dark` from `test/` to compare Ascii and Minimalism Home at 18 widths from 320 to 2560 pixels. The checks cover the main actions, lettering, orbit, study controls and Ascii navigation drawer. Run `node landing_geometry.cjs` to check the actions, terminal and numbered steps on the other five homepages. Use `node home_labs.cjs` for the Ascii and Minimalism labs. Repeat with `--dark` to compare dark mode.

Run `node ascii_frames.cjs` to compare all 15 Ascii backgrounds at desktop, phone and landscape sizes, verify six palettes, and check the first frame after switching scenes. `node minimalism_motion.cjs` compares the orbit, hover pause and text animation on Jaspr and Lexicon Home. Both checks support `--webkit` and `--dark`.

Run `node ascii_playback.cjs` to check the moving border star and pause controls across theme changes. The `ascii_cadence.cjs` test limits browser animation callbacks to 30 Hz and checks for early frames on Jaspr and Lexicon Home in portrait and landscape. Both tests support `--webkit` and `--dark`. Use a physical phone to measure sustained animation performance.

Run `node palette_styles.cjs` to compare all 54 palettes, including the document background and scrollbar colors. Repeat with `--dark`. The `outline_styles.cjs` test checks the alignment of Ascii contents links and the raised edges around Windows 95 articles.

Use `node component_titles.cjs` to compare sidebar button dimensions and alignment, long component titles and source paths on phones. It also checks that text still wraps at 200% zoom.

From `test/`, run `node reader_layout.cjs READER_URL ORIGINAL_JASPR_DOCS_URL OUTPUT_DIRECTORY` with both builds served locally. The check compares the Introduction heading and Overview row against the browser’s measurements of each original stylesheet at three viewport widths. It subtracts the height of the two removed links under Pages and saves paired screenshots for visual review. The phone check expects a usable full column in Windows 95 because the legacy site leaves a gap for its hidden sidebar.

The code checks compare line positions, syntax colors, horizontal scroll range and Copy controls in both collections. The breadcrumb checks compare Lexicon links and separators on wide and narrow screens.

The article checks compare heading positions after code samples, lists and tables in both collections. Use `--tables` for long reference pages, including the stacked Ascii records on narrow screens. The footer checks cover previous and next links and the responsive layout of the article footer. The Lexicon checks exercise interactive Markdown examples, keyboard navigation, bookmarks and syntax highlighting. Use the original site and reader roots as the first and second arguments when serving the builds on different ports. The link checks take only the reader root.

Run these checks from `test/` with the shared reader running. The scrolling tests visit all seven Jaspr themes, scroll with Page Down, follow an article heading, open another page and check the mobile drawer at 375 pixels. The accessibility tests cover keyboard navigation and focus when the drawer and pickers open, close or move as the viewport changes. They run across all seven Jaspr and five Lexicon themes.

```sh
node reader_scroll.cjs http://127.0.0.1:19848/reader/
node reader_scroll.cjs http://127.0.0.1:19848/reader/ --webkit
node reader_accessibility.cjs http://127.0.0.1:19848/reader/
node reader_accessibility.cjs http://127.0.0.1:19848/reader/ --webkit --dark
```

### Compare controls with the original site

Run these from `test/` with the packaged sites running on port 19848. For separate servers, append the original Jaspr and reader root URLs. The browser must have access to the same fonts in both builds for accurate width comparisons.

```sh
node button_styles.cjs
node button_styles.cjs --dark
node win95_buttons.cjs
node win95_buttons.cjs --dark
node selection_styles.cjs
node selection_styles.cjs --dark
```

These checks cover the default palette of each Jaspr family. They compare the primary, secondary and outline buttons at rest, on hover, during a press and after cancellation. The checkbox checks cover three sizes, both disabled states and keyboard and pointer activation.

Pass `--touch` to `button_styles.cjs` to compare the three button sizes across all seven themes in portrait and landscape. Minimalism uses 44px controls on coarse pointers without hover, including wide touchscreens. Its tabs sit inside a 52px strip.

The Windows 95 check covers the 600px breakpoint and large touchscreens. Its standard buttons are 30px tall on a wide desktop and 44px tall on narrow windows or coarse pointers.

From `native/`, run `flutter test test/reader_buttons_test.dart test/reader_component_titles_test.dart test/lexicon_inline_test.dart` to compare Flutter with the browser measurements. The tests distinguish visible button bounds from tap targets, check the gaps between wrapped buttons, and measure headings below live examples. For the original text widths, use the optional fonts described in [local font setup](native/fonts/local/README.md).
