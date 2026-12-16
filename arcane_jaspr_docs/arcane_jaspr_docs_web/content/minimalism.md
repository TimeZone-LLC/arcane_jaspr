---
title: Minimalism
description: Paper, ink, fine datum lines, and smooth orbital and text motion.
layout: kb
landing: true
component: minimalism-showcase
pageNav: false
order: 0
---

## Installation

Minimalism is a renderer package for Arcane Jaspr. Add the core and theme packages to a Jaspr project using local checkout paths:

```yaml
dependencies:
  arcane_jaspr:
    path: ../arcane_jaspr
  arcane_jaspr_minimalism:
    path: ../arcane_jaspr/packages/arcane_jaspr_minimalism

dependency_overrides:
  arcane_jaspr:
    path: ../arcane_jaspr
  arcane_jaspr_shadcn:
    path: ../arcane_jaspr/packages/arcane_jaspr_shadcn
```

Import the theme and pass `MinimalismStylesheet` to the application root. Existing Arcane buttons, forms, tables, menus, dialogs, and layouts use the theme automatically.

```dart
import 'package:arcane_jaspr/arcane_jaspr.dart';
import 'package:arcane_jaspr_minimalism/arcane_jaspr_minimalism.dart';

ArcaneApp(
  stylesheet: const MinimalismStylesheet(),
  brightness: Brightness.light,
  home: const Column(
    children: <Widget>[
      MinimalismDatum(label: 'PROJECT', value: 'READY'),
      MinimalismText('A precise place to begin.'),
      Text('Build with the existing Arcane component API.'),
    ],
  ),
)
```

## Paper and ink

Warm neutral surfaces and fine rules keep content prominent. Headings and reading text use proportional type; controls, annotations, and numeric readouts retain the monospace character. The visual and motion reference is [ArtCraft](https://getartcraft.com/).

`Brightness.light` uses the paper palette. `Brightness.dark` uses the ink palette. Keep the selected brightness in application state and rebuild `ArcaneApp` when a toggle changes it. Theme selection does not require separate component trees or custom control implementations.

```dart
ArcaneApp(
  stylesheet: const MinimalismStylesheet(),
  brightness: darkMode ? Brightness.dark : Brightness.light,
  home: Button.secondary(
    label: darkMode ? 'Use paper' : 'Use ink',
    onPressed: () => setState(() => darkMode = !darkMode),
  ),
)
```

## Orbit and reveal

`MinimalismOrbit` creates a slow moving composition of hairline rings and orbiting children. It accepts `children`, `duration` (120 seconds by default), `animated`, and `classes`. Empty children produce decorative marks. Use it for a deliberate focal point, with a pause control beside the composition.

```dart
const MinimalismOrbit(
  children: <Widget>[Text('Aa'), Text('01'), Text('+ / :')],
)
```

`MinimalismReveal` introduces its child once it enters the viewport. Its defaults are a 700-millisecond duration and no delay. Small delays let related items arrive in sequence.

```dart
const MinimalismReveal(
  delay: Duration(milliseconds: 120),
  child: Text('A measured entrance.'),
)
```

Both components accept `animated: false` and a `key`. Change the key to replay a reveal. Orbit pauses while offscreen, while the tab is hidden, and during interaction. Reduced motion reveals content immediately. Server-rendered content remains visible without JavaScript.

## Text motion

`MinimalismText` supports a character decode, a typewriter reveal, or static text. Choose a short duration for interface labels and a longer one for a page introduction. Keep long reading passages as ordinary `Text`.

```dart
const MinimalismText(
  'Connection established.',
  motion: MinimalismTextMotion.decode,
  duration: Duration(milliseconds: 900),
)

const MinimalismText(
  'Waiting for the next command.',
  motion: MinimalismTextMotion.typewriter,
  duration: Duration(milliseconds: 1400),
  delay: Duration(milliseconds: 150),
  cursor: true,
)
```

| Property | Default | Purpose |
| --- | --- | --- |
| `motion` | `MinimalismTextMotion.decode` | `decode`, `typewriter`, or `none` |
| `duration` | `900 ms` | Reveal duration |
| `delay` | `Duration.zero` | Time before the reveal begins |
| `cursor` | `false` | Show the terminal cursor |
| `classes` | `null` | Add a CSS class to the text specimen |

## Datum lines

`MinimalismDatum` places a label and optional value on a ruled line. Use it for section markers, metadata, status summaries, and measurements. Its line draws into place when animated.

```dart
const MinimalismDatum(label: 'RENDERER', value: 'MINIMALISM')
const MinimalismDatum(label: 'SECTION 03 / INPUTS')
const MinimalismDatum(label: 'STATUS', value: 'READY', animated: false)
```

## Component motion

The stylesheet applies its motion language to the shared Arcane component families. Controls respond to hover, focus, selection, and press; disclosure and overlay surfaces enter when opened; progress and loading components retain their state-specific motion. The component lab above contains every live demo in the documentation registry, with the same state and event handling used by other themes.

Use [the component catalog](/docs/components-catalog) for the full public surface and the component pages for properties and examples. Pick Minimalism in the header to view any component page with this theme.

## Selection controls

Checkboxes use a drawn check that scales with `ComponentSize.sm`, `md`, or `lg`. Menu and combobox selection marks use the same geometry without depending on an icon font. Radio choices retain a circular indicator, while switches use a square thumb whose position communicates the current state.

Use a control's `label` for visible text and `description` for supporting text where available. A switch placed beside an existing label can use `ariaLabel` without rendering a second copy. Disabled controls remain visibly distinct and do not receive keyboard focus.

The checkbox and switch examples in the component lab include all three sizes, checked and unchecked states, and disabled choices. The dropdown and context-menu examples include selectable and disabled items.

## Reduced motion

Minimalism respects `prefers-reduced-motion: reduce`: text appears immediately and decorative movement stops. Use `MinimalismTextMotion.none` and `MinimalismDatum(animated: false)` when a particular element should always remain still. The specimen pause control above demonstrates these static forms without changing your system preference.

To suppress CSS motion within a region, set `data-minimalism-motion="off"` on its container. Timer-driven components such as `ArcaneSlotCounter` follow the system reduced-motion preference and page visibility; use their own controls to pause them. Keep important content in the document even when an animation has not run, and do not rely on motion to communicate success or failure.

## Arcane Lexicon

Pass the same stylesheet to a documentation site. Minimalism includes the document typography, navigation, search, and datum styling; no separate knowledge-base renderer is required.

```dart
import 'package:arcane_jaspr_minimalism/arcane_jaspr_minimalism.dart';
import 'package:arcane_lexicon/arcane_lexicon.dart';

await KnowledgeBaseApp.create(
  config: const SiteConfig(
    name: 'Project documentation',
    contentDirectory: 'content',
    themeToggleEnabled: true,
    defaultTheme: KBThemeMode.light,
  ),
  stylesheet: const MinimalismStylesheet(),
)
```
