# Minimalism

A paper-and-ink theme for Arcane Jaspr: proportional reading type, monospace annotations, fine datum rules, and smooth motion. Every Arcane component uses the existing semantic renderer contracts, including forms, navigation, tables, charts, overlays, galleries, and layout primitives.

## Install

For a local checkout, add the package alongside Arcane:

```yaml
dependencies:
  arcane_jaspr:
    path: /path/to/arcane_jaspr
  arcane_jaspr_minimalism:
    path: /path/to/arcane_jaspr/packages/arcane_jaspr_minimalism

dependency_overrides:
  arcane_jaspr:
    path: /path/to/arcane_jaspr
  arcane_jaspr_shadcn:
    path: /path/to/arcane_jaspr/packages/arcane_jaspr_shadcn
```

```dart
import 'package:arcane_jaspr/arcane_jaspr.dart';
import 'package:arcane_jaspr_minimalism/arcane_jaspr_minimalism.dart';

ArcaneApp(
  stylesheet: const MinimalismStylesheet(),
  brightness: Brightness.light,
  home: Column(children: const <Widget>[
    MinimalismDatum(label: 'Runtime', value: 'LIVE'),
    MinimalismText('Every signal, in view.', cursor: true),
    Button(label: 'Inspect'),
  ]),
)
```

The stylesheet ID is `minimalism`; its display name is `Minimalism`. Use the usual Arcane brightness controls for the light paper and dark ink palettes. Reading text and headings use locally available Geist, Inter, or system sans fonts. Controls and annotations use Geist Mono, IBM Plex Mono, Hack, or system monospace. The package makes no external font requests.

## Orbit and reveal

`MinimalismOrbit` gives a composition slowly turning hairline rings and orbiting content. `MinimalismReveal` introduces content when it reaches the viewport. Both are optional: ordinary controls retain short, smooth state transitions.

```dart
const MinimalismOrbit(
  duration: Duration(seconds: 120),
  children: <Widget>[
    Text('Aa'),
    Text('01'),
    Text('+ / :'),
  ],
)

const MinimalismReveal(
  delay: Duration(milliseconds: 120),
  child: Text('A measured entrance.'),
)
```

Both accept `animated`, `classes`, and `key`. Orbit defaults to a 120-second revolution; reveal defaults to a 700-millisecond entrance. Orbit pauses offscreen, in hidden tabs, and during interaction. Reduced-motion preferences and `data-minimalism-motion="off"` stop decorative movement and keep content visible. Include a pause control for continuously moving compositions. Content remains visible in server-rendered pages without JavaScript.

The visual direction follows [ArtCraft](https://getartcraft.com/): warm neutral paper keeps artwork and content prominent; proportional type supports reading; monospace annotations and datum marks preserve the MINIMALISM identity. Slow orbital movement adds depth to a chosen composition, while short eased transitions make controls responsive.

## Text and datum motion

`MinimalismText` accepts `motion` (`MinimalismTextMotion.decode`, `typewriter`, or `none`), `duration`, `delay`, `cursor`, and `classes`. Characters retain their final layout throughout the entrance, so surrounding content stays in place. Unicode graphemes remain intact. Assistive technology receives the complete text once, immediately. The cursor blinks four times and then disappears.

```dart
const MinimalismText(
  'Connection established.',
  motion: MinimalismTextMotion.typewriter,
  duration: Duration(milliseconds: 1200),
  cursor: true,
)

const MinimalismDatum(label: 'Sample window', value: '60 seconds')
```

`MinimalismDatum` draws a flexible horizontal datum between its `label` and optional `value`. Set `animated: false` for a stationary rule. Its plus marks and rule are decorative; the label and value remain ordinary readable text. Both components accept `classes` and a Jaspr `key`; change the key to replay an entrance.

## Component behavior

- Buttons respond with restrained color changes; inputs and selected items use complete outlines and fills.
- Menus and dialogs resolve into view. Sheets and drawers retain directional motion. Cards respond to interaction without moving their descendants.
- Progress fills move smoothly. Indeterminate loading uses changing glyphs, and skeletons pulse only while displayed as loading states.
- Tables, counters, and specification rows use aligned numerals. Structural layouts retain normal document flow and inherit the theme through their children.

All CSS motion respects `prefers-reduced-motion`. Set `data-minimalism-motion="off"` on a containing element to disable CSS motion for that subtree and reveal text immediately. Slot counters also honor the system preference and pause their timers while the document is hidden. Focus indicators remain visible in forced-colors mode.

## Custom surfaces

Use the standard Arcane tokens (`--background`, `--foreground`, `--card`, `--border`, `--input`, `--primary`, and `--muted-foreground`) for application surfaces. `--input` supplies stronger control boundaries; `--minimalism-rule` and `--minimalism-soft-rule` supply decorative rules. Motion uses `--minimalism-duration` and `--minimalism-ease`.

Optional classes are `minimalism-surface` for a square framed surface, `minimalism-label` for compact uppercase metadata, `minimalism-readout` for numeric text, `minimalism-divider` for a horizontal rule, and `minimalism-enter` for a finite opacity entrance. Keep ordinary controls and content in normal document flow; use orbital positioning only inside an `MinimalismOrbit` composition.

The Arcane documentation app includes the `/minimalism` workbench with replay controls and the complete interactive component catalog. Lexicon integrations can offer `MinimalismStylesheet()` as an ordinary `KBStylesheetOption`.
