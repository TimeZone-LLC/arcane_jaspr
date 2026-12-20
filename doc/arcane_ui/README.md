# Arcane UI preview

Existing Arcane Jaspr 6.1 applications can keep their current imports and renderers. To try shared screens, build a separate project beside the application. The shared library runs on standalone Dart. Its two hosts own the browser document, native window, plugin registrations and platform navigation.

## Start from a checkout

Use Dart 3.13, Flutter 3.47.9 and jaspr_cli 0.23.5. Make the Dart global executable directory available on PATH. From the repository root, run the following commands in a POSIX shell.

```sh
dart pub global activate jaspr_cli 0.23.5
dart pub get --directory=packages/arcane_ui_cli
cli="$PWD/packages/arcane_ui_cli/bin/arcane.dart"
dart "$cli" doctor
dart "$cli" create ../field_notes
cd ../field_notes
dart "$cli" check
dart "$cli" build web
dart "$cli" run web macos --snapshot
```

Replace macos with a device identifier from doctor on other hosts. The generated app uses local framework paths. The check command reads the three manifests and follows resolved production dependencies. It reports a path to any forbidden host library. Resolve each package after a dependency change to refresh its graph. Development dependencies stay outside this check. Keep the checkout available. Jaspr serves on port 19843. Edit app/lib/app.dart, then verify the session counter on both hosts. Use r to reload Flutter, R to restart it or q to exit. Restart the command after plugin changes. The snapshot flag stores the browser session counter in session storage during development. Avoid storing sensitive information in these snapshots.

When two Arcane CLI processes share the same temporary directory, `arcane build web` and `arcane verify-themes` take turns running the static build. Jaspr 0.23.5 uses proxy port 5567 even if the application port changes. Run direct `jaspr build` commands separately. See [release procedures](release.md) for details.

### Generate a project for hosted builds

Use `dart "$cli" create ../field_notes --ci` to generate a new application with a manual GitHub Actions workflow. This option works with `--no-pub`. A checkout build copies the six framework libraries, manifests, license files and fonts into packages/ under the new app. This keeps paths relative to the new project, including on Windows. These copies are snapshots. Changes to the original checkout do not update them automatically. The staged CLI uses hosted dependency constraints and requires the corresponding package versions to be available.

Keep the generated application at the root of its own repository. After moving the app, resolve dependencies in app, web and native again. See the [release guide](release.md) for the six jobs and their signing limits. Creating a project only writes local files.

## Try a shared screen

In the gallery, open Review workspace and choose Edit text. Type a name and press Enter. Choose Workspace names to switch to a preset. The name belongs to the current preview.

Use the following widget at the root of a shared route. Place interactive controls in the body, header, footer or action slot. The background and foreground are decorative. The action slot reserves space above the footer so enlarged text remains reachable.

```dart
import 'package:arcane_ui/arcane_ui.dart';

Widget notesScreen(String name, ValueChanged<String> rename, VoidCallback add) =>
    Screen(
      title: 'Notes',
      child: MutableText(name, onChanged: rename),
      fab: Fab(icon: ArcaneIcon.plus(), label: 'New note', onPressed: add),
      footer: const Text('Changes are local to this device.'),
    );
```

## Move a screen

The inventory counts individual declarations and constructors. The entries marked **native implementation** cover renderer contracts, renderer collections and `JasprAuthService`. For example, you can use a shared button on both hosts even though a custom `ButtonRendererContract` still needs a port. Start with the shared control in [the renderer table](renderers.csv). Move colors and spacing into the theme and use a [platform slot](#extend-an-application) for custom host rendering. For authentication, keep the existing service in the web host and supply [an AuthSource](#account-state-and-guarded-screens) on each host.

1. Start with a copy in the shared app. Keep the original application runnable. Inspect [public symbols](compatibility.csv) and [browser imports](browser.csv). Compare the [constructor parameters](constructors.csv) for removed arguments, newly required arguments, type differences and changed defaults. Positional arguments are numbered from 1. The [renderer list](renderers.csv) maps each shared widget to the branch that handles it in each adapter. A matching name or dispatch branch still needs an interaction review.
2. Resolve the app with `dart pub get`. For conversions that inspect original constructor arguments, the analyzer also needs a resolved Arcane Jaspr dependency in the source project or the framework checkout.
3. Run `dart "$cli" migrate app/lib` to preview the directory together, including parts and re-exports. Use `dart "$cli" migrate app/lib/screen.dart` for a single file. Review the proposed source and diagnostics. Repeat with `--write` to apply a proposal that has passed analysis. The tool checks relative imports in a resolved app. Without an app context the checkout preview uses the shared package and cannot resolve application-specific imports.
4. Remove host dependencies from shared code and run `dart "$cli" check`. Verify the behavior with both adapters. Run the generated web and native tests from their respective package directories.

| Existing surface | Shared approach | Review |
|---|---|---|
| arcane_jaspr.dart and flutter.dart | Import package:arcane_ui/arcane_ui.dart | Keep metadata and raw DOM access in the web host |
| Text.heading, Text.body, Text.truncated, Text.code and TextSpan | Keep named constructors and semantic styles | Literal hexadecimal colorCustom becomes typed ARGB when there is no conflicting style |
| Row, Column, Flex and Flexible | Keep gapSize, spacing and FlexFit. See [flex style precedence](#align-text-and-space-flex-children) | A loose child may shrink. Tight children divide the remaining space by flex |
| Wrap, Container and ArcaneAspectRatio | Keep alignment, run alignment, spacing, reverse, typed Color and logical dimensions | Reversal changes the main axis. A vertical Wrap needs a bounded height. CSS measures intrinsic content while Flutter propagates parent constraints |
| BoxConstraints.tight and BoxConstraints.expand | Pass width and height positionally for tight bounds. Pass either dimension by name to expand | Expand needs a bounded parent on each axis with no specified size |
| Card.elevated, flat, outlined, ghost and interactive | Keep a child or a list of children. Use fillWidth to occupy the bounded parent. The CLI converts literal hex backgrounds to Color and Radius presets to logical pixels | Use either onTap or href. Provide onNavigate for local routes on native hosts. Use isExternal for a new browser tab. Review target, rel, attributes and CSS in the web host |
| Image, Image.network and Image.memory | Pass alt text, dimensions and cover. An explicit width overrides fillWidth | Prefer an absolute HTTPS URL or embedded data for shared images. Site-relative paths work on the web. Native hosts show an unavailable image label for unsupported sources |
| StatCard, StatCardRow and PricingGrid | Keep metric footers, pricing tiers and selection callbacks. Use logical pixels for gap | Rows reduce the column count at compact widths |
| FeatureCard, IconCard and CtaCard | Give each action a destination or callback. Use Color for accentColor and a numeric minimum height for CtaCard | A relative URL needs a callback instead on native. Keep CSS styles and renderer decoration in the web host |
| ArcaneImageCard and ArcaneStructuredCard | Use numeric radii, logical pixel heights and an accessible image description. See [image sizing](#size-an-image-card) | Captions and custom overlay content flow below images so enlarged text stays readable |
| TestimonialCard and RatingStars | Keep author details, rating and badge options. Rebuild with the new value from onRatingChanged | The visual stars round to whole units. The read-only accessible label preserves the exact rating |
| DialogText, DialogEmail and ConfirmText | Keep typed confirmation callbacks and provide an onCancel handler for the surrounding screen | Confirmation phrases match case and whitespace exactly. An empty phrase cannot enable the action |
| DialogDate, DialogDateMulti, DialogDateRange and DialogTime | Supply the draft value when opening. Commit in onConfirm | A partial range disables Done. Multi-date selections use civil dates and return an immutable list |
| ArcaneCheckbox and ArcaneToggleSwitch | Keep primary, success, warning or destructive constructors. Set ariaLabel for an unnamed control. Use labelLeft for a leading switch label | The browser submits group as the name and value or itemValue as the value. Both hosts use the Boolean onChanged callback. A disabled field blocks both controls |
| ArcanePagination | Use simple for Previous, count and Next. The numbered styles support siblingCount, first and last shortcuts, navigation labels and three sizes | The first page is 1. Automatic lists include both endpoints. Pass pageNumbers to choose a different sequence. Set showFirstLast to false to hide separate shortcuts |
| ArcaneCommand | Keep grouped labels, keywords, disabled items, callbacks and search filters | Use onNavigate for local links. Browser target overrides and custom overlay styling stay in the web host |
| ArcaneResizable | Use sidebarLayout, splitView or an explicit list of ResizablePanelData objects | The shared control distributes percentages after reserving space for the dividers |
| ArcaneScrollRail and ArcaneScrollRailLayout | Specify a bounded height and unique scrollPersistenceId. The CLI handles pixel lengths, padding and hex colors | Relative CSS, fixed positioning and browser-specific effects require review |
| ArcaneBox and Container | Use padding and margin presets or a typed BoxDecoration with Border.all, Radius and BoxShadow | Use numeric width constraints and [uniform solid or dashed borders](#center-and-outline-a-box). Check theme color contrast |
| DataTable and DataColumn | Supply stable records, a table label and a rowLabel for each checkbox. Set sortable on a column to offer sorting | Omit selectedItems for local state. Pass selectedItems and onSelectionChanged to preserve selections across pages |
| StaticTable and KeyValueTable | Pass widgets in cells, including KeyValueRow.text for a simple pair. Provide a table label when more than one table is visible | Use stickyHeader and maxHeight for a bounded vertical viewport. On native maxHeight applies to the body |
| ReadingTimeResult, calculateReadingTime and ReadingTimeExtension | The CLI accepts the public Jaspr import or the reading_time.dart import. Use a positive wordsPerMinute value or the default of 200 | Review estimates for links and emphasized phrases. Each visible word now counts. |
| DurationExtension | Keep integer ms and seconds getters | Use Duration for a constant expression. |
| Markdown and ArcaneTableMd | Use the original block syntax for headings, paragraphs, lists, quotes, code and pipe tables | Raw HTML is rendered as text. Inline formatting, embedded media and link resolution are outside this parser |
| Bar, CenterBody and Expander | Supply onBack for the back button and onActionPressed for recovery | Compact bars place the leading and trailing actions on separate rows. An expander retains local disclosure state |
| Tile and CardSection | Use onPressed for selection or a card action | Tile uses sidebar link handling. CardSection uses a separate Open button so interactive children stay independent |
| ArcanePage and ArcaneDirection | Use standalone for a document and set it to false for a nested section. Choose a width policy and a direction | Keep classes and raw attributes in a web slot. Automatic direction uses the native ambient direction and browser text detection |
| Gutter and Positioned.fill | Keep named spacers and explicit inset overrides | A null edge releases that side of the stack |
| ButtonPanel, ButtonGroup and ArcaneToolbar | A responsive panel stacks its actions below 600 logical pixels. Horizontal groups and toolbars wrap | A stretch request on a toolbar centers items within each line. Use a Column to stretch controls to the same width |
| Section and FormHeader | Title and subtitle widgets take precedence over their text alternatives. Use card and showDivider to group content | The trailing control moves below the heading on compact layouts |
| Carpet and RadioCards | Set minItemWidth and gap for auto-fit tiles. Supply a group label and typed options for radio cards | Carpet shrinks to one column on very small screens. RadioCards uses the accessible radio group with up to two columns |
| FancyProgressBar | Supply a fractional value, label and showValue | The shared progress meter clamps the fraction between zero and one |
| ArcaneIcon and ButtonIconPosition | Keep Lucide font factories, sizes, aliases and leading or trailing positions | Supply a semanticLabel on icon-only controls. Use a host slot for custom SVG artwork |
| ArcaneApp and ArcaneWindow | Put ArcaneApp in each adapter entry point. Pass the shared home as child. Wrap home in Theme to choose the preset and brightness | Put metadata, head content and CSS in the web host. ArcaneFieldStyles stays there too |
| ArcanePopover, ArcaneHoverCard and ArcaneTooltip | Use onOpenChange with isOpen for controlled visibility. Leave isOpen unset for local state | Both hosts constrain placement to the viewport. Text hints open on keyboard focus. The original decorative arrow is omitted. Give an icon trigger an accessible name |
| CardCarousel, ArcaneNavigableCarousel and ArcaneHeroCarousel | Supply a list of children. Heights and gaps are logical pixels. Set autoPlayInterval to zero to disable automatic advance | Visible item count shrinks with available width. Keep editable data in the parent because hidden slides can unmount |
| ArcaneInfiniteCarousel and ArcaneCarouselSection | Set animationDuration in seconds for a cycle. Use EdgeInsets and Color for the section | The track scrolls continuously and mounts each card once. Drag in either direction or use the Previous and Next buttons. CSS track classes stay in the web host |
| ArcaneGallery | Give each tile a media aspect ratio. Use a custom mediaChild or an image URL. Choose grid or masonry and enable packing for shortest-column placement | Set draggableTiles for free placement. Choose GalleryDragMode.reorder for list ordering. Use distinct dragId values. Badges and footer actions follow the media. Both adapters support srcset and thumbHash. CSS classes and attributes need host customization |
| ArcaneTopAnnouncementBar and ArcaneInlineHeroBanner | Place the bar in a screen header. Use onCtaClick for shared navigation or ctaHref for a link | Dismissal belongs to the current message. Compact headers scroll with the page |
| Screen, FillScreen and SliverScreen | Use Screen for a generated Bar. An explicit header takes priority. FillScreen accepts header, sidebar, footer and action slots. SliverScreen takes an ordinary shared widget | Compact windows scroll as one column. At wider sizes the sidebar and body scroll independently. Place a vertical flex with Expanded directly in the body so Flutter can bound its height |
| ArcaneNotFoundPage, ArcaneItem and Logo | Pass a local onNavigate callback for native routes. Use standalone false inside an existing main landmark | External links need the open service on native. The browser preserves modified clicks on linked items. Invalid schemes produce no active link |
| IconButton, Fab and DeleteIconButton | Simple legacy icon buttons migrate to Button with the original size and variant. Tooltip and link variants retain IconButton. Resolved Icons factories migrate to ArcaneIcon | Use semanticLabel for icon-only actions. Native relative links need an explicit onPressed callback. Replace browser action descriptors with callbacks |
| PopupMenu, IconButtonMenu, TextButtonMenu and OutlineButtonMenu | Keep the items and use a single trigger. DeleteMenuButton exposes a destructive menu choice | [Choose a trigger](#choose-a-menu-trigger) with a clear name. A missing delete callback disables that choice |
| ArcaneMenubar and ArcaneMegaMenu | Keep openMenuIndex and onMenuChange on the menubar. Use titled sections with an optional informational footer for the mega menu | Menubar wraps at compact widths. Tab moves between triggers. Each opens a separate dropdown with arrow navigation. Mega menu sections form one scrolling list |
| MutableText, OnGesture and OnHover | Update the parent value on save. Cancel discards the draft. Keep the edit button available for keyboard and touch users | Press, secondary press, double press and long press also accept Enter or Space on both hosts. Hover requires a pointer. Multiline editing uses a fixed row count |
| ArcaneOtpInput | Use fourDigit or sixDigit for a single editor. OtpInputProps converts to ArcaneOtpInput.indexed for separate positions | Both modes support paste and preserve leading zeroes. Neither includes digits in static HTML |
| ArcaneRangeSlider | Migrate to ArcaneSlider.range with showValue and onRangeChanged | Keep minValue, maxValue and step. Verify both endpoints |
| Button and ButtonProps | Keep id, href and ButtonType on any variant. Supply onNavigate for local links on native hosts. See [click and form behavior](#preserve-a-button-click-and-its-default-action) | Jaspr renders a real anchor for a valid destination. Flutter uses the registered opener for external URLs. Loading and disabled buttons cannot navigate |
| ArcaneForm | Use ButtonType.submit and ButtonType.reset for custom actions. ArcaneForm can supply onSubmit and onReset | A typed action uses its surrounding form provider when the form omits that handler. Outside shared forms, Jaspr preserves native HTML submission and reset behavior |
| ArcaneFormProvider and ArcaneFormScope | Read errors in the builder. A submit button runs validation before calling onSubmit | Reset restores the current initialValues and clears validation and manual errors. Independently saved provider fields stay unchanged |
| ArcaneField and ArcaneInput | Keep a provider on the owning state or pass asynchronous getter and setter callbacks to an input factory | Keep CSS-only ArcaneFieldStyles in the web host |
| ArcaneStringField, ArcaneBoolField and ArcaneEnumField | Bind a typed provider and give each field a distinct name | Use maxLines for the number of visible text rows. The select stores typed options even when labels repeat |
| ArcaneDateField, ArcaneTimeField and ArcaneColorField | Use DateTime, TimeOfDay and Color providers | Clearing dates and times restores the default. The marker editor accepts six RGB digits and writes opaque colors |
| ArcaneTimePicker | Choose a time with optional seconds and minuteInterval from 1 through 60 | Keep DOM IDs, styles and decoration in the web host. Use a label for accessible identification |
| ArcaneFormField and ArcaneFieldContent | Keep one labelled control per field and put related fields in ArcaneFieldGroup | Pass a numeric labelWidth in logical units. Use FieldOrientation.responsive for narrow containers |
| ArcaneAlert | Use info, success, warning or error with optional actions and dismissal | Keep the message meaningful when read without the icon |
| ArcaneStatusBadge | Keep the status text and choose a named style such as successSolid | Include the state in the label so color is optional |
| TextArea | Keep rows, optional logical minimum and maximum dimensions, and the control ID | Constrain width to the available space. Browser resize handles follow the resize setting. Flutter uses the specified rows and layout constraints |
| Selector | Pass typed values, a labelBuilder and a nullable onChanged callback. Use canUnselect to offer a clear action | The parent accepts changes by passing the updated value. Without onChanged the trigger is disabled |
| ArcaneSelect and ArcaneSelectOption | Use distinct values and labels | Give each field an accessible label and verify disabled choices |
| ArcaneRadio | Pass selected, label, size and color. Update selection in the parent | Use a group for mutual exclusion and keep a readable label on every item |
| Search and SearchResult | Supply results and showDropdown. Omit value for a local draft or supply value with onChanged | Keep the field mounted during filtering. A supplied value without onChanged is read-only |
| ArcaneTabs and ArcaneTabBar | Use ArcaneTabs for local selection, ArcaneTabs.controlled for parent selection or ArcaneTabBar for a standalone bar | Give the list a label. Set the controlled panel to match the selected item |
| ArcaneScrollArea | Set the direction and a finite height, width or both | Use logical dimensions and typed EdgeInsets. Overlay scrollbar visibility follows the host |
| ArcaneVirtualScroll | Supply items, itemBuilder, itemHeight and height | Allow enough row height for enlarged text. Variable-height rows need a different layout |
| ArcaneRadioGroup, ArcaneCombobox and ArcaneCycleButton | Keep typed values. Use externalFilter and onSearch for server filtering | A combobox opens a searchable dialog. Keep the selected item's display label available across searches |
| ArcaneToggleGroup and ArcaneToggleButton | Use ArcaneToggleGroup.multiple for multiple selections or ArcaneToggleGroup.controlled to change modes at runtime | Supply an accessible name and verify the pressed state |
| ArcaneCalendar and ArcaneDatePicker.range | Use DateRange and onRangeChanged for two dates. Return null to clear the selection | The first tap starts a draft. Cancelling leaves the committed range unchanged. Dates compare by calendar day |
| ArcaneSlider and ArcaneSlider.range | Supply bounds, step and a value callback. The range callback receives lower and upper values | The browser renders two labeled inputs. Flutter uses a two-thumb slider |
| ArcaneSkeleton, ArcaneSkeletonCard and ArcaneSkeletonText | Use logical sizes, a fractional widthFactor or the default available width | Keep the shapes decorative. Give the loading operation a single accessible label and turn off animation with animate set to false |
| ArcaneSeparator | Keep vertical, withLabel, withIcon, dashed, subtle and bold constructors. Use a Color for an explicit stroke | Supply height for a vertical rule in an unbounded parent. Keep purely visual dividers decorative |
| ArcaneAvatar and ArcaneAvatarBadge | Keep the circle, rounded or square constructor. Supply a label and initials, plus an optional imageUrl or imageBytes | Use typed Color values for borders, custom status and badge fills. Replace CSS styles and decoration explicitly |
| ArcaneAvatarGroup | Keep the four directional constructors, maxVisible, size and overlap | Size applies to the overflow count. Badged and interactive faces are spaced apart to keep status visible and targets distinct |
| ArcaneKbd, ArcaneKbd.combo and ArcaneKbd.shortcut | Keep one key, a list of keys or a shortcut such as Control + S. Choose raised, flat or outline | These display the shortcut. Bind the keyboard action on the control itself |
| ArcaneSpinner and ArcaneLoadingSpinner | Pass a logical size, optional Color and a label such as Saving draft | Reduced motion keeps a static indicator. The label announces the operation without suggesting a percentage |
| ArcaneChart and ArcaneChartPoint | Use a typed Color to override the theme accent | The largest positive value fills the bar. Negative labels retain their signs with an empty bar |
| ArcaneProgressBar and ArcaneCircularProgress | Pass a fraction or use indeterminate mode | Keep a readable label even when reduced motion stops animation |
| ArcaneDisclosure and ArcaneAccordion | Supply stable IDs for reorderable items | With onOpenChange the caller owns the open value. Set showTreeLines to false to remove the decorative branch and indentation. Groups and accordion rows use plain content |
| ArcaneConfirmDialog and ArcaneAlertDialog | Keep the labels, icon, callback names and destructive flag for confirmations | Mount for one decision or pass isOpen and close in each callback. Cancel, Escape, Back and backdrop dismissal never confirm |
| ArcaneEmptyState | Keep noResults, noData, offline and error constructors with optional recovery actions | Choose compact, centered or card layout and sm, md or lg spacing |
| ArcaneToast and ToastAction | Mount a notification with a message, position, optional title, description, icon, action and onClose | Use a unique id to repeat the same notification. For more than one message, mount a queue in the screen |
| ArcaneSonner, ArcaneToast.container and ToastManager | Create one manager per screen or app. Pass it to the container and use instance methods to send messages | Replace toast, ToastManager.instance and static ArcaneSonner calls. Keep layer and passThrough in a Jaspr slot |
| ArcaneContextMenu | Keep the trigger, items, id and keepOpenOnAction. Supply the same action, checkbox, radio and submenu objects used by ArcaneDropdownMenu | A secondary click opens at the pointer. Use a primary callback or a link on the trigger button. Provide a visible alternative for actions that would otherwise require a gesture |
| ArcaneBreadcrumbs and BreadcrumbItem | Keep the labels, links, icons, size and separator. Pass onNavigate for local routes | The final item identifies the current page. Only parent items can navigate |
| ArcaneSidebar and ArcaneSidebarItem | Use a named sidebar with grouped items, a selected destination and onNavigate for local routes | Preserve a useful icon and label when collapsed. A disabled item cannot navigate |
| ArcaneNavDropdown and ArcaneDropdownItem | Pass a numeric width in logical pixels and ordinary content widgets | The migrator converts literal pixel widths. Review percentages and relative lengths manually |
| ArcaneToc and TocEntry | Supply nested entries or use ArcaneToc.custom | Use onNavigate for app routing and activeId for selection. Keep CSS classPrefix on the web |
| ArcaneDropdownMenu | Keep the trigger, alignment, width, fullWidth and keepOpenOnAction. Use MenuItemSubmenu, MenuItemLabel and MenuItemSeparator to organize choices | MenuItemAction accepts href for navigation. Use onNavigate for local routes on native hosts. An explicit onSelect takes precedence. Keep browser interaction objects in the host |
| ArcaneActionSheet, ArcaneDialog and ArcaneDrawer | Keep visibility in shared state | Test Escape, native Back, keyboard traversal and focus return |
| arcane_jaspr_minimalism.dart | Migrate MinimalismDatum, MinimalismOrbit, MinimalismReveal, MinimalismText and MinimalismTextMotion | Keep MinimalismStylesheet and custom CSS classes in Jaspr. Use ArcaneTheme.minimalism for shared colors and spacing. |
| arcane_jaspr_ascii.dart | Migrate the import and keep supported AsciiField, AsciiArt, AsciiImage, AsciiSignal and AsciiFrame calls | Use an AsciiFieldController for capture and AsciiMotionScope for motion preferences. Keep browser stylesheets and event listeners in the host |
| CSS expressions, custom HTML, native plugins | Use a typed slot or service | Supply an accessible fallback for each unsupported host |

The migration tool recognizes hexadecimal CSS colors in Text and TextSpan colorCustom, charts, progress indicators, avatar borders, status dots, badges and separators. It moves a trailing CSS alpha channel to the front of the ARGB value. It converts literal pixel sizes for radio gaps, loading spinners and circular progress dimensions to logical units. For resolved scroll areas it also converts pixel dimensions, hexadecimal track and thumb colors and one to four pixel padding values in CSS order. For example, `8px 12px` becomes eight logical units above and below and twelve on each side. Expressions, relative lengths, conflicting text styles and browser attributes require review. The tool leaves the file unchanged when the proposed code has analysis errors.

The [showcase](../../showcase/arcane_ui/app/lib/app.dart) demonstrates guarded async updates, persistent task ordering and project validation. Use a stable ValueKey when moving rows. Supply list height and item extent for virtualization. Prefer responsive grid policies for server HTML. A layout builder can re-evaluate after hydration, so keep editable controls in the same keyed subtree as the width changes.

### Migrate component aliases

Resolve the original Jaspr dependency before running the migration. The CLI checks the library that declares each alias. It updates type annotations, typed collections, constructor calls and constructor references such as `AToast.new`. Prefixed imports keep their prefix. A hidden alias does not hide its replacement.

| Jaspr alias | Shared class |
|---|---|
| AInlineHeroBanner | ArcaneInlineHeroBanner |
| ATopAnnouncementBar | ArcaneTopAnnouncementBar |
| AToast | ArcaneToast |
| ResizablePanel | ResizablePanelData |
| SelectInput | ArcaneSelect |

The CLI checks renamed renderer inputs, enums and component aliases against the actual exports of `arcane_ui`. A local type can accept the same arguments and still run different code. If your file declares `CommandItem`, for example, prefix the Jaspr import with `as ui` and use `ui.CommandItemProps`. The CLI can then resolve `ui.CommandItem` without changing the local class. A failed check leaves the file unchanged. When a renderer input and its widget occur together in a show or hide list, the CLI keeps a single shared name.

Keep browser-specific styles and decoration in the host. Replace `AToast.container()` with a screen-owned `ToastManager` and `ArcaneSonner` for shared notifications.

### Provide a theme to a subtree

Use `ArcaneThemeProvider` when the screen owns the user’s appearance settings. The provider resolves the palette and motion preferences once for its descendants. Use `Theme(data: tokens, child: screen)` when the application already resolved the tokens.

```dart
import 'package:arcane_ui/arcane_ui.dart';

Widget reviewScreen(BuildContext context, ThemeMode mode) {
  final system = context.systemAppearance;
  return ArcaneThemeProvider(
    theme: ArcaneTheme.shadcn,
    brightness: mode.resolve(system.brightness),
    highContrast: system.highContrast,
    reduceMotion: system.reduceMotion,
    child: Builder(
      builder: (context) => Text(
        '${context.theme.name} in ${context.brightnessClass} mode',
      ),
    ),
  );
}
```

Call this helper during a widget build. Reading `context.systemAppearance` subscribes the widget to the host’s brightness, contrast and reduced motion settings. Flutter reads MediaQuery. Jaspr uses a light, standard-contrast first frame on both the server and the client, then observes browser preferences. Increased contrast or forced colors requests the high-contrast palette. Listeners detach when the application closes.

In the showcase, Dark mode and High contrast override their respective preferences independently. Select Use system appearance to clear both overrides. A system request for reduced motion still applies if the app’s own motion preference allows animation. The provider defaults to dark, as in Jaspr. Pass `highContrast` or `reduceMotion` to override the palette or disable motion. A descendant can read `context.theme` for the effective tokens and `context.brightness` for the requested mode. High contrast can substitute a dark palette even when the user selected light. With a plain Theme, the brightness follows the surface. Outside a theme, the brightness extension falls back to dark and the default token set is ShadCN.

When the original packages are available to the analyzer, the CLI converts a direct stylesheet construction in an ArcaneThemeProvider. It retains brightness, child and key. The shared presets reproduce the design family. Check custom colors and typography on each target.

| Original stylesheet | Shared theme |
|---|---|
| ShadcnStylesheet() | ArcaneTheme.shadcn |
| AsciiStylesheet() | ArcaneTheme.ascii |
| MinimalismStylesheet() | ArcaneTheme.minimalism |
| NeonStylesheet() | ArcaneTheme.neon |
| NeubrutalismStylesheet() | ArcaneTheme.neubrutalism |
| NeubrutalismStylesheet(variant: NeubrutalismVariant.neuComic) | ArcaneTheme.neuComic |
| Win95Stylesheet() | ArcaneTheme.win95 |

For a named palette, pass `ShadcnTheme.midnight.resolve()` to the provider's `theme` argument. Win95Theme and NeonTheme offer the same method. Use `NeubrutalismTheme.yellow.resolve(variant: NeubrutalismVariant.neuComic)` for a comic layout with a yellow accent. Resolution combines the selected light and dark colors with the shared family’s layout. Review custom stylesheet options manually before replacing a configured provider.

For a knowledge base, select `ArcaneTheme.knowledgeBase` manually. The CLI stops before writing if a provider uses a computed stylesheet or custom options that need review. Leave stylesheet objects, layout renderers, component renderers and CSS such as `arcaneSidebarComponentStyles` in the Jaspr host. The original web exports remain available there.

`NullableIndexedWidgetBuilder` can still return null to signal that no item exists. For a counted `ListView.builder`, supply a known item count and return a widget for every index in range. Load the next page into state before increasing the count. Do not force a nullable builder result to be non-null.

### Align text and space flex children

Use `CrossAxisAlignment.baseline` to line up the first lines of text at different sizes. The Flutter adapter uses the alphabetic baseline. A vertical flex layout falls back to the start edge in the current reading direction. Reversing a row or column changes visual placement while preserving source order and the text direction of each child.

```dart
const amount = Row(
  style: ArcaneStyleData(
    alignItems: AlignItems.baseline,
    justifyContent: JustifyContent.flexEnd,
    columnGap: Gap.sm,
  ),
  children: [
    Text('Total', style: TextStyle(fontSize: 14)),
    Text('42', style: TextStyle(fontSize: 28)),
  ],
);
```

`Row`, `Column` and `Flex` accept the [shared flex properties](../../packages/arcane_ui/lib/src/flex_style.dart) of ArcaneStyleData. To predict the result, resolve the fields in this order.

1. A style's flexDirection overrides the widget direction. Use rowReverse or columnReverse to reverse the main axis.
2. Style mainAxisAlignment and crossAxisAlignment override the corresponding widget properties. If supplied, justifyContent and alignItems take precedence over both.
3. Horizontal layouts use columnGap and vertical layouts use rowGap. Omitted values fall back to the style gap, then gapSize, then spacing. Gap.none explicitly removes the space.

Use copyWith to replace a field or merge to overlay the non-null fields of another style. The spaced, spacedXs, spacedSm, spacedLg and spacedXl presets supply a gap. The CLI migrates supported styles and direct layout imports. If the proposal contains unsupported fields such as gapCustom, migration leaves the source file in place. See the argument guide below for alternatives.

### Check enum members before migrating

Use [enums.csv](enums.csv) alongside the [constructor comparison](constructors.csv). From packages/arcane_ui_cli, run `dart run bin/arcane.dart inventory` to regenerate the tables. Add `--check` to verify them without writing. CI uses the same check.

The enum table records each original declaration, its shared name, both member lists in declaration order, missing and added members, and members whose index changed. A blank shared name indicates that the inventory found no corresponding enum. A match covers member names and order only. Compare rendering, defaults and accessibility separately. SheetPosition adds physical left and right edges. Include them in exhaustive switches. Start and end follow the reading direction.

Store enum preferences by name. If you used indices from the earlier shared preview, read them with the earlier declaration order before upgrading. The original Jaspr order is now used for Background, MarginPreset, BorderPreset and Easing.

### Carry colors and spacing into a shared screen

Read `Spacing.md.value` for logical pixels or `Spacing.md.insets` for padding. Use `MinWidth.touchTarget.pixels` for a minimum size. Pass the parent width to `MaxWidth.full.resolve` and the viewport height to `MaxHeight.modal.resolve`. A named color such as `Colors.red500` stays fixed. Resolve semantic colors, borders, elevation and transitions against the current theme during the build.

```dart
Widget notice(BuildContext context, Widget child) {
  final theme = context.theme;
  return ArcaneDecoration(
    color: ArcaneColor.card.resolve(theme),
    border: BorderWidth.thin.resolve(theme),
    padding: Spacing.md.insets,
    elevation: Elevation.sm,
  ).wrap(theme, child: child);
}
```

The CLI converts hexadecimal decoration colors, positive pixel borders such as `2px dashed #abc` or `1px solid #112233`, and one to four pixel lengths in `paddingCustom`. Choose one padding source before migration. Use `wrap` to retain the padding, or `resolve(theme)` for just the BoxDecoration. Keep computed CSS, generated class names, stylesheet animations and APNG palette handling in the web host. The inventory marks those original APIs as web-specific even when a shared widget can express the same layout.

Some entries in [compatibility.csv](compatibility.csv) describe manual choices. Select a ButtonVariant or badge constructor for StyleVariant. Match ObjectFit to BoxFit by name. Theme a TextInput for TextInputVariant and choose an ArcaneSelectDialog or a host popover when SelectDropdownDirection matters. Use a screen-owned ToastManager for the global toast accessor. A name match only confirms that both packages export the name.

### Center and outline a box

```dart
const notice = ArcaneBox(
  width: 240,
  padding: PaddingPreset.md,
  margin: MarginPreset.centerBottomLg,
  background: Background.card,
  border: BorderPreset.dashedStandard,
  borderRadius: Radius.md,
  child: Text('Drop a file here'),
);
```

Use autoX for horizontal centering, autoY for vertical centering or auto for both. Provide a bounded parent and a smaller child on the selected axes. The centerBottom presets center horizontally and keep their fixed bottom space. In a row or column, automatic edges share spare main-axis space after fixed children and gaps. Avoid combining them with flexible siblings when migrating a layout that depends on exact free-space distribution.

The border follows one continuous outline. Choose dashedSubtle for the input border role or dashedStandard for the regular border. A custom BoxDecoration can use `Border.all(color: Color(0xff667788), dashed: true)`. The CLI converts literal solid and dashed styles and leaves other border styles for manual review.

Background presets resolve through the current theme on both hosts. Generated palettes supply dedicated colors for hover, popovers, input, status containers, navigation and code. Compact palettes reuse surface colors and tinted fills. Brand colors use the original fallback shades. The shared renderer does not read application CSS variables. Check text contrast against the surface beneath translucent fills.

### Review removed arguments

Find the constructor in [constructors.csv](constructors.csv) first. A removed name can indicate a rename, a different constructor or behavior that belongs in the host. The table groups argument names by how to handle them. Use a migration preview before editing an application.

| Argument names | Migration guidance |
|---|---|
| `stylesheet` | Select a [shared theme](#provide-a-theme-to-a-subtree) and keep custom CSS in the web host. |
| `styles`, `decoration`, `style`, `cssStyle` | Move reusable choices into typed theme tokens and layout properties. Keep literal CSS and renderer decorations in the web host. Check border style separately when replacing Border. |
| `attributes`, `classes`, `className`, `classPrefix`, `element`, `tag` | Keep custom markup and selectors in the web host. Use a shared semantic role or an explicit control ID where available. |
| `widthCustom`, `heightCustom`, `overflow`, `inset` | Use logical dimensions for boxes. For Positioned, express fixed insets with the individual edges. Check clipping and scrolling in the parent. |
| `colorCustom` | For Text and TextSpan, the CLI converts supported literal hex colors. Resolve CSS variables in the host. |
| `action`, `onChangeAction`, `onChangedAction`, `onSelectAction`, `onSubmitAction` | The CLI converts a direct supported navigation action on a button to href. [Choose the matching callback](#preserve-a-button-click-and-its-default-action) for other interactions. Keep DOM effects in the browser host. |
| `group`, `triggerId`, `dropdownDirection`, `maxDropdownHeight`, `closeOnSelect` | Keep DOM grouping, trigger placement and popover geometry in the web host. For the shared selection dialog, update the open state in the parent after a selection. |
| `target`, `rel`, `hrefTarget` | Handle window targets and link relationships in the browser. Test modified clicks before moving navigation into a shared callback. |
| `serverApiUrl`, `idToken` | Keep server settings and credentials in the authentication host. Supply an AuthSource and a profile to shared code. |
| `fieldName`, `formId`, `variant` | For TextInput, wire the name, value and callbacks to the form provider. Review the renderer’s visual variant against the shared theme. |
| `layer` | Keep a custom notification stacking layer in the web host. |
| `displayMonth`, `isDisabled`, `calendarProps` | The CLI maps these to month, disabledDates and calendar on controlled calendars and date pickers. |
| `gap`, `mainAxisAlignment`, `wrapAlignment` | The CLI maps row and column gaps to spacing. For FlowProps, check alignment and runAlignment after conversion to Wrap.gaps. |
| `content` | DialogProps content becomes children. Check keyboard order after replacing the renderer wrapper. |
| `keyText`, `keys`, `separator` | Use ArcaneKbd for one key or ArcaneKbd.combo for a list and separator. |
| `onChange`, `searchKeywords` | For NativeSelectProps the callback becomes onChanged. For SelectOptionProps, search terms become keywords. |
| `instanceId` | Give the scroll widget a stable key for identity. Keep references to a specific DOM element in the host. |
| `display`, `displayCustom`, `visibility`, `flexWrap`, `alignSelf` | Use conditional children for visibility, Wrap for multiple runs and Align for an individual child. Keep browser display rules in the web host. |
| `position`, `top`, `right`, `bottom`, `left`, `zIndex`, `zIndexCustom` | Place a Positioned child in a Stack. Later children paint above earlier children. |
| `overflowX`, `overflowY`, `overflowCustom` | Choose the scrolling axis on a scroll view. Clip content in the host when exact CSS overflow behavior matters. |
| `width`, `height`, `minWidth`, `maxWidth`, `maxWidthCustom`, `minHeight`, `maxHeight`, `boxSizing` | Use SizedBox or a constrained Container. Include padding when calculating the available content size. |
| `flexGrow`, `flexShrink`, `flexBasis`, `flex`, `flexCustom` | Use Expanded for a tight share or Flexible for a loose share. Review basis and shrink separately when content has a minimum size. |
| `gridColumns`, `gridColumnsCustom`, `gridRows`, `gridRowsCustom`, `gridAutoFlow`, `placeItems`, `placeContent` | Use the responsive grid and layout builders. Check tile order and align individual tiles explicitly. |
| `padding`, `paddingCustom`, `paddingStringCustom`, `paddingTop`, `paddingRight`, `paddingBottom`, `paddingLeft`, `margin`, `marginCustom`, `marginStringCustom`, `gapCustom` | Use EdgeInsets for inner padding, an outer Padding for margins and a typed Gap or numeric spacing for flex children. |
| `background`, `backgroundCustom`, `backgroundClip`, `border`, `borderCustom`, `borderRadius`, `borderWidth`, `borderCollapse`, `shadow` | Use a themed surface and uniform border. Keep clipping, table border collapse and custom effects in the host. |
| `outline`, `outlineCustom`, `outlineOffset` | Preserve a complete visible focus ring for every keyboard action. Verify the host focus treatment after migration. |
| `textColor`, `textColorCustom`, `fontSize`, `fontSizeCustom`, `fontWeight`, `fontWeightCustom`, `fontFamily`, `fontStyle`, `lineHeight`, `letterSpacing`, `letterSpacingCustom` | Apply shared TextStyle properties to the text. Test inherited colors, loaded fonts and larger text sizes. |
| `textAlign`, `textAlignCustom`, `textDecoration`, `textTransform`, `textTransformCustom`, `whiteSpace`, `wordBreak`, `textOverflow` | Use the alignment, decoration and wrapping options on Text. Verify truncation in narrow layouts. |
| `transition`, `transitionCustom`, `easing`, `animation`, `animationDelay`, `opacity`, `opacityCustom` | Use the motion duration and reduced motion preference from the theme. Keep custom animation timing in the host. |
| `cursor`, `cursorCustom`, `pointerEvents`, `userSelect` | Use an interactive control with an enabled state and selectable text where appropriate. Keep pointer styling in the host. |
| `transform`, `transformCustom`, `transformOrigin`, `transformOriginCustom` | Use layout widgets for placement. Keep exact transforms and their origins in the host. |
| `objectFit`, `objectFitCustom`, `objectPosition` | Choose a BoxFit on ArcaneImageCard for centered images. Keep custom focal points in the host. |
| `#1` | The positional argument belongs to the ButtonType enum declaration. Select a named value in application code. |

### Review changed argument types

Use the shared signature in [constructors.csv](constructors.csv) to check the exact type and nullability. The same name can occur on unrelated controls. These groups cover 133 distinct names and positional slots. A matching type alone cannot verify callback timing, layout or keyboard behavior.

| Argument names | Migration guidance |
|---|---|
| `child`, `children`, `customContent`, `customTitle`, `content`, `summary`, `title`, `subtitle`, `titleTrailing`, `descriptionWidget`, `mediaChild`, `placeholder` | Build shared widgets for content slots. Use Text for plain strings in widget positions. Keep optional text parameters as strings when the signature calls for them. |
| `header`, `footer`, `barHeader`, `barFooter`, `body`, `leading`, `trailing`, `prefix`, `suffix`, `field`, `loadingIndicator`, `customSeparator` | Check whether each slot takes one widget or a list. Preserve reading order, labels and loading fallbacks. |
| `background`, `foreground`, `fab`, `floatingAction`, `navigation`, `overlay`, `rail`, `secondary`, `sidebar`, `sliver`, `top`, `bottom`, `carousel` | Compose these screen and panel slots from shared widgets. In a split view, top and bottom are child widgets. Test resizing and scrolling. |
| `trigger`, `action`, `actions`, `secondaryAction` | Supply the expected widget or list and wire its callback. Verify focus returns to the trigger on dismissal. |
| `builder`, `itemBuilder` | Return a shared widget from the supplied context. Keep generic types and argument order, including the item and index for virtual lists. |
| `cards`, `columns`, `filteredOptions`, `groups`, `items`, `menus`, `options`, `points`, `rows`, `tabs`, `toasts` | Convert nested records and explicit list types as well as their parents. Preserve disabled entries, stable identifiers, filtering and ordering. |
| `pageNumbers` | ArcanePagination accepts a nullable list. Omit it for automatic numbering or pass an empty list to hide all numbers. For example, `pageNumbers: const [2, null, 4, 8]` displays 2, an ellipsis, 4 and 8 in that order. Only valid pages other than the current one can trigger onPageChange. |
| `searchQuery`, `filteredItems`, `onSelectItem` | CommandProps becomes ArcaneCommand.controlled. The query and the empty-state list can be omitted. The callback now receives a shared CommandItem. Keep the parent responsible for invoking the item and closing the palette once. |
| `onItemClick`, `onRangeSelect`, `rangeValue`, `selectedRange` | Breadcrumb callbacks receive the item and index. Date controls use shared date ranges. Exercise a reversed selection and clearing. |
| `id`, `label`, `icon` | Check nullability and accessibility. Give a meaningful icon a spoken name and keep field IDs unique when several controls share a label. |
| `mode`, `position`, `separator`, `type`, `variant`, `crossAxisAlignment` | Choose the corresponding shared enum. Review calendar selection, toast placement, breadcrumb separators, toggle modes, pagination and wrap alignment. |
| `value` | DirectionProps uses ArcaneDirectionValue. A KeyValueRow takes a widget in its value slot. |
| `style` | Use the shared TextStyle in RichText and TextSpan. Check inherited properties and text scaling. |
| `accentColor`, `backgroundColor`, `borderColor`, `color`, `contentBackground`, `defaultAccentColor`, `fillColor`, `indicatorColor`, `labelColor`, `valueColor`, `railBackground`, `statusColor`, `thumbColor`, `trackColor` | Check for Color, a semantic token or a widget in the destination signature. Convert literal CSS alpha to ARGB and check contrast under both appearances. |
| `border` | Supply a Border to ArcaneDecoration. For a uniform edge use Border.all with a color, logical width and optional dashed flag. |
| `borderRadius`, `gap`, `headerHeight`, `height`, `labelWidth`, `lineHeight`, `maxHeight`, `maxWidth`, `minHeight`, `minWidth`, `padding`, `railWidth`, `scrollbarSize`, `size`, `strokeWidth`, `topOffset`, `bottomOffset`, `width` | Resolve lengths against the available space. Use EdgeInsets where required. Distinguish size presets from numeric dimensions and test a constrained viewport. |
| `iconColor`, `textColor`, `includedColor`, `excludedColor` | Use a shared Color or omit the override to follow the theme. |
| `iconSize`, `listGap`, `itemGap` | Give the icon a positive logical size. Use nonnegative spacing between items and between the marker and its text. |
| `minCardWidth`, `heightPreLock`, `heightPostLock`, `widthPreLock`, `widthPostLock` | Supply positive logical dimensions. Test both sizes and verify that the full description remains reachable with enlarged text. |
| `counter`, `counters` | Use a single ArcaneSlotCounter in a card or a list of counters in a row. Keep fixed measurements separate from simulated samples. |
| `justifyContent` | Choose a WrapAlignment. Start and end follow the reading direction. |
| `alignItems` | Choose start, end, center or stretch from CrossAxisAlignment. Start and end follow the reading direction. |
| `fontSize`, `heightLg`, `heightMd`, `heightSm`, `labelGap`, `paddingX` | Supply numeric logical dimensions in ControlConfig and checklist text. Test enlarged text. |
| `fast`, `base`, `slow`, `slower` | Use MotionTiming with a Duration. Check that delays, curves and reduced motion retain the intended behavior. |
| `#1` | Field child constructors take widgets. Key labels and key lists must be non-null. Icon takes a glyph string. RadiusConfig.uniform takes a number. |

### Review newly required arguments

Use the [constructor comparison](constructors.csv) to check the arguments your call needs. The first table covers calls made by applications. The second lists sealed types and enums whose constructors are internal to the library. Select a named enum value directly.

| Original constructors | What to supply |
|---|---|
| `ArcaneThemeProvider` | Supply the preset or a custom ArcaneTheme as `theme`. The original dark default still applies. |
| `ArcaneAuthProvider` | Inject a host-owned `AuthSource` as `source`. Expose the current state and its updates. Keep credentials and server configuration in the host. |
| `ArcaneSonner` | Pass a stable `ToastManager` as `manager`. Keep it in the owning screen or app across rebuilds. |
| `CalendarProps` | The CLI transfers the required `displayMonth` to `month` on `ArcaneCalendar.controlled`. Update it in the parent when the user navigates. |
| `Icon` | The text constructor needs a label, as in `Icon('✓', label: 'Approved')`. The CLI moves an existing icon factory to [Icon.catalogue](#icons-and-buttons) and keeps its optional label. |
| `KbdProps` | The CLI moves `keyText` to the first positional argument of `ArcaneKbd`. For a combination, pass the keys to `ArcaneKbd.combo`. Resolve ambiguous or empty inputs before conversion. |
| `ProgressProps` | Pass a numeric `value` when constructing the shared widget directly. The CLI writes zero when the original call used the default. |

| Declarations without direct application calls | What to check |
|---|---|
| `ArcaneGlyph`, `BuildContext` | The original types are sealed. Use the catalogue to construct glyphs and take the context supplied by the framework in `build`. |
| `AlignItems`, `FlexDirection`, `JustifyContent` | Use a named enum value. Its constructor supplies the internal alignment or direction and CSS spelling. |
| `BorderWidth`, `MinWidth`, `Opacity`, `Spacing` | Select a named preset. Its constructor stores the numeric width, opacity or spacing used by the host. |
| `ArcanePageWidth`, `DrawerSize`, `Gap`, `MarginPreset`, `PaddingPreset`, `Radius`, `ScrollRailSize`, `SheetSize` | Compare the selected enum values at narrow and wide widths. Their internal dimensions can affect wrapping, scrolling and panel size. |
| `AvatarSize`, `CycleButtonSize`, `FontSize`, `IconSize`, `LetterSpacing`, `LineHeight`, `PaginationSize`, `SlotCounterColor`, `SlotCounterSize` | Check the selected enum values at enlarged text sizes and in light and dark themes. Review renamed or missing members separately. |

### Review differences in default arguments

The [constructor comparison](constructors.csv) flags 68 signatures with a change in how a default is written or supplied. Some differences affect layout or state. Others come from type inference or a formerly required argument becoming optional. Check removed arguments and type changes separately.

| Original constructors | What to check during migration |
|---|---|
| `ArcaneChart`, `ChartProps` | The original CSS default `var(--primary)` becomes an omitted or null color. The host uses the theme accent. Set a typed Color for a fixed bar color and check contrast in light and dark themes. |
| `ArcaneCarouselSection` | A new shared section uses the theme surface and 24 logical pixels on every side. For migrated sections, the CLI converts the old outer padding of 4rem to 64 logical pixels vertically and zero horizontally. It also preserves the trailing horizontal zero for a single pixel length. Check the result if the original root font size differed from 16 pixels. Review differences between the old card color and the current theme surface. |
| `ArcaneCircularProgress`, `CircularProgressProps`, `Icon` | A circular meter defaults to 64 logical pixels with a 6 pixel stroke. Compare it with the old renderer. An omitted catalogue icon size stays at medium (20 logical pixels). A text glyph inherits the font size. |
| `BoxConstraints`, `ArcaneSheet`, `ArcaneSheet.top`, `ArcaneSheet.bottom`, `ArcaneSheet.end`, `SheetProps` | An unspecified maximum becomes infinity and the shared box minimum is zero. Use finite caps where needed and check the result inside a scroll view. The CLI preserves the right edge for SheetProps. A new ArcaneSheet opens from the bottom. |
| `ColumnProps`, `FlowProps`, `RowProps` | The shared lists of children can be omitted. The CLI writes `CrossAxisAlignment.stretch` for a column and a gap of 8 for a flow when absent. New Column and Wrap.gaps instances otherwise use centered children and zero gap respectively. |
| `MinimalismOrbit` | Omitting children draws four decorative points as before. Pass shared widgets in place of Jaspr components for interactive content. |
| `PaginationProps`, `ProgressProps` | The CLI keeps the old ASCII arrows and the empty page list when PaginationProps omits it. It supplies zero for an omitted progress value. New pagination uses arrow glyphs. Pass a value when creating a shared progress bar directly. |
| `CommandProps` | Keep isOpen explicit. Omitting searchQuery lets the input keep its draft across updates. The CLI inserts `filteredItems: const []` when the original omits it. This preserves the empty message alongside suggested commands. When writing a new shared palette, omit filteredItems to derive the message from the visible groups. |
| `TimePickerProps` | Keep the explicit values already supplied by callers. A new controlled time picker defaults to enabled, clearable, medium size, 12-hour display, one-minute intervals and AM. |
| `DisclosureProps` | The renderer defaults to a plain child. The CLI adds showTreeLines: false when the argument is omitted. All four public ArcaneDisclosure constructors show the branch by default. |
| `ArcaneDisclosureGroup`, `DisclosureGroupProps`, `ArcaneRadioGroup`, `RadioGroupProps`, `ArcaneInfiniteCarousel` | Half a rem becomes 8 logical pixels for disclosure and radio groups. The carousel gap becomes 24. Check the result with the original root font size and with enlarged text. |
| `ArcaneScrollRail`, `ArcaneScrollRail.left`, `ArcaneScrollRail.right`, `ScrollRailProps`, `ArcaneScrollRailLayout`, `ScrollRailLayoutProps` | Rail offsets and header height start at zero. The original 1rem padding becomes 16 logical pixels. Supply the actual header height when the rail must clear a fixed header. |
| `ArcaneHeroCarousel`, `CtaCard`, `CTACardProps`, `ArcaneScrollArea`, `ScrollAreaProps` | The hero and call-to-action heights are 400 and 420 logical pixels respectively. The scrollbar size is 8. The scroll area still requests a thin vertical scrollbar on hover. Check touch access separately. |
| `ControlConfig`, `FontConfig`, `MotionConfig` | Control heights are 32, 40 and 48. Padding, font size and label gap assume a 16 pixel root. Font names omit CSS quoting. Bundle the corresponding fonts. Explicit motion settings keep ease at 100, 150, 200 and 300 milliseconds. |
| `BreadcrumbsProps`, `ButtonProps`, `CalendarProps`, `DatePickerProps`, `DirectionProps`, `EmptyStateProps`, `OtpInputProps`, `ToggleGroupProps` | The enum names or spellings changed. Compare the chevron, medium sizes, single selection, left-to-right direction, centered empty state and default toggle variant in the target theme. |
| `ArcaneFieldLabel`, `ArcaneFieldLabel.child`, `ArcaneGalleryTile`, `Collection`, `Column`, `DialogDateMulti`, `Flex`, `PricingCard`, `PricingCard.compact`, `Row`, `Search`, `Stack`, `Wrap` | The shared constructors infer the type of the empty constant list. No initial items need to be added. |
| `FlexiCardsProps`, `FlexiCardsSimpleProps` | A 1.5rem gap becomes 24 logical pixels. The full layout starts with a minimum width of 200 logical pixels. The flex weights remain 1 and 2. Check spacing if your original root font size differs from 16 pixels. |
| `SlotCounterCardProps`, `SlotCounterRowProps` | Default card padding and row spacing become 16 and 32 logical pixels. Compare them with the original 1rem and 2rem when using a custom root font size. The row still centers and wraps by default. |
| `PricingTier`, `SlotCounterProps.currency`, `ToastData` | The currency still starts as a dollar sign. The CLI makes the original bottom-right toast position explicit. New messages without an explicit position follow the queue. Check both cases with the keyboard open. |

### Estimate reading time

Use `article.readingTime.text` for a short label or `article.readingTimeWithSpeed(180)` for a different reading speed. Estimates round up to a whole minute with a minimum of one. A nonpositive speed raises ArgumentError. Whitespace separates words, so languages written without spaces need their own estimator.

The helper skips front matter, code, images and HTML tags. It counts the visible words in Markdown links and emphasized phrases. The original helper collapsed each phrase to a single token. A link labeled “Review the notes” now contributes three words. This change can increase older estimates around a minute boundary.

### Preserve a button click and its default action

A Jaspr button can log a click and still submit a form or follow a link. The CLI sets `preserveDefaultAction: true` when migrating an explicit `onPressed` alongside a link or button type. This also applies to links on IconButton and Fab. With the default setting of false, an explicit handler takes over the press.

```dart
Button.primary(
  label: 'Save',
  type: ButtonType.submit,
  onPressed: recordAttempt,
  preserveDefaultAction: true,
)
```

The callback starts first. A shared form then validates and submits. Put the actual save in the form's onSubmit. Do not submit again from recordAttempt. The button does not wait for asynchronous work in a void callback. If submission depends on an asynchronous check, keep the default setting and have the callback own the operation.

For links, provide `onNavigate` to route a local URI in Flutter. In Jaspr, ordinary local clicks can use the same handler. Modified clicks stay with the browser. External links use the registered platform opener in Flutter. For example, the CLI turns a direct `action: ArcaneInteraction.navigate('/notes')` into `href: '/notes'` when it can resolve the original library. Connect it to the app's router before shipping on native platforms.

```dart
Button.link(
  label: 'Open notes',
  href: '/notes',
  onNavigate: openRoute,
  onPressed: recordVisit,
  preserveDefaultAction: true,
)
```

The CLI leaves the file untouched if an interaction needs manual work. Examples include composed actions, computed destinations, opening a new window, or mixing a navigation action with another destination or form type. Preserve the order of the original operations and check existing callbacks before adding any new ones.

| Original behavior | Shared handler |
|---|---|
| Update an input or choose a value | Use onChanged and keep the selected value in the owner. |
| Submit an input on Enter | Use onSubmitted and pass the current input to the form. Keep DOM form IDs in the web host. |
| Select a menu entry | Use onSelect. A checkbox or radio menu entry uses onChanged. |
| Select multiple toggles | Use onMultiChanged and retain the full set. |
| Adjust a range | Use onRangeChanged and preserve both endpoints. |
| Submit or reset a specific form | Use ButtonType.submit or ButtonType.reset only inside the intended form. Otherwise call the target form's handler explicitly. |

### Keep browser output in the web host

The inventory marks the HTML attribute helpers, ArcaneInteraction action encodings, ArcaneScripts, CSS token strings and the Jaspr runApp entry point as web-specific. Replace generated attributes with typed callbacks on shared controls. Use theme colors, logical dimensions and motion settings for shared presentation. Keep any script or stylesheet required by an existing Jaspr page in that host. IconSize has a pixels field, so expressions such as `IconSize.sm.pixels` work directly. Remove explicit imports of IconSizeExtension when migrating a selective import.

### Offer actions for a record

In Queue preview, activating Review #1 opens that record. A right-click, a native long press, the menu key or Shift + F10 opens its actions. Choose Find related records to filter the list. Escape closes the menu and returns keyboard focus to the trigger.

```dart
ArcaneContextMenu(
  trigger: Button.ghost(
    label: 'Review #$number',
    onPressed: () => chooseRecord(number),
  ),
  items: [
    MenuItemAction(
      label: 'Find related records',
      onSelect: () => filterRecords('$number'),
    ),
  ],
)
```

Use a passive button without an onPressed callback when a regular click should also open the menu. A non-button trigger keeps its content. Within a native context trigger, the menu takes precedence over text selection. Keep text that people need to copy outside the trigger. On the web, long press depends on the browser dispatching a contextmenu event. The gallery also exposes record search as a separate control.

### Preview a loading state

Open Queue preview in the gallery and toggle Preview loading state. The placeholder card displays an avatar, two title lines and two body lines. Toggle it off to return to the reviews. The shapes are hidden from assistive technology. For actual network requests, announce what is loading once with the surrounding status control.

The migration tool converts a literal skeleton width such as `'62.5%'` to `widthFactor: 0.625`. A fixed pixel width, height or lineHeight becomes a logical dimension. Use one width mode at a time. The circle constructor takes a single diameter through height. Expressions such as `calc(...)` and percentages outside the supported range require manual review.

### Assign a reviewer

Give each avatar a name or an action label. Both hosts include the status in its accessible name. In this example the button announces “Assign Mira Chen, Online” even if the portrait fails to load.

```dart
ArcaneAvatar.circle(
  label: 'Assign Mira Chen',
  initials: 'MC',
  imageBytes: portraitBytes,
  badge: const ArcaneAvatarBadge.online(),
  onTap: () => setState(() => reviewer = 'Mira'),
)
```

Use encoded image bytes for a local portrait or an absolute HTTPS imageUrl for a remote photo. Relative URLs require a browser origin. The generated Android application requests network access. If a photo cannot be displayed, the avatar uses the first two grapheme clusters from initials or a question mark. Set badge to override showStatus. Use a named status or supply a custom badge label when color has meaning. The built-in presence dots and count badges adjust their fill to maintain at least 3:1 contrast with the page and the surrounding ring in the preview themes. Custom colors stay as supplied. Check their contrast on each background. A pulsing badge stays opaque and changes size without moving adjacent portraits. Pulsing stops when reduced motion is enabled.

Plain portraits overlap by up to 40 percent of the smaller neighbor. For example, with five people and maxVisible set to three, the group shows the first three and a +2 counter. Horizontal action groups wrap and vertical groups scroll. Each action has a minimum target of 48 logical pixels when space permits.

### Show a notification

Place a single ArcaneToast in the screen where the event occurs. The host displays it above the content without blocking the rest of the page. For example, after an archive operation, supply a callback that restores the item and clear the notification when it closes.

```dart
if (archived)
  ArcaneToast(
    title: 'Archive',
    message: 'Review moved to the archive',
    variant: ToastVariant.success,
    duration: 0,
    action: ToastAction(label: 'Undo', onPressed: restoreReview),
    onClose: () => setState(() => archived = false),
  ),
```

An action invokes its callback and closes the notification. Dismiss or Escape closes it without running the action. Escape applies while focus is inside the notification. For time-sensitive actions, set duration to zero and provide another way to perform the action. The default timeout is 4,000 milliseconds. It starts on presentation and restarts after both pointer hover and keyboard focus leave. Changing the id or message starts a new notification. Removing the widget cancels its timer.

### Queue notifications

Keep a [ToastManager](../../packages/arcane_ui/lib/src/toast_manager.dart) in the owning screen state. Mount one ArcaneSonner for that manager. Use a separate manager for each independent application or server request. Creating one inside build would discard the queue on every rebuild.

```dart
final notices = ToastManager();

@override
Widget build(BuildContext context) => Column(
  children: [
    Button(
      label: 'Save',
      onPressed: () {
        notices.promise(
          saveReview(),
          loading: 'Saving review',
          success: (_) => 'Review saved',
          error: (_) => 'Unable to save the review',
        );
      },
    ),
    ArcaneSonner(manager: notices, maxVisible: 3),
  ],
);

@override
void dispose() => notices.dispose();
```

Here saveReview returns a Future. Its result replaces the loading message unless the user or application has already dismissed or changed it. Use notices.info, success, warning, error or loading to create a message directly. Each returns an ID for update or dismiss. Supply a unique nonempty ID when calling show with ToastData. Updates preserve the ID and order. Dismiss all messages with notices.dismissAll() when leaving a route that keeps its screen mounted.

The container shows the newest entries first. The limit applies across all six positions. Entries outside the limit stay queued and get their full duration when shown again. An update with new data restarts that entry's timer. A loading message stays until it changes or the manager dismisses it. Server rendering starts no timers. Use position for the container default or specify a position on an individual message. The gap separates messages. The offset controls the distance from the viewport edges and edgeOffset overrides the top and bottom distance.

### Choose a menu trigger

For a destructive operation, put the callback on the specific menu choice. Opening the menu and pressing Escape must leave the record untouched.

```dart
DeleteMenuButton(label: 'Delete draft', onPressed: deleteDraft)
```

A standalone DeleteIconButton calls onPressed immediately. When used as the trigger of PopupMenu or ArcaneDropdownMenu, it only opens the menu. The same rule applies to Button, IconButton, Fab, NavigationAction, ArcaneToggleButton and ArcaneCycleButton. The dropdown uses the button's appearance, accessible name and disabled or loading state. It replaces the original press, link and form action. Give the menu and trigger distinct IDs.

For a custom button, implement [ButtonSource](../../packages/arcane_ui/lib/src/widgets.dart) and return its Button from the button getter. Otherwise supply passive content such as Text. Avoid putting interactive descendants inside a trigger. A custom widget that builds its own controls can create nested buttons.

Use ArcaneContextMenu to keep a primary action. For example, a Save button can submit the form on a normal press and offer Inspect on secondary click or Shift+F10. The [shared examples](../../packages/arcane_ui_test/lib/arcane_ui_test.dart) exercise submission, reset, disabled icons and dismissal on both hosts.

### Keep a menu in sync with the screen

To open a menu from the screen, keep an `int? openIndex` in its state. Pass the same menu list and callback on each rebuild.

```dart
ArcaneMenubar(
  menus: menus,
  openMenuIndex: openIndex,
  onMenuChange: (index) => setState(() => openIndex = index),
)
```

The index starts at zero. Set it to another index to switch menus or to `null` to close them. User actions report the index on opening and `null` on dismissal. Applying a parent update does not call the callback again. A disabled trigger stays closed. Omit both arguments to let each dropdown manage its own visibility.

For a single ArcaneDropdownMenu, use `isOpen` and `onOpenChange` with a boolean. Without `isOpen`, `initiallyOpen` sets the starting state. Opening the menu, pressing Escape at the top level or clicking outside reports the new visibility.

Try **Gallery → Records → Table** in the [shared example](../../showcase/arcane_ui/app/lib/app.dart). Choose **Selection → Select all sessions** and then **Jump to → Last session**. The selection covers all 15 sessions. **First selected session** returns to the first page.

Store each checked or selected value in the screen state. For example, start with `var layout = 'list'` and `var pinned = false`. The menu stays open as these values change. Leave out keepOpenOnAction to dismiss it after an action.

```dart
ArcaneDropdownMenu(
  trigger: const Button.outline(label: 'View'),
  keepOpenOnAction: true,
  items: [
    MenuItemCheckbox(
      label: 'Pin schedule',
      checked: pinned,
      onChanged: (value) => setState(() => pinned = value),
    ),
    MenuItemSubmenu(
      id: 'layout',
      label: 'Layout',
      children: [
        for (final name in ['list', 'grid'])
          MenuItemRadio(
            group: 'Layout',
            label: name == 'list' ? 'List' : 'Grid',
            value: name,
            selected: layout == name,
            onChanged: (value) => setState(() => layout = value),
          ),
      ],
    ),
  ],
)
```

Give sibling branches distinct, stable IDs when their labels repeat or change. The group name describes related radio options. Use one state variable per group to enforce mutual exclusion. A selected radio ignores repeat activation. Actions without callbacks and branches without enabled choices are disabled. The menu owns the trigger action. An optional shortcut displays a hint only. Register any key binding in the host.

Use Up or Down on the trigger to enter at the last or first available item. Escape backs out one level and then returns to the trigger. Flutter uses native cascading menus. The browser shows one level at a time with a Back button, directional arrow keys and first-letter navigation. The panel scrolls within the viewport when text is enlarged.

### Preserve empty positions in a code

Use `ArcaneOtpInput.indexed` for a fixed number of boxes. An empty string leaves a position blank. A short list leaves the remaining boxes empty. The first box advertises one-time code autofill. Supply a label for the group. Each box also announces its position.

For example, start with `List<String> digits = const ['0', '', '7', ''];` in the screen state.

```dart
ArcaneOtpInput.indexed(
  label: 'Sample code',
  length: 4,
  digits: digits,
  separator: '–',
  separatorPosition: 2,
  onDigitsChanged: (next) => setState(() => digits = next),
)
```

The parent supplies the list on each rebuild. Set it to an empty list to clear the boxes. Without either callback the boxes are read-only. A disabled control also leaves the focus order.

The CLI keeps the original `onInput(index, value)` callback. The index starts at zero. A paste reports one event with all the digits at the original index. Clearing a digit reports an empty string. The optional `onDigitsChanged` callback then receives an immutable list with the resulting positions. A full paste replaces the entire code. A shorter paste of two or more digits replaces the suffix from the selected box and clears unused positions.

In **Gallery → Digit entry**, type **0123**, clear the second digit and paste **04-57** into the third box. The first zero stays in place and the counter returns to four. Arrow keys move between boxes. Backspace on an empty box returns to the previous digit.

For a single focus stop, use the standard constructor or `ArcaneOtpInput.fourDigit` or `ArcaneOtpInput.sixDigit`. The single editor sends a string to `onChanged` and reports a filled code through `onComplete`.

### Label and validate a field

Use `PasswordPolicy.strong.description` for local guidance and `PasswordPolicy.strong.validate(value)` for the first error or null. The weak and medium presets and the configurable constructor are also available. Enforce the policy separately on the server and keep authentication in the host.

Keep the draft and validation rules in shared state. For example, a stateful screen can supply a string `title` and a nullable error message `problem` to this field.

```dart
ArcaneFormField(
  orientation: FieldOrientation.responsive,
  labelWidth: 150,
  children: [
    const ArcaneFieldLabel('Review name', required: true),
    TextInput(name: 'review-name', value: title,
        onChanged: (value) => setState(() => title = value)),
    const ArcaneFieldDescription('Enter the name shown to reviewers.'),
    ArcaneFieldError(problem),
  ],
)
```

The label moves above the control below 28 rem on the web or the scaled equivalent on Flutter. The control keeps its selection through a resize. Let the adapter assign an ID or supply a unique controlId. Jaspr connects the label and nonempty messages to the control through HTML for and aria-describedby. Flutter exposes the label, hint, required flag and validation state to accessibility services. ArcaneFieldError.list drops blank and duplicate messages. A nonempty error marks the control invalid. The required flag describes the field. Validate the value in your own submission handler.

Put related controls in ArcaneFieldSet with an ArcaneFieldLegend as its first child. Use FieldLegendVariant.label for a smaller caption. ArcaneFieldSeparator draws a rule and accepts optional text such as "or". Keep the unlock control outside the disabled group. The gallery demonstrates this with Lock title. A disabled outer group takes precedence over enabled subgroups. Unlocking restores the draft and leaves individually disabled controls disabled. The web host uses native HTML fieldset and legend elements. Flutter announces a named group and excludes disabled descendants from keyboard traversal.

Use ArcaneAlert.info for a suggestion and ArcaneAlert.error for urgent feedback. With dismissible enabled, the alert hides after dismissal and calls onDismiss. A change of title, message or severity reveals it again. The gallery pairs the field with a dismissible suggestion and shows ArcaneStatusBadge.warning or ArcaneStatusBadge.successSolid after validation.

For resolved Arcane Jaspr calls the migrator converts literal pixel label widths and hexadecimal badge colors. Review relative CSS lengths and dynamic expressions manually.

### Loading and saving fields

Create an ArcaneFieldMapProvider on the state that owns the data. Use ArcaneFieldDirectProvider for an asynchronous data source. Pass the same instance to editors for the same record. Dispose the provider when its owner is disposed. For example, keep this provider in the parent state.

```dart
final notes = ArcaneFieldMapProvider<String>(storage: {}, defaultValue: '');

@override
Widget build(BuildContext context) =>
    ArcaneStringField(name: 'Review/Notes', maxLines: 3, provider: notes);

@override
void dispose() {
  notes.dispose();
  super.dispose();
}
```

This example writes to the nested path `review.notes`. A field derives its key from its name by lowercasing, replacing spaces with underscores and replacing slashes with dots. For a stable key independent of a translated label, supply ArcaneFieldMetadata.key to ArcaneField. Use watch(key) for committed edits to one path. The stream and currentValue cover all keys on that provider.

Server rendering shows a named loading indicator. The client starts the read when it mounts. A failed read returns the default. The editor shows a draft immediately and queues saves for that key in order. The latest failed save offers Retry save. Changing the provider or path disconnects the old editor. An accepted save can finish after unmounting. The inline ArcaneInput factories refresh their callbacks on rebuild and keep the current draft. Give a new record a distinct parent key.

ArcaneFormProvider makes read-only snapshots of the top-level maps. Copy nested mutable values yourself. Set manual errors with setError. Submitting runs the validator and calls onSubmit only when neither source reports an error. Editing a key clears its errors. Provider-backed fields save independently of form submission. For a single transaction, use form.setValue for every draft and persist the submitted snapshot together. The gallery's Review reminder keeps settings in memory and previews the schedule locally.

TimeOfDay stores a wall time without a date or zone. The picker rounds the draft down to the previous minute interval when opened. Cancel and Escape discard the draft. Set time commits it. Clear sends null to the standalone picker. TimeOfDay.fromDateTime retains seconds, which are displayed only with showSeconds. Qualify the Flutter material import if both packages expose TimeOfDay.

### Keep controls above the on-screen keyboard

Use `LayoutBuilder` to read `constraints.keyboardInset` in logical pixels. Flutter reports the bottom keyboard inset captured before the scaffold resizes its body. Bounded layout constraints already reflect that resize. Subtracting the inset again would leave an extra gap. For a full-window overlay the adapter accounts for safe areas and the keyboard before placing the controls.

Jaspr measures the part of the layout viewport hidden when the visual viewport shrinks at normal scale. It tracks the vertical offset separately so an editor can stay visible when the browser pans the page. Browser chrome can also change the visible area. Treat the inset as a measurement of space, not a reliable signal that the user has begun typing. Pinch zoom leaves layout sizing alone. A browser that resizes the whole page for the keyboard can report a smaller layout height with a zero inset.

Sheets, dialogs, drawers, popovers and notifications follow the visible area. A percentage height scales with the remaining space. A viewport height such as `80vh` uses the window size and is then capped to fit. Preserve a way to scroll to longer content. Test the [native controls](../../packages/arcane_ui_flutter/test/insets_test.dart) and [browser controls](../../showcase/arcane_ui/web/test/dashboard_browser_test.dart) with an open editor.

### Control keyboard focus in a panel

[ArcaneDialog, ArcaneSheet and ArcaneDrawer](../../packages/arcane_ui/lib/src/overlay.dart) and ArcaneCommand accept the same keyboard options. Give each panel a unique id for the HTML element and the Flutter accessibility identifier. Set alert to true on ArcaneDialog for a question that requires an answer. The built-in alert and confirmation prompts already use this role.

| Setting | Default | When false |
|---|---|---|
| escapeCloses | Escape requests dismissal | Escape leaves the panel and command query intact. Native Back is still available |
| focusTrap | Tab and Shift+Tab stay inside the modal | The panel is nonmodal. Other controls can receive focus and pointer events |
| restoreFocus | Closing returns focus to the control that opened the panel | The panel skips focus return. The application can focus the next task |

A nonmodal panel leaves focus alone when the user has already moved to another control. Outside clicks request dismissal unless you disable barrierDismissible on a dialog, closeOnBackdropClick on a sheet or drawer, or scrimCloses on a command palette. Provide an accessible close action when disabling dismissal shortcuts.

In [ArcaneCommand](../../packages/arcane_ui/lib/src/command.dart), Enter in the search field runs the first available match. If you type and press Enter before the screen redraws, the palette checks the latest text against local labels, keywords and any custom filter. Disabled items are skipped. With `externalFilter: true`, the caller supplies the results. Typing hides the old choices and prevents Enter from running them. For asynchronous work, use the [controlled search](#find-a-command) and send back the exact query with its results.

### Place a sheet or drawer

Choose ArcaneSheet.top, ArcaneSheet.bottom or ArcaneSheet.end. Use SheetPosition.start on the default constructor for the leading side. Start and end follow the reading direction. Use SheetPosition.left and SheetPosition.right to keep a fixed edge in both directions. Include the two physical positions in exhaustive switches over the shared enum. The public ArcaneSheet constructor defaults to the bottom. The lower-level Jaspr SheetProps defaults to the physical right. The migration CLI preserves that difference.

A size preset keeps its name during migration. Check the rendered dimensions against your original theme. For example, the original ShadCN medium side sheet is 400 pixels wide and the shared medium side sheet is 440 logical pixels wide. Set maxWidth to 400 if that limit matters. ArcaneDrawer.left, ArcaneDrawer.right and ArcaneDrawer.bottom target physical edges. Set position to DrawerPosition.top for the upper edge.

```dart
ArcaneSheet.end(
  id: 'review',
  isOpen: reviewing,
  onClose: closeReview,
  title: 'Review',
  titleTrailing: const Text('Draft'),
  size: SheetSize.md,
  maxWidth: 360,
  child: const Text('Check the changes before saving.'),
)
```

Side sheets use 320, 440, 600 and 800 logical pixels for sm through xl. Side drawers use 320, 400, 540 and 720. At the top or bottom these sizes take 30, 50, 70 and 90 percent of available height. Full uses the available space. A sheet with automatic sizing fits its contents vertically or uses a 500 pixel side width. The adapters constrain all sizes to the available bounds.

Sheet maxWidth takes a numeric limit. The migration tool converts literal pixel strings.

Drawer width and height accept positive numeric strings and the following [portable lengths](../../packages/arcane_ui/lib/src/panel_extent.dart). Both hosts recalculate the result as the window, visible area or text size changes.

| Length | Meaning |
|---|---|
| `320` or `320px` | 320 logical pixels |
| `40%` | 40 percent of the available space along that axis after insets |
| `40vw` or `40vh` | 40 percent of the full window width or height |
| `40vmin` or `40vmax` | 40 percent of the shorter or longer window dimension |
| `25rem` | 25 times the root font size on the web. Flutter scales a 16 logical pixel base with the system text scaler |

The Work queue drawer uses `width: 'min(25rem, 100%)'`. At the default text size it opens at 400 logical pixels on a wide screen. Increasing the text size to 150 percent grows it to 600 pixels with linear scaling. On a 320 pixel screen it uses the available width.

Use `calc`, `min`, `max` and `clamp` to combine lengths. Inside a formula, give every number a unit and put spaces around addition and subtraction. For example, `height: 'clamp(180px, 60% - 1rem, 480px)'` subtracts one root font size from 60 percent of the visible height and limits the result to 180–480 pixels. Both hosts limit the final result to the available space. For a 600 pixel window with 540 pixels available, `calc(100vh - 100px)` gives 500 pixels and `calc(100% - 100px)` gives 440 pixels.

Other units, CSS variables, multiplication and division fall back to the chosen drawer size. The migration CLI checks string literals with the same parser and flags unsupported values and computed arguments before writing a file. Review computed values manually. If the old package no longer resolves, the installed CLI checks the converted drawer calls in the preview. Keep the old and shared imports under different prefixes to distinguish existing controls from calls being migrated.

The default sheet and drawer show a Close action. The named bottom constructors omit it unless requested. Provide a visible way to dismiss a panel. The sheet handle is decorative. Set showBackdrop to false for a transparent modal barrier. To let the user interact with the page below, use focusTrap set to false.

### Edit a draft

The [editor dialogs](../../packages/arcane_ui/lib/src/dialogs.dart) open when mounted unless isOpen is false. Set isOpen to false when cancelling or saving. Set it to true again to open a fresh copy of the current value. Supply a ValueKey for the record when switching records while an editor is open. Changing the confirmation phrase clears the old input. Callbacks captured from an earlier opening cannot change a new draft.

DialogText checks the maximum length in user-perceived characters. It shows an error until the draft fits. Set maxLines for a multiline field. Obscured input stays on a single line and the server omits its value. DialogEmail requests the email keyboard. Apply your application's address validation separately.

Date and time controls appear inside a single dialog. Select a date to add it to a multiple selection. Use the named Remove buttons to remove dates. For ranges, choose both endpoints even when replacing a previous range. The earlier day always comes first.

### Find a command

Open **Find a command** in the gallery. Type `workspace summary` to match the Workspace heading and the summary keyword on **View project details**. Type `pages` to see both navigation commands. Enter runs the first enabled result. Arrow keys move focus among enabled results and the search field. Escape closes the palette and restores focus to the trigger. Shortcut labels do not register global shortcuts.

Use `ArcaneCommand` for local label and keyword filtering. Use `ArcaneCommand.controlled` when migrating renderer inputs or letting a parent own search. In the [gallery](../../showcase/arcane_ui/app/lib/app.dart), the parent searches across words and supplies matching groups with `externalFilter: true`. Each group retains its heading, order and disabled entries.

- Return `searchQuery` and `groups` together. If someone types `ne` followed by `new`, a reply for `ne` leaves `new` in the field. Earlier choices stay hidden and Enter has no effect until the matching reply arrives. Once that reply arrives, the parent can change the search text again. Discard older responses in the parent so a late reply cannot start a new search. Without an explicit query, the palette treats the next parent build as the result, so clear the choices during loading.
- The optional `filteredItems` list controls the empty message. The grouped rows supply the actual commands. The two lists may contain separate objects with identical labels. An explicit empty list lets you show a suggestion such as **Create entry** below **No exact matches**.
- With `onSelectItem`, the parent receives the enabled item that has an action. Invoke `item.onSelect` and handle dismissal there. The palette does not call either callback a second time. Escape still requests `onClose`. Link-only entries use `onNavigate` for local routes.
- Without `onSelectItem`, a successful selection runs the item action and then requests `onClose`. Set `isOpen` to false before opening the palette again.

Clear the parent’s filter on dismissal to start each new search with all commands. Register the open service for supported external URLs. Unavailable actions stay disabled.

### Cards and ratings

The [card library](../../packages/arcane_ui/lib/src/cards.dart) uses the same primitives as the dashboard. Use a full-card action for a single destination. When a card contains several controls, keep the outer card passive and give each control its own label. A feature link takes precedence over a tap callback. On the web, external links open in a separate tab with opener and referrer protection. The native adapter uses the open service for supported absolute links. Use a callback into your router for local navigation.

In a pricing grid, the selected tier is the same object supplied by the caller. A custom price, title or nonempty feature list on PricingCard overrides the corresponding tier property. Display included and excluded features separately. Omit the price for a quote-only offer. Ratings use a one-based selection. Store the selection in the owning screen so expanding or collapsing a section does not lose it.

```dart
Widget review(int rating, ValueChanged<int> change) => ArcaneStructuredCard(
  header: const Text('How realistic is this allocation?'),
  body: RatingStars(
    rating: rating.toDouble(),
    interactive: true,
    onRatingChanged: change,
  ),
  footer: Text(rating == 0 ? 'Choose a rating' : 'Your rating is $rating out of 5'),
);
```

The migration tool accepts literal hexadecimal card accents and pixel lengths for CtaCard.height and StatCardRow.gap. Relative CSS lengths need an explicit layout decision. Check the analyzer preview before writing changes.

### Text fields and chart values

Use `TextArea(minWidth: 280, maxWidth: 640, minHeight: 112, maxHeight: 320)` for the bounds used by Review notes. Widths shrink to fit a narrower parent. Minimums must be nonnegative. Maximums must be positive and at least as large as their corresponding minimums. Allow space for a line of text, field padding and any label or helper at the largest supported text scale. Avoid restrictive height limits for fields with long validation messages. The migration tool converts literal CSS pixel lengths for TextArea and TextAreaProps. Resolve relative sizes using layout constraints before migration.

Use a unique `id` for each control. Jaspr uses it as an HTML ID and Flutter exposes it as an accessibility identifier. In an `ArcaneFormField`, a control’s own ID takes precedence over `controlId`. Give each field one primary control. A help button beside its label keeps its own ID. If you omit both IDs, Jaspr generates one to connect the label and messages. Supply a stable ID for automation.

Checkboxes, switches and radios display the value their owner supplies. Their callbacks request a change. To wait for approval, store the request separately and supply the new value after approval. A declined request leaves the current value visible and an empty radio group can stay empty. Return a new value in the next build for an immediate change.

The [shared examples](../../packages/arcane_ui_test/lib/src/catalogue.dart) show both cases. In a browser the input reports the requested state before the callback runs. Read the callback argument. The rendered control continues to show the accepted state while the request is pending. Static HTML omits the checked attribute on unchecked inputs.

TextInput, TextArea, ArcaneSelect, checkboxes, switches, cycle buttons, toggle buttons and single sliders identify the individual control. A radio group, toggle group, range slider or calendar uses the ID for the whole group. The browser connects a group label through `aria-labelledby`. Set IDs on individual radio options separately. The radio group ID also serves as its HTML name when you omit `name`.

The range below exposes `hours` on both platforms. The two HTML inputs and the two Flutter accessibility targets use `hours-min` and `hours-max`. Reserve both suffixes when naming other elements. Each thumb announces the field name, minimum or maximum, and its current value.

```dart
ArcaneFormField(
  children: [
    const ArcaneFieldLabel('Hours per week'),
    ArcaneSlider.range(
      id: 'hours',
      minValue: 8,
      maxValue: 24,
      onRangeChanged: updateHours,
    ),
    const ArcaneFieldDescription('Choose the minimum and maximum.'),
  ],
)
```

In Flutter, Tab visits the minimum and then the maximum. Shift+Tab reverses that order. Arrow keys move by one step, or 1% of the range when you omit `step`. Horizontal arrows follow the text direction. Page Up and Page Down move ten steps. Home and End move to the limits for the focused thumb. Neither thumb can cross the other. Set `valueDecimals` to show the precision of fractional steps.

Tab skips ordinary selectable text on native screens. You can still select and copy text with a mouse and reach controls embedded in rich text with the keyboard.

Use `ArcaneSlider.controlled` when the user can switch modes, as in **Gallery → Review capacity → Set a minimum**. In single mode the control uses only `onChanged`. The raw value defaults to zero and the display stays within the allowed bounds. In range mode the control uses only `onRangeChanged`. A missing `rangeMin` or `rangeMax` displays the corresponding bound and the original field stays null. Apply an accepted edit in the parent and rebuild. A rejected edit leaves the displayed values unchanged.

Keep raw HTML attributes, DOM events and browser-specific form actions in the host.

ArcaneChart uses the theme accent by default. Set `color: const Color(0xff2867bb)` to apply the same fill to every point. The migrator handles hexadecimal colors, including trailing alpha, and maps `var(--primary)` to the theme default. Other CSS expressions require a host decision. The largest finite positive value sets the scale, even below one. Nonpositive or nonfinite values retain their text and have empty bars. Use a custom chart if you need a negative axis.

### Searchable selectors and native menus

Use `Selector<T>` when users should be able to search a list. Keep the selected value in the parent. Give each choice a distinct value. Two choices can display the same label. Searching filters the displayed text, and choosing a result returns the original typed value. Cancelling discards the search. With `canUnselect: true`, Clear requests a null value. To decline a request, leave the parent value unchanged.

```dart
Selector<int>(
  label: 'Sessions per page',
  id: 'session-count',
  values: const [5, 10, 15],
  labelBuilder: (count) => '$count sessions',
  placeholder: 'Default (3)',
  value: rowsPerPage,
  canUnselect: true,
  onChanged: resizePage,
)
```

In [Gallery → Records](../../showcase/arcane_ui/app/lib/app.dart), resizePage keeps the first visible session on screen when the page size changes. Clearing the selection restores three rows per page. The selection set survives either action.

On the web, the ID above gives the dialog the ID `session-count` and the button the ID `session-count-trigger`. For an explicit trigger ID, option groups, custom filtering or disabled choices, use `ArcaneCombobox<T>`. The CLI flags Jaspr interaction groups and `onChangedAction`. Keep these browser actions in the web host and pass the new shared value through `onChanged`. Option headings on `ComboboxOption.group` are supported.

The early shared preview used `Selector(options: ..., value: ..., label: ...)` for a native string menu. Change that call to `ArcaneSelect.strings` with the same arguments. This factory builds a themed dropdown for both web and Flutter. It uses the same menu as the theme and scene controls. Use `ArcaneSelect` directly when option values differ from their labels. Existing Jaspr applications keep their original constructors.

### Search choices asynchronously

Use `ArcaneCombobox` with `externalFilter: true` and `onSearch` when the parent looks up choices. Return `resultsQuery` alongside the options. Use the exact text that produced the list and an empty string for the unfiltered list. During a lookup the dialog shows `loadingText` and ignores selections from older rows. Closing the dialog clears a nonempty search and requests the unfiltered list.

For example, if someone types `B` and then `Blue`, a list tagged `B` cannot be selected while the field reads `Blue`. Discard late replies in the parent so a late list cannot hide the correct choices. If you omit `resultsQuery`, the next parent update supplies the results. Use `displayValue` when the selected value can be absent from those results.

For a parent-owned `ArcaneSelectDialog`, update `searchQuery` together with `filteredOptions`. If you send back the edited text before the choices arrive, set `loading: true` until the list is ready. The editor keeps its current draft during an intermediate reply. Closing the dialog discards the pending draft.

### Tables and Markdown

Use `DataTable<T>` for interactive records. Give each record a stable identity and each table a distinct label. Set `rowLabel` to the record name, such as “session 4”. The host announces “Select session 4” and “Open session 4”. If you supply `onRowTap`, an Open button offers the same action from the keyboard. A checkbox or an embedded button can be activated independently.

Set `DataColumn.sortable` to offer ascending and descending order. Plain Text cells sort by their displayed strings. Supply `compare` to sort numbers, dates or custom widgets by their underlying values. For example, use `compare: (a, b) => a.id.compareTo(b.id)` for numeric IDs. Equal keys keep their input order. The table sorts only the supplied rows and leaves the list unchanged. Hide the header to disable sorting and bulk selection. A narrow table stacks its cells when it has neither sortable headings nor a sticky header. Sticky tables scroll within `maxHeight`, which bounds the entire web viewport and the native body.

Without `selectedItems`, selection is local to the visible data. For paged results pass a set and store the immutable set returned by `onSelectionChanged`. Select all affects the current page and leaves other selections intact. A supplied set without a callback makes selection read-only. The [Records example](../../showcase/arcane_ui/app/lib/app.dart) keeps the set in the parent across pages.

The migration tool converts `DataTableProps<T>(...)` to `DataTable<T>.controlled(...)`. The parent handles `onToggleSelection` and `onToggleSelectAll` and must pass the new set on the next build. If the parent declines a change, the checkbox keeps its previous state. A missing callback disables its control.

Use StaticTable for small, already loaded reports. The table keeps the widest row, inserts empty cells where data is missing and supplies a numbered heading for an extra column. Assign alignments by column. Flutter positions the cell widget at the requested edge. Text wrapping within a custom cell follows that widget's own style. For large remote data sets, page or virtualize the source before rendering.

The web adapter emits a table with scoped column headings in a keyboard-scrollable region. Flutter keeps column headings above the vertically scrolling rows when stickyHeader is enabled. Both axes scroll together horizontally. Drag across a native heading to move between columns. Header text is non-selectable on native so that selection cannot intercept the drag. Body cells remain selectable by default. KeyValueTable stacks labels above values below 28 scaled ems.

Open Gallery → Review capacity → Allocation breakdown. Move the two handles to six and seven hours. The report should show 60 and 70 percent, one flexible hour and three unallocated hours. The half-hour counters should show 12 reserved slots, two flexible slots and six unallocated slots. All three views read from the same draft as the indicators.

For rich cells in an article, pass the padded cells to `ProseTable.rows` with column labels in the first row. Jaspr renders an HTML table. Use the same cells in `builder` to lay out the Flutter view within its width constraint. The [reader](../../arcane_jaspr_docs/reader/app/lib/article.dart) shows how to handle wide tables.

A Markdown pipe table needs a separator cell made of dashes for every column. A trailing colon aligns at the end and colons at both ends center the cell. Escape a literal pipe with a backslash. Invalid standalone table input remains readable as text. Fenced blocks preserve whitespace even when the closing fence is missing.

### Resize and scroll panels

The [panel layout](../../packages/arcane_ui/lib/src/resizable.dart) reserves space for each divider and allocates the rest by percentage. A panel with no default receives a share of the remaining space. The total minimum must be at most 100 and the total maximum at least 100. The control rejects impossible configurations. Adjacent panels exchange space without resizing the other panels. Supply a new key to reset the user's adjustments. Changing the direction, panel count or size limits also resets the allocation.

Use the arrow keys for five percentage points at a time. Home and End move to the limits. Horizontal movement follows the reading direction. Double-click or press Enter to collapse and restore a collapsible neighbor when the other panel can take the extra space. Give each panel a label that describes its contents.

The [scroll rail](../../packages/arcane_ui/lib/src/rail.dart) has a separate scroll viewport. Its layout stacks the rail above the body below 600 logical pixels. Crossing that breakpoint keeps the same scroll area and preserves input while the host measures the new width. Supply a unique persistence ID to restore its scroll offset in the browser tab or Flutter route. The browser leaves scrolling enabled when session storage is unavailable. Offset restoration does not replace saving application state. In the gallery, open Review history, scroll the sessions, close the section, then open it again.

### Page sizing and direction

ArcanePage centers its contents in the space available. Width caps include the horizontal padding. At the default text size, standard uses 1,152 logical pixels, wide uses 1,440, reading uses 768 and workbench uses 1,600. The full and media variants have no width cap. Full removes horizontal padding and media keeps a smaller gutter. Web caps scale with the root font size. Flutter measures the parent constraints in logical pixels. Place long native pages inside a scroll view.

Use ArcaneDirection around a group that needs an explicit reading direction. On the web, auto follows the browser's first strong character. Flutter inherits the surrounding Directionality. Use rtl or ltr for known content when the app locale differs. The nested page fixture in the [server tests](../../showcase/arcane_ui/web/test/server_test.dart) checks the main landmark and heading levels.

In Gallery → Review capacity, Carpet fits both indicators side by side when there is room for two 260 pixel tiles and a 16 pixel gap. Otherwise they stack. The browser uses CSS auto-fit for the first render. Flutter computes the number of columns from the available width, caps it at the child count and preserves keyed child identity through resizing.

### Account state and guarded screens

Implement [AuthSource](../../packages/arcane_ui/lib/src/auth.dart) in the host. Supply the current profile synchronously through currentState and publish subsequent changes on authStateStream. Use an instance per server request. On a static page, start with the unknown state on both the server and the browser. Publish the resolved state after hydration. The provider reads one snapshot on the server. Only a live client subscribes and redirects.

```dart
Widget reports(AuthSource account, Router<String> router, VoidCallback signOut) =>
    ArcaneAuthProvider(
      source: account,
      router: router,
      child: AuthGuard(
        redirectTo: '/login',
        child: Builder(
          builder: (context) => Column(children: [
            Text(context.currentUser?.displayName ?? 'Member'),
            Button(label: 'Sign out', onPressed: signOut),
          ]),
        ),
      ),
    );
```

Use your existing Router with any route type. Its parser must recognize the local destination. The redirect replaces the current entry through the parser, route guard and onChanged callback. A missing router leaves the fallback visible. Set redirectOnLogin or redirectOnLogout on a provider that spans routes when a resolved status change should move the application. Initial resolution and profile refreshes do not count as sign-ins.

AuthGuard shows its child to signed-in users. When requireAdmin is true, supply an isAdmin predicate. GuestGuard shows its child only for an explicitly signed-out account. Unknown and loading states use the loading indicator. Errors show a generic message. Read authState, currentUser, uid, isAuthenticated and isAuthLoading from a descendant context. Keep SDK calls, serverApiUrl, credentials and account actions in the host. The migration tool requests explicit changes for the old provider and idToken. Enforce access to data and actions in the backend independently of these UI guards.

### Renderer inputs and counters

The [compatibility table](compatibility.csv) records a destination for all 116 renderer input classes. Look up the constructor row and compare [the shared signature](constructors.csv) before editing. The class row describes the default constructor. A named constructor can have its own mapping.

| Entry under shared | How to proceed |
|---|---|
| A widget or data type, such as ArcaneTabItem | Preview the conversion with the CLI. It handles all 116 default constructors and eight named constructors. Check nested data types and callbacks before writing. |
| name match | Check the signature and behavior separately. The source and destination libraries export the same name. |

For example, RowProps and ColumnProps use gap. The CLI writes spacing and preserves the original ColumnProps default of stretched children. An explicit alignment takes precedence.

Use `Wrap.gaps(direction: axis, gap: 8, rowGap: 0, children: items)` to remove vertical space and keep eight logical pixels horizontally. A null override inherits the gap. The same gaps apply when the direction changes or the main axis reverses. Set a bounded height for vertical wrapping. In the default Wrap constructor, `spacing` follows the main axis and `runSpacing` follows the other axis.

ArcaneFaqAccordion accepts a list of question and answer pairs. A unique question stays open when its answer changes. Repeated questions use the answer to distinguish rows during reordering. Exact duplicates use their position among identical pairs. When a question changes between unique and repeated, its expansion resets. For editable lists that must retain expansion through those changes, use ArcaneAccordion with an explicit stable ID per item.

Use the ordinary ArcaneAccordion for local expansion by ID or title. Use ArcaneAccordion.indexed for renderer data. The parent receives an index and the requested open state. Supply an updated set to accept a change. For single expansion, replace the set when opening a row.

```dart
ArcaneAccordion.indexed(
  items: questions,
  openItems: openRows,
  onToggle: (index, open) => setState(() {
    openRows = open ? {index} : <int>{};
  }),
)
```

The parent controls which siblings close when onToggle is present. Without onToggle, the set seeds local expansion and supplying a different set resets it. A press then follows allowMultiple. Duplicate titles work on indexed rows. Give reorderable rows distinct IDs and recompute the open indices when reordering. In the FAQ variant, a custom title can appear beside a category. An item accent overrides the default. The chevron uses theme ink for translucent or low-contrast accents. Shared web controls need hydration for toggles. Use the original web renderer when a static document needs native HTML details.

The CLI updates explicit type annotations and typed lists when the original declaration resolves. For example, `RadioGroupProps<num>` becomes `ArcaneRadioGroup<num>` and a list of `RadioOptionProps<num>` becomes a list of `RadioOption<num>`. The generic type stays `num` even when the first option has an integer value. For a key-value table, `KeyValueRowData` becomes `KeyValueRow`. Use a string literal for a [drawer length or formula](#place-a-sheet-or-drawer). Move unsupported CSS, decorations and element attributes into the appropriate host before retrying. A failed preview leaves the original file intact.

The converter uses the declaration behind each name. It updates supported names in `show` and `hide` lists. If the converted source needs an additional type such as `Color` or `EdgeInsets`, include that type in the import. Review each diagnostic before retrying. Use a temporary project where both packages resolve. Keep the shared app free of Jaspr imports.

| Renderer input | Conversion details |
|---|---|
| AccordionProps | ArcaneAccordion.indexed preserves the open indices and toggle callback. Use literal hex colors for item accents and the default accent |
| SheetProps | An omitted position becomes `.right`. SheetSizeVariant becomes SheetSize. A null maxWidth removes the limit. Positive pixel literals become numbers |
| FloatingProps | ArcaneHoverCard.controlled preserves individual hover, focus, press and toggle handlers, plus passThrough and onOpenChange. The parent supplies isOpen when it owns visibility. |
| FlowProps | Use Wrap.gaps. The CLI writes the original fallback gap of 8 and keeps both physical overrides. Use direct enum values for main and cross alignment. Stretch, baseline and computed alignments need a manual layout decision |
| KbdProps | A single `keyText` becomes ArcaneKbd. A nonempty literal `keys` list becomes ArcaneKbd.combo with its separator. Check both inputs, empty lists and computed lists manually |
| TabsProps | ArcaneTabs.controlled keeps the selected index, fill setting, list of items and optional callback. Update the index in the parent to accept a request |
| ToggleGroupProps | ArcaneToggleGroup.controlled keeps both selection values and handlers. ToggleGroupSelectionType becomes ToggleGroupType. Only the active mode’s handler enables interaction |
| NativeSelectProps and ToggleSwitchProps | Both hosts expose `invalid` without requiring a local error message. An explicit switch `controlId` takes precedence over `id` for the label and accessibility identifier. Web combines space-separated `describedBy` IDs with field descriptions and errors, removing repeats. Use `ArcaneFieldDescription` inside `ArcaneFormField` for help text on both hosts. Flutter cannot resolve external DOM IDs |
| CommandProps | Use ArcaneCommand.controlled. Pass grouped commands in display order. Keep browser window targets in the host. See [Find a command](#find-a-command) for search and dismissal behavior |
| DialogProps, NativeSelectProps | `content` becomes `children` and `onChange` becomes `onChanged` |
| ProgressProps | An omitted value becomes zero. |
| SidebarProps | ArcaneSidebar.controlled keeps isCollapsed and both callbacks. The parent supplies the next state. |
| SliderProps | ArcaneSlider.controlled keeps isRange, both callbacks and nullable endpoints. SliderProps.range still maps to ArcaneSlider.range. |
| PaginationProps and BreadcrumbsProps | Keep the original page list, arrow text and explicit separator, size and style choices |
| CalendarProps | ArcaneCalendar.controlled sends each day to `onSelectDate` in either mode. `displayMonth` becomes `month` and `isDisabled` becomes `disabledDates`. The calendar keeps its own ID, including inside a date picker. Give the picker panel a different ID |
| DatePickerProps | ArcaneDatePicker.controlled uses `calendar` for `calendarProps`. DatePickerSizeVariant becomes DatePickerSize |
| TimePickerProps | ArcaneTimePicker.controlled keeps each draft field and its callback. Supply the displayed hour from 1 to 12 or from 0 to 23 according to `use24Hour` |
| SelectProps | ArcaneSelectDialog preserves typed single and multiple choices, the visible search results, selection limit, loading state, clear action and footer. Keep popover geometry, trigger IDs and browser actions in the web host |
| ToastContainerProps | ArcaneToastRegion preserves order from the configured edge and pointer routing. Keep a custom layer in the web host. |
| SelectOptionProps | `searchKeywords` becomes `keywords` |
| ToastProps | ArcaneToast.controlled preserves hover events, exit state, pointer routing and onDismiss. The owner manages timing and removal. |
| Cards, badges, progress indicators, skeletons, scroll areas and rails | Supply literal pixel dimensions, supported padding and hexadecimal colors. Check default rem dimensions against the host's text scaling |

The ordinary date and time pickers manage opening and dismissal. Their change callbacks receive null when cleared. In the controlled constructors, update `isOpen` and `displayText` in the parent. The Clear button sends a separate request. The shared hosts use dialogs. A picker ID identifies the panel. Disabling a picker hides the panel without changing the parent's value.

A supplied calendar handles navigation, bounds and day taps itself. For a controlled range, remember the first day in `rangeStart` and use DateRange.ordered when the second day arrives. Without an explicit calendar the date picker builds one from its own bounds and selection. It reports a single day or completed range to the parent.

Keep the time draft separate from the saved value. On Cancel, discard the draft. On Confirm, convert the displayed hour to wall time and save it. For a twelve-hour display, use `hour % 12 + (isPM ? 12 : 0)`. The controlled minute list uses the original number of complete intervals per hour. A draft between options stays unchanged until edited. Use a divisor of 60 for evenly spaced choices.

In **Gallery → Review templates → Template help**, the parent changes `isOpen` on a toggle request and closes the popover on Escape. When migrating `FloatingProps` to `ArcaneHoverCard.controlled` with an explicit `isOpen`, use `onToggle` for click triggers. Hover triggers send `onMouseEnter`, `onMouseLeave`, `onFocus`, `onBlur` and `onPress`. A manual trigger leaves opening to the caller. Dismissal requests use `onOpenChange(false)`. Rebuild with the accepted state. Leaving `isOpen` null enables local state. The regular `ArcaneHoverCard` and `ArcanePopover` constructors keep their visibility callback API.

Set `passThrough: true` when a floating panel should let clicks on its background and plain text reach the page below. Its own buttons, links and form controls still receive input. Give custom native controls a semantic role and test them under the panel. A regular hover card opened by keyboard focus handles pointer routing automatically. When the mouse leaves, the close delay gives it time to cross the gap to the panel.

For ArcaneSelectDialog, supply `onToggle` and `onSelect`. Each request passes one typed value. The parent chooses whether to close the dialog and updates `isOpen`, `value` or `values`. For multiple selection, reaching `maxSelections` still allows deselection. Give each option a unique value. Labels can repeat. When a search callback is present and the query is nonempty, the dialog uses `filteredOptions` exactly as supplied. An empty list then means no results. See [asynchronous choice searches](#search-choices-asynchronously) for delayed results. Use the ordinary ArcaneCombobox for local search. The CLI flags explicit `closeOnSelect` so that the parent can handle it.

Use ArcaneToast.controlled when migrating ToastProps. The parent manages the timer. Use `onMouseEnter` and `onMouseLeave` to track hover and feed `isHovered` back to the notice. The action runs independently of dismissal. Accept a close button or Escape request in `onDismiss` by removing the entry. For an animated exit, set `isExiting` first. The notice stops accepting input immediately and fades out over 200 ms when motion is enabled. The owner still removes the entry.

Use ArcaneToastRegion for a list already managed by the parent. It shows the first `maxVisible` entries, with the first nearest the chosen edge. Give changing entries distinct IDs or keys. Without either, position determines identity. Use `passThrough: true` on a region or individual toast to let clicks on static content reach the page underneath. Action and dismissal buttons remain usable. For a timed queue with automatic pauses on focus and hover, use ArcaneSonner with a screen-owned ToastManager.

When migrating screen code, replace the calls that construct renderer inputs with widgets. Remove the surrounding call to the original renderer. Keep a custom Jaspr renderer in the web host if a shared widget cannot express its behavior. The CLI handles the following named constructors where the resulting file resolves.

| Original constructor | Shared widget |
|---|---|
| FeatureCardProps.accented | FeatureCard.accented with a non-null glyph and typed accent color |
| PricingCardProps.compact | PricingCard.compact |
| KbdProps.key or KbdProps.combo | ArcaneKbd or ArcaneKbd.combo |
| SliderProps.range | ArcaneSlider.range with onRangeChanged |
| SlotCounterProps.latency, percentage or currency | ArcaneSlotCounter with the corresponding named constructor |

Use `ArcaneSlotCounter(fixedValue: 42, label: 'Request', suffix: 'ms')` for a measured value. The named presets generate simulated samples. They start at the minimum for deterministic server rendering. The visual digits can change several times per spin. The accessible name and onValueChange update at settlement. Both hosts suspend sampling outside the visible area and honor reduced motion. Setting autoStart to false on the default or latency constructor holds the initial value.

### Checklists and feature availability

Use `ArcaneCheckItem` for a single marked line and `ArcaneCheckList` for a list. These are informational. For a value users can change, use a checkbox. The five CheckStyle markers are check, bullet, arrow, plus and star. Each item wraps beside its marker. The browser emits a list with list items and Flutter exposes equivalent accessibility roles. Screen readers skip decorative marks.

Use `ArcaneFeatureRow` for a feature that can be included or excluded. The status icon has a text alternative, so availability remains clear if you turn off the circle or strikethrough. A tooltip can provide extra detail. Keep essential conditions in the visible text.

The CLI converts CheckItemProps, CheckListProps and FeatureRowProps, including explicit type annotations. Use literal hexadecimal colors and pixel lengths. It also accepts `0` for a gap and maps `flex-start` and `flex-end` to the corresponding direction-aware alignment. Resolve computed CSS and unsupported units before migration.

```dart
const included = ArcaneCheckList(
  items: ['Shared notes', 'Review history'],
  icon: CheckStyle.check,
  itemGap: 8,
  listGap: 12,
  alignItems: CrossAxisAlignment.start,
);
const access = ArcaneFeatureRow(
  feature: 'Offline access',
  included: false,
  strikethrough: false,
);
```

### Specifications and grouped counters

Use `ArcaneSpecRow` for a label and value, including the unit. If the two do not fit side by side, the value moves below the label. An explicit value color takes precedence over the highlight. The CLI converts SpecRowProps and its copyWith overrides. It accepts literal hexadecimal colors and positive pixel sizes.

A counter row wraps by default. When `wrap` is false, users can scroll horizontally to reach the last reading. The CLI converts SlotCounterRowProps and SlotCounterCardProps. Use nonnegative pixel lengths or zero for explicit gaps and padding. If a custom root font size changes the intended spacing, choose the logical dimensions before migrating. The row accepts start, end, flex-start, flex-end, center, space-between, space-around and space-evenly for justifyContent. Move custom CSS and decorations to the host or use a styled Container.

```dart
const storage = ArcaneSpecRow(label: 'Storage', value: '8 GB', highlight: true);
const latency = ArcaneSlotCounter(fixedValue: 42, label: 'Request', suffix: 'ms');
const reading = ArcaneSlotCounterCard(
  counter: latency,
  showBorder: true,
  showBackground: true,
);
const metrics = ArcaneSlotCounterRow(
  gap: 16,
  justifyContent: WrapAlignment.spaceBetween,
  counters: [
    latency,
    ArcaneSlotCounter(fixedValue: 7, label: 'Reviews'),
  ],
);
```

### Minimalism

Open Gallery → Review cycle. Select Rotate steps to start the orbit. Move the pointer over the diagram to pause it, or focus an interactive child with the keyboard. The labels stay upright. Select Rotate steps again to stop. Motion preferences take precedence over the toggle. On the web, static labels stack when the diagram is at most 11 rem wide. This keeps the steps readable with enlarged text. Decorative points stay on the rings.

```dart
import 'package:arcane_ui/arcane_ui.dart';

const summary = Theme(
  data: ArcaneTheme.minimalism,
  child: Collection(children: [
    MinimalismDatum(label: 'Review cycle', value: '3 steps'),
    MinimalismReveal(
      child: MinimalismText(
        'Plan the meeting. Record the decisions.',
        motion: MinimalismTextMotion.typewriter,
        cursor: true,
      ),
    ),
    MinimalismOrbit(
      animated: false,
      children: [Text('Plan'), Text('Meet'), Text('Log')],
    ),
  ]),
);
```

Use `MinimalismButton(familyTab: true, ...)` for the 44-pixel family tabs. Full-width Minimalism buttons use narrower horizontal padding so paired motion controls fit on small screens.

The datum rule and plus signs are decorative. The text effect keeps each grapheme together and exposes the complete phrase to assistive technology. Decode is the default. Typewriter shows each character in order. Set motion to MinimalismTextMotion.none for static text. The server sends readable content. Focusing a control inside a delayed reveal shows it immediately and keeps it visible.

Supply a bounded square for an orbit and keep its labels brief. The three tracks move at different speeds. Use a list for long instructions or closely spaced controls, and offer a way to pause movement. Omitting children makes the whole diagram decorative. Keep HTML classes and the original stylesheet in a Jaspr slot if you need custom selectors. The CLI checks the replacement before writing.

### Expanding cards

Open Gallery → Review roles. Move the pointer between Facilitator and Recorder or use Tab. The active role takes more of the space left after the minimum widths and gap. On a narrow screen each role can occupy a separate line. The two cards under After the review keep equal widths. Both layouts keep descriptions visible without a hover gesture.

Select a card without a destination or action to keep it highlighted. Select it again or press Escape to clear the highlight. A link opens its destination and a button invokes its callback once. When a legacy item supplies both, its link wins. Header and footer controls act independently. Use a stable key for each item when the list can change order.

```dart
import 'package:arcane_ui/arcane_ui.dart';

ArcaneFlexiCards reviewChoices(VoidCallback save) => ArcaneFlexiCards(
  gap: 16,
  minCardWidth: 200,
  items: [
    FlexiCardItem(
      icon: ArcaneIcon.save(),
      shortText: 'Save draft',
      longText: 'Keep these notes for the next review.',
      onTap: save,
    ),
    FlexiCardItem(
      icon: ArcaneIcon.house(),
      shortText: 'Home',
      longText: 'Return to the dashboard.',
      href: '/home',
    ),
  ],
);
```

The CLI maps FlexiCardsProps to ArcaneFlexiCards and FlexiCardsSimpleProps to ArcaneFlexiCardsSimple. It keeps FlexiCardItem and its callbacks. Use literal pixel lengths for dimensions. Gaps can also use zero or the original 1.5rem default. Resolve other relative or computed CSS values in the host before migration.

The full layout accepts optional width and height locks. PreLock applies at rest and PostLock overrides it for the active card. The parent width limits each card. A height lock allows vertical scrolling inside the card. With reduced motion enabled, size changes are immediate and the vertical scale effect is disabled. Keep the gap large enough to accommodate any height scaling you enable. The simple layout uses the same controls without changing their relative widths.

### Breadcrumbs

Use [ArcaneBreadcrumbs](../../packages/arcane_ui/lib/src/components.dart) to show a path from a parent to the current page. Supply a distinct label for each breadcrumb landmark when a screen contains more than one. The last item identifies the current page even if it has a link. An empty list produces no landmark. An explicit item icon takes precedence over the optional home icon. Custom separators are decorative.

The browser renders anchors for parent destinations and keeps modified clicks available for opening another tab. Use a real destination that also works when the user opens it directly. The gallery uses `#/dashboard` because its web host uses hash routing. For a path-based router, use a path as in this example.

```dart
ArcaneBreadcrumbs(
  showHomeIcon: true,
  size: BreadcrumbSize.md,
  onNavigate: (uri) {
    if (uri.path == '/inbox') router.go(Page.inbox);
  },
  items: const [
    BreadcrumbItem(label: 'Inbox', href: '/inbox'),
    BreadcrumbItem(label: 'Draft'),
  ],
)
```

An explicit onItemClick handles ordinary activation instead of following the link. It receives the original item and its zero-based index. A parent with only a callback is a button. Otherwise onNavigate receives local destinations. Flutter uses the open service for HTTP, HTTPS and mail links and displays plain text when a destination has no handler. The CLI maps BreadcrumbSizeVariant and BreadcrumbSeparatorStyle to BreadcrumbSize and BreadcrumbSeparator.

### Sidebar and document navigation

Keep the location in the app router. Use the sidebar to request a change. The [gallery](../../showcase/arcane_ui/app/lib/app.dart) uses the same navigation handler for the drawer and Jump to page. This example accepts one local route.

```dart
ArcaneSidebar(
  label: 'Projects',
  onNavigate: (uri) {
    if (uri.path == '/inbox') router.go(Page.inbox);
  },
  children: [
    ArcaneSidebarItem(
      label: 'Inbox',
      icon: ArcaneIcon.fileText(),
      href: '/inbox',
      selected: router.current == Page.inbox,
    ),
  ],
)
```

Use onTap for an action that takes precedence over the link. Sidebar and navigation dropdown links keep their href when a parent supplies onNavigate. In the browser, an ordinary click or Enter on a local link calls the router. Users can still copy the URL, open it in another tab or follow it before hydration. Set isExternal to request a new browser tab with opener isolation. On Flutter, a local destination requires a route handler. HTTP, HTTPS and mail links use the native Operation.open service.

Supply a URL that can load the destination independently. For example, the [showcase](../../showcase/arcane_ui/app/lib/app.dart) uses `#/playground` for a hash route. Its handler reads the fragment for hash links and the path for commands. Use a path such as `/inbox` when the server handles that URL directly. Gallery tiles and page recovery links also preserve their destinations. An explicit tile onTap takes precedence over href.

Use `ArcaneSidebar.controlled` when a parent owns the layout. It displays `isCollapsed` until the parent changes it. The toggle calls `onToggleCollapse()` when supplied, otherwise it requests `onCollapseChanged(!isCollapsed)`. With neither callback, the toggle is disabled. Updating the property never sends a request.

ArcaneSidebarGroup and ArcaneSidebarSection group destinations. ArcaneSidebarExpanded and ArcaneSidebarCollapsed show content in one layout. The default ArcaneSidebar constructor keeps local state across rebuilds. A change to collapsed updates it from the parent. ArcaneSidebarSubMenu begins at defaultOpen and keeps its disclosure state across sidebar toggles. Its button requires hydration. Use the original web renderer for static HTML details behavior. Supply a stable key when items move. Leave tabStop enabled unless your app supplies another way to focus the item.

Use MenuItemAction with href for a destination in a command menu. A browser renders an anchor so users can copy the URL or open it in another tab. An unmodified click, Enter or Space follows the route. On Flutter, register an external opener and provide onNavigate for relative links. A menu with no available actions is disabled. A nested group with no usable links is skipped during keyboard navigation. Try Gallery → Open menu → Project dashboard, then go Back to return to the gallery.

Use ArcaneNavDropdown for a panel containing links, descriptions and headings. Activate with a click, tap or the keyboard. Hover opens a temporary panel. Activation keeps it open while the pointer moves away. The web host uses a navigation landmark with ordinary tab order. The native host uses a Flutter menu anchor. Use ArcaneDropdownMenu for commands that need arrow-key navigation and radio or checkbox choices.

ArcaneToc emits document fragments when no handler is supplied. A hash router should handle heading IDs explicitly through onNavigate. The same callback can move a native scroll controller. Nested entries use indentation and optional branch icons. showTreeLines controls those icons. Custom content owns its own navigation behavior.

### Search and keyboard navigation

A SearchResult uses its onTap callback first. Otherwise the browser renders valid destinations as links and sends ordinary local clicks to Search.onNavigate when supplied. On Flutter, use Search.onNavigate for relative links and Operation.open for HTTP, HTTPS and mail. A result with no supported action stays disabled. Blank strings, HTTP addresses with no host and unsupported schemes cannot open a destination.

The gallery filters 10,000 records and shows a bounded set of actions above the virtual list. The Clear search control sends an empty query. The list clamps its offset when the result count shrinks. Its overscan setting controls the extra rows requested around the visible range.

#### Switch between one and several selections

Try **One topic only** in the gallery after selecting two topics. Each mode keeps its own selection in the parent. Switching back restores both previous choices. Supply `value` and `onChanged` for single selection. Activating the selected choice again sends null. Multiple selection uses `values` and `onMultiChanged` and sends a fresh set on each change. An option stays disabled when its own flag, the group flag or the absence of the active handler prevents a change.

```dart
ArcaneToggleGroup.controlled(
  ariaLabel: 'Topics',
  type: oneTopic ? ToggleGroupType.single : ToggleGroupType.multiple,
  items: [ToggleGroupItem.text('Design'), ToggleGroupItem.text('Research')],
  value: primaryTopic,
  values: topics,
  onChanged: (value) => setState(() => primaryTopic = value),
  onMultiChanged: (values) => setState(() => topics = values),
)
```

#### Restore a virtual list

Use `scrollTop` to open a list at a saved vertical offset in logical pixels. Change the value to move the viewport again. Rebuilding with an unchanged value preserves the current scroll position. The server renders the rows around the requested offset. Flutter uses a dedicated scroll controller so a list inside a longer page moves independently.

```dart
ArcaneVirtualScroll<int>(
  items: records,
  height: 220,
  itemHeight: 52,
  overscan: 2,
  scrollTop: savedOffset,
  onScroll: (value) => savedOffset = value,
  itemBuilder: (_, record, _) => Text('Record $record'),
)
```

Keep `savedOffset` in screen state. The callback reports movement even within a single row. If a shorter result set forces the offset to change, it reports the corrected value once. A programmatic jump does not call the callback. To reset to zero after a search, keep the last position in the widget configuration before changing it. The [gallery](../../showcase/arcane_ui/app/lib/app.dart) updates its navigation buttons when the list reaches or leaves either end. Try **Last record**, filter to records beginning with **2**, then clear the search.

When migrating `VirtualScrollProps<T>`, the CLI preserves the typed builder, `scrollTop`, `onScroll` and `overscan`. Specify a fixed height such as `'220px'` in Jaspr. The shared constructor receives `220`. Keep the item height large enough for enlarged text.

Tab enters the selected tab. Left and Right select the adjacent enabled tab, wrapping at the ends and respecting the reading direction. Home and End select the first and last enabled tabs. Locally managed ArcaneTabs leaves the panel empty when every tab is disabled.

With `ArcaneTabs.controlled`, pressing an enabled tab calls `onChanged` even on a second press. The parent can accept, defer or decline the request. The selected panel remains visible if its tab becomes disabled. Keyboard entry moves to the next enabled tab. An out-of-range index clears the panel. Passing no callback gives the parent sole control. The browser uses a tab list with associated panel markup. Flutter exposes the tab role and selected state to assistive technology.

## Extend an application

**Responsive gallery images.** Open Gallery → Review cover to try an [offline illustration](../../showcase/arcane_ui/app/lib/cover.dart) at two resolutions. Set the width-to-height ratio in advance to reserve space. A custom `mediaChild` replaces the default picture, including the preview and image requests.

```dart
const photo = ArcaneGalleryMedia(
  aspectRatio: 3,
  alt: 'Sunset over a mountain lake',
  src: 'https://example.org/lake.png',
  srcset: 'https://example.org/lake.png 360w, https://example.org/wide.png 1080w',
  thumbHash: 'X0gSOohoh4d/h5eHaH+Z93g=',
);
```

Use your own image URLs and a base64 ThumbHash generated from the same image. A missing or invalid hash leaves the original image available. The [Jaspr adapter](../../packages/arcane_ui_jaspr/lib/src/card_image.dart) emits lazy images with the original srcset and data-thumbhash attributes. The browser selects a candidate. Width descriptors use automatic sizing. Once loading finishes, even if the image failed before hydration, the preview clears. A failed image retains its alternative text.

The [Flutter adapter](../../packages/arcane_ui_flutter/lib/src/card_image.dart) accepts absolute HTTP or HTTPS URLs and image data URIs. Site-relative paths work only on the web. For width descriptors such as 360w, Flutter multiplies the measured width by the device pixel ratio. For density descriptors such as 2x, it uses the ratio directly. It chooses the smallest adequate candidate or the largest available. Use one type of descriptor per set. Mixing the two falls back to src. A density list without a 1x candidate uses src for 1x. Supply an absolute fallback when migrating a list of web paths.

**Gallery captions.** Ascii and Win95 put the title and metadata above the media. NeuComic puts them below. The other preview themes hide the caption and retain the title as the tile's accessible name. A blank title falls back to the image description, then the item number. An empty caption reserves no extra space.

Set `ArcaneGallery.captionPlacement` to `ArcaneGalleryCaptionPlacement.belowMedia` to keep captions visible below the artwork across themes, as in Review cover. The other choices are `aboveMedia` and `hidden`. Leave the property unset to follow the theme. A custom theme can set `galleryCaptionPlacement`.

**Gallery placement.** Open Gallery → Planning board. Drag the handle above a tile, focus it and press Shift with an arrow key, or activate it to reveal directional buttons below the board. Escape or a cancelled gesture discards a drag. The Win95 theme shows an outline until release. Other themes move the tile during the drag. Reset positions restores the layout and stacking order.

The [gallery](../../packages/arcane_ui/lib/src/gallery.dart) uses the measured height of each tile, including captions and actions. Set `dragInset` to control the margin at the board edge and `dragKeyboardStep` to change the distance moved per key press. Defaults are 4 and 16 logical pixels. A tile can overlap its neighbors. Each move brings it forward. In one column only vertical movement is available. If a row fills the board height there is no room to move vertically. Before hydration the browser displays a responsive grid.

Give the gallery a unique `id` and each tile a stable `dragId` to restore offsets when the gallery reopens with the same PlatformServices instance. An unnamed gallery retains offsets only while mounted. Positions stay in memory and are independent of list order. For an ordered list like Review templates, choose `GalleryDragMode.reorder` or supply `onReorder`. Each drag or move button changes the order by one place. Save the callback result in application state for persistence across launches.

**Carousel track classes.** Replace `ArcaneInfiniteCarousel.withClass` with `ArcaneInfiniteCarousel` and give it a stable key such as `const Key('news')`. In the Jaspr host, pass `carouselTrackClasses: const {'news': 'news-track'}` to `ArcaneApp` on both the server and the client. Use a distinct key for each style. Apply decorative CSS to the track. Use animationDuration and resumeDelay for movement so dragging, focus and reduced motion can pause it. Native hosts do not load the stylesheet. Migration stops before writing if it encounters the original withClass constructor.

**Infinite carousel.** Open Gallery → Review highlights for a working example. The layout fits one to three cards according to available width. It stops when all cards fit. Set `animationDuration` to zero for manual movement. Otherwise, a complete loop takes that many seconds. Dragging snaps to the nearest card on release. The `resumeDelay` countdown runs in seconds while the track is eligible to move. Hover, keyboard focus, a hidden track and reduced motion suspend autoplay. The pause button keeps its setting when focus moves away. Hidden cards stay mounted to retain local state and leave the tab order until visible. Use a short list of cards because all are measured to preserve the height of the tallest item.

**Themes.** The [theme matrix](themes.csv) records each preset in four appearance modes. It lists the lowest text and button contrast ratios, logical target sizes, motion durations, responsive columns and insets. The last three columns record the default indicator color, its track and the lowest contrast against the track, card and page. Spinners, rings and bars keep the preferred color when it meets 3 to 1 on all three. Otherwise the theme blends it toward the text color. Explicit colors take precedence. Check custom color pairs on their actual backgrounds. Presets remain in preview until platform and physical-device review. From packages/arcane_ui_theme, run `dart run tool/matrix.dart` after editing a preset. CI runs the same command with `--check`.

Supply an explicit compact policy. An omitted larger width inherits the last specified value. Apply the theme through `Theme(data: paper, child: screen)` and preserve the child key when changing preferences.

```dart
const paper = ArcaneTheme(
  'Paper',
  darkColors: Palette(
    0xff10151e, 0xff1b2330, 0xfff6f0e2,
    0xffb8c6d9, 0xffb1d4ff, 0xff102238,
  ),
  columns: Adaptive(compact: 1, medium: 2, wide: 4),
  inset: Adaptive(compact: 12, medium: 24),
  radii: RadiusConfig.compact(),
  fonts: FontConfig.system(),
  gap: 16,
);
```

Use `paper.preferences(dark: true)` for the dark palette. The high-contrast palette takes precedence if both preferences are selected. Run `validateThemes([paper])` to check every combination of dark, high-contrast and reduced-motion preferences. Include all presets together to catch duplicate selector names. Add custom themes to the application's selector and verification fixtures before relying on their results. Run `dart "$cli" verify-themes` from a generated project or the showcase root. The command checks the resolved adapters and runs the project's verification code and tests. See the [prerequisites](release.md). Check the actual views at 320, 375, 600, 768, 1024, 1440 and 1920 logical pixels, including 160 percent text scaling. Inspect complete focus rings, keyboard behavior and touch targets. See [release checks](release.md) for visual comparisons and device requirements.

Set `targetSize` to the minimum logical width and height needed for buttons. Give the parent enough room for that size. Short labels and icon buttons use the same minimum. A larger control height still takes precedence. The web outline sits outside the control, so leave room around it. Flutter draws the focus ring inside the button to keep it visible in scrolling containers. When the theme ring has less than 3:1 contrast against a filled button, Flutter uses the button foreground for the ring.

### Size an image card

`ArcaneImageCard` defaults to `BoxFit.cover`, which crops the image around its center. Use `contain` to show the entire picture, `fill` to stretch it, `none` to keep its intrinsic size or `scaleDown` to shrink it only when necessary. The image height reserves space above the caption.

Both adapters size `fitWidth` and `fitHeight` to exactly one axis, preserve the aspect ratio and clip any excess equally on both sides. The original Jaspr `.css` getter returns `contain` for these two values. The shared getter preserves that fallback for custom CSS. Use `BoxFit.contain` to keep the earlier visual behavior.

Store the enum name when saving a preference. The shared enum follows Jaspr declaration order. If you stored an index from the two-mode preview, convert 0 to `cover` and 1 to `contain` before upgrading.

### Seed colors, control sizes and transitions

Start with a brand color and generate separate light and dark palettes. This example uses the built-in high-contrast palette. Check each custom palette with `validateThemes` before rendering it.

```dart
const seed = ThemeSeed(primary: 0xff2563eb);
final ocean = ArcaneTheme(
  'Ocean',
  columns: const Adaptive(compact: 1, medium: 2, expanded: 3),
  colors: Palette.fromSeed(seed),
  darkColors: Palette.fromSeed(seed.toDark()),
  controls: const ControlConfig(
    heightMd: 52, heightLg: 60, paddingX: 16, fontSize: 16, labelGap: 10,
  ),
  motion: const MotionConfig(
    fast: MotionTiming(Duration(milliseconds: 90), Easing.easeIn),
    base: MotionTiming(Duration(milliseconds: 180), Easing.easeOut),
  ),
);
final issues = validateThemes([ocean]);
if (issues.isNotEmpty) throw StateError(issues.join('\n'));
```

`PaletteGenerator.generate(seed)` returns the original color roles as ARGB integers. Pass a complete role set to `Palette.fromThemePalette` or use `Palette.fromSeed` to generate it directly. The primary color drives the shared accent. Semantic button fills use their corresponding foreground colors. Check custom secondary fills against the generated text color. The browser falls back to the text color for focus outlines when the ring has less than 3 to 1 contrast against the page or card. Native controls retain Flutter focus handling. CSS shadows and color formatting belong in the web host.

Omit `controls` to preserve preset sizing. With `ControlConfig()`, the requested small, medium and large heights are 32, 40 and 48 logical pixels. Buttons, text fields and selectors honor the theme's minimum target height of at least 44. Controls can grow for labels, multiline content and larger type. The default horizontal padding is 12, the font size is 14 and the field label gap is 8. Jaspr uses root-relative units for text. Flutter uses the system text scaler.

When you supply a control configuration, the theme validator checks all seven reference widths. After subtracting the left and right page insets, the remaining width must fit the minimum target plus both sides of the control padding. For example, a 44 pixel target with 12 pixels of padding on each side needs at least 68 pixels. Test individual labels and controls in their actual containers too.

An explicit `MotionConfig()` selects 100 ms for press, 150 ms for release, 200 ms for centered panels and 300 ms for edge panels. Each timing can use linear, ease, ease-in, ease-out, ease-in-out or bounce. For example, `MotionTiming(Duration(milliseconds: 300), Easing.bounce)` lets panel scale overshoot while opacity stays between zero and one. Without this setting the preset keeps its original timing and ordinary panels open immediately. The command palette animates on opening by default. Set `ArcaneCommand(animate: false, groups: ...)` to skip the entrance. Search receives focus as the panel opens. A reduced-motion theme or system preference suppresses the entrance and press effects.

When migrating, the CLI converts literal pixel lengths and zero for control sizes. It accepts literal nonnegative durations in seconds or milliseconds with an optional standard easing or the Arcane bounce curve `cubic-bezier(0.68, -0.55, 0.265, 1.55)`. It preserves the file for manual review if you use computed values, relative units, custom curves or CSS variables. Resolve those values in the host or supply logical dimensions and typed timings explicitly.

### Typefaces and corners

Use `FontConfig.system()` for the platform sans-serif and monospace fonts. For custom fonts supply one family name per role. For example, `FontConfig(sans: 'Atlas Sans', heading: null, mono: 'Source Code')` uses Atlas Sans for both headings and body text. Bundle the fonts in the native application and declare them in the web host. The theme does not download fonts. A local TextStyle can still override a role. The migration command removes surrounding CSS quotes from simple names and flags font stacks for review.

`RadiusConfig()` sets extra-small, small and medium corners to 4, 6 and 8 logical pixels. Dense uses 2, 4 and 4. Compact uses 2, 4 and 6. Sharp sets all three to zero. Use `RadiusConfig.uniform(5)` for a single size. The CLI can convert a literal such as `'5px'`. Use a logical dimension for relative or computed CSS. The medium radius applies to standard controls and cards. Use `BoxDecoration(borderRadius: Radius.xs)` for a smaller corner. Radius.none stays square. If fonts or radii are supplied they take precedence over the individual font or radius setting.

### Icons and buttons

Use `IconData` for a factory such as `ArcaneIcon.check`. Pass it to `Icon.catalogue` or invoke the factory with a named size to get a glyph for a control. The CLI rewrites direct imports of the original icon helpers as well as their barrel exports.

The migration tool converts `Icon(Icons.check, label: 'Approved')` to `Icon.catalogue(ArcaneIcon.check, label: 'Approved')`. With the original library available, the analyzer checks the factory and its import. Run the migration before removing Arcane Jaspr for automatic icon conversions. Pass the factory itself to Icon.catalogue. Use an optional IconSize and a Color as `tint` for fixed colors. The CLI converts hexadecimal color literals. Resolve CSS variables in the host.

For a standalone meaningful symbol, keep a translated label. For a button that already has a name, omit the icon label so readers announce the action once.

Both adapters include the Lucide font and [license notices](../../packages/arcane_ui_jaspr/lib/fonts/LICENSE.txt). Keep the packages directory from the static Jaspr build when deploying the site. Wrap shared screens in a Theme to install its stylesheet. Flutter loads the package font through its asset manifest. An ArcaneGlyph used directly is decorative. Give the containing control a localized action name.

```dart
Button.primary(
  label: 'Continue',
  icon: ArcaneIcon.arrowRight(size: IconSize.sm),
  iconPosition: ButtonIconPosition.trailing,
  onPressed: nextPage,
)

Button.ghost(
  icon: ArcaneIcon.save(),
  semanticLabel: 'Save note',
  onPressed: saveNote,
)
```

The 1,735 factories cover the 1,663 distinct font code points exposed by the original library. Custom SVG and brand paths remain in the original renderer. Regenerate from the checkout with `dart run packages/arcane_ui_cli/tool/icons.dart` after updating the original icon library and its fonts. Pass `--check` to check the generated source and both font files without modifying them.

### Ascii scenes

Keep `AsciiScheme` and `AsciiPalette` when migrating a scene. The six schemes pair the original twelve light and dark palettes. Use the same scheme for the controls and the scene. For example, to apply the Amber CRT colors inside a screen with a `dark` preference, use the following code.

```dart
Widget sunset(AsciiPicture picture, {required bool dark}) {
  const scheme = AsciiScheme.amber;
  final colors = dark ? scheme.dark : scheme.light;
  return Theme(
    data: scheme.theme.preferences(dark: dark),
    child: AsciiImage(picture, label: 'Sunset over water', palette: colors),
  );
}
```

Use `colors.seed` for individual color roles. Keep `AsciiPalette.variables` and `AsciiStylesheet` in the Jaspr host. The migration command leaves a file that reads those CSS variables unchanged and points to the shared alternatives.

Wrap related effects in one `AsciiMotionScope`. Keep the preferences in screen state and save them through the app's settings service if they should survive a restart. The showcase uses one slider for field speed, pointer displacement, signal time and the character reveal.

```dart
const AsciiMotionScope(
  enabled: true,
  intensity: .5,
  child: AsciiText('Ready'),
)
```

The nearest scope supplies both settings. Intensity ranges from 0.1 to 1 and defaults to 1. Use `enabled: false` to pause playback. A descendant can read the settings with `AsciiMotionScope.of(context)`. A reduced-motion theme disables playback in every scope. Each host also respects the system preference. A paused signal keeps its sample and a paused label shows the final text. The accessible name stays unchanged during the reveal. Fully clipped effects stop advancing and resume without replaying hidden time.

When migrating `AsciiMotion`, choose which screen owns the former global settings before writing the conversion. The CLI flags references to the original class. Keep custom frame callbacks and pointer listeners in the platform adapter and dispose them with their owner. Browser fields use the latest coordinates once per display frame and discard pending movement on release or cancellation.

For standalone artwork, `AsciiField(fitGrid: true, ...)` fits the original 6 by 10 pixel cells to the available area. Fields with an overlay child already use this layout. Pair `AsciiSceneSelect(compact: true, ...)` with an `AsciiButton` using `AsciiAction.compactStep` for a narrow scene picker. Supply an accessible label with `ariaLabel`.

Set `AsciiFrame.verticalPadding` and `cornerColor` to adjust the spacing and corner marks. To animate the corners, supply both `motif` and `alternateMotif`. With motion disabled, both corners show `motif`. Use `AsciiText.style` to style a label throughout its reveal.

Use an AsciiFieldController for each field. Capture returns the last painted grid while mounted and an empty string after disposal. Keep meaningful labels outside decorative glyph runs. The field limits output to 160 columns and 56 rows. The browser reuses an unchanged sampled phase while updating pointer movement, transitions and ripples independently. A paused scene still responds to touch and releases displaced cells after cancellation. Blank and transparent raster conversions preserve their line breaks. On Flutter the [animation boundary](../../packages/arcane_ui_flutter/lib/src/visible_animation.dart) follows the painted layer through translations, scaling and enclosing clips. A scene or chart stops its clock when fully clipped, offstage or outside the physical window. A partially visible scene still moves. When an ancestor disables Flutter tickers, a signal drops its pending wakeup and resumes from the previous sample time. Visibility uses the bounding rectangles of clips. It cannot detect another opaque widget covering the scene.

Pulsing badges, skeletons, spinners and indeterminate bars also pause outside the visible area. On the web the [browser observer](../../packages/arcane_ui_jaspr/lib/src/browser.dart) waits for visible area before starting playback and pauses CSS animations when the document is hidden. The moving bar follows the visibility of its stationary track. Reduced motion keeps the controls static and the status labels remain available.

The adapters reduce scene detail after sustained slow frames. Isolated spikes fade from the count. After 90 consecutive inexpensive samples, the field retries full resolution. Pausing or selecting reduced motion restores full resolution immediately. The browser gives the compositor a hint to isolate the field while it is visible and moving. It removes that hint when the field leaves the viewport, the document is hidden or playback stops. For each rendered sample it checks both the time spent computing the grid and the interval to the next animation callback. This lets it detect delays after the text has changed. Time spent offscreen does not count toward the next frame. The native adapter defers its next display request between lower-rate scene updates and signal samples. Pointer input still repaints the scene. See the [profile procedure](release.md) for frame and grid measurements.

### Host integration

**Renderer extensions.** Declare a constant Slot with a shared data type and render a PlatformSlot with a fallback. The showcase declares `hostMark` and uses a Badge fallback. [Jaspr](../../showcase/arcane_ui/web/lib/screen.dart) registers a small HTML element through webSlots. [Flutter](../../showcase/arcane_ui/native/lib/main.dart) registers a Chip through nativeSlots. Pass the registry to ArcaneApp. Keep the shared data immutable and the host builder free of subscriptions.

**Services.** Define one constant Operation with its input and output types in the app. The gallery's feedbackPulse demonstrates this with a void result. The mobile host registers HapticFeedback.selectionClick. The [browser handler](../../showcase/arcane_ui/web/lib/feedback_web.dart) checks for navigator.vibrate before registering, and its conditional server import omits the operation. The shared gallery checks supports before exposing the action. The user must activate it. An accepted request cannot prove that a physical motor moved.

Return Result.success after a completed operation. Use ServiceStatus.cancelled when a picker closes, permissionDenied after denial, unavailable when hardware or APIs are missing and failure for other errors. Check mounted after awaiting a service. Represent files with metadata and openRead. A browser download and an app-private file have different lifetimes. Never depend on a native path being available on the browser.

Native `Operation.save` and `Operation.store` use the same private `arcane-files` directory under application support. Use `Operation.load` with the original filename. Keep a single filename without a path. On Windows avoid reserved device names, trailing periods or spaces and characters forbidden by the filesystem. A file with the same name as a settings file is independent of that setting.

**Upgrading an earlier preview.** Earlier builds stored attachments beside plugin data in application support. Existing files stay in place. The adapter cannot identify which files belong to the user, so it does not search that directory on load. If your app retained a list of attachment names, check those files against your own records before importing them through `Operation.store`. Preserve the originals until you verify each copy. Never import the whole support directory.

`Operation.online` reports local network availability. Linux uses non-loopback network interfaces so it also works without NetworkManager or system D-Bus. Other native systems use connectivity_plus and the browser uses navigator.onLine. Handle individual request failures even when a connection is present.

**Platform setup.** Supply meaningful camera and photo-library usage descriptions in iOS Info.plist. Review macOS file and network entitlements, signing and Keychain access. Serve browser capture, clipboard and cache functions over HTTPS or loopback. The browser adapter omits secure storage. Configure application-specific schemes and validate incoming links. Custom URL schemes alone do not establish ownership of an HTTPS domain.

### Check a photo before replacing an attachment

The dashboard reads the selected file once and limits the encoded data to 16 MiB. It passes those bytes to `Operation.validateImage` before replacing the preview. The Flutter adapter decodes a small first frame and releases it. The browser decodes a detached image using the same data URL format as `Image.memory`. Browser policies must permit the preview source. Decode support varies by host. An encoded byte limit does not bound the memory needed to display a large image.

If you supply custom services to the showcase, register `Operation.validateImage` with a handler that accepts a Uint8List and returns a successful `Result<void>` only when the host can decode the image. An absent handler makes preview unavailable. The previous selection remains available after a failed decode, a read error or cancellation. Saving uses the checked bytes even if the picker has revoked access.

On Android, call `Operation.recoverImage` once during startup if the host supports it. The adapter normally checks once. During camera capture or photo selection it persists a pending flag. If the process exits before completion, the next launch retries empty results with up to three seconds of added delay while Android finishes scanning the image. A photo, cancellation or explicit error stops retries. A successful null response means no image was available during that window. A late result can still arrive on a subsequent launch. Avoid starting another picker while recovery runs. Both hosts check file lengths before accepting a replacement. Use `SharedFile.checkedRead()` for streaming writes and `bytes()` for bounded previews.
