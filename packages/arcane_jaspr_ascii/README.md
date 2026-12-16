# Ascii

Ascii is a standalone character-based renderer for Arcane Jaspr. Use the core
and renderer from the same checkout. See the [showcase and installation example](../../arcane_jaspr_docs/arcane_jaspr_docs_web/content/ascii.md).

```dart
import 'package:arcane_jaspr/arcane_jaspr.dart';
import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart';

ArcaneApp(
  stylesheet: const AsciiStylesheet(),
  brightness: Brightness.dark,
  home: const AsciiNebula(
    child: Column(children: [
      AsciiHeading('HELLO'),
      AsciiText('Welcome to Arcane.'),
      Button(label: 'Explore', href: '/docs'),
    ]),
  ),
)
```

## Composing illustrations

- `AsciiPalette.deepSpace` and `AsciiPalette.porcelain` expose the dark and light colors.
- `AsciiArt` preserves multiline text. Set `label` for a meaningful illustration. Unlabelled art is decorative.
- `AsciiHeading` draws capitals and digits. Other titles use a readable heading.
- `asciiBanner('HELLO', ink: '#@')` returns seven lines of plain text using the same alphabet. The showcase lets you edit and copy a banner.
- `AsciiFrame` supports single, heavy and corner frames. `AsciiDivider` repeats a pattern.
- `AsciiField` renders an `AsciiEffect` with a reproducible seed. Choose a speed multiplier, density from 0 to 1.5, and optional foreground content. `AsciiNebula` selects the two-arm spiral.
- `AsciiGrid.frame` returns runs of equal ink for each row and can run on the server. `AsciiGrid.layers` packs the same glyphs into one multiline string per ink, allowing the browser to reuse a fixed set of text elements.
- `AsciiMotion.enabled` stores the browser preference. A shared display clock targets 20 updates per second for ambient motion and up to 60 while the pointer moves. Text and counters use 100 ms ticks. Hidden tabs and offscreen fields pause. Reduced motion takes priority.

## Scenes and palettes

The showcase has 15 backgrounds and eight smaller patterns. Try `nebula`,
`aurora`, `tide`, `rain`, `terrain`, `bloom`, `meteors`, `blackHole`, `ocean`,
`cybercity`, `dna`, `topography`, `fireflies`, `constellations` or `vortex`.
Use the scene's own pointer response or choose `attract`, `disperse` or
`ripple`. The characters settle when the pointer leaves. Set `strength` to
zero to disable interaction. The grid reduces resolution on slower devices.

```dart
const stylesheet = AsciiStylesheet(scheme: AsciiScheme.deepOcean);
final controller = AsciiFieldController();
final field = AsciiField(
  controller: controller,
  effect: AsciiEffect.ocean,
  interaction: AsciiInteraction.ripple,
  glyphs: AsciiGlyphs.blocks,
  speed: .8,
  density: 1.2,
);
```

Call `controller.capture()` while the field is mounted to get the current
frame as plain text. **Copy Dart** in the showcase exports the selected
field and palette. Every scheme supports light and dark mode. Choose
`original`, `phosphor`, `amber`, `ultraviolet`, `mono` or `deepOcean`.
`AsciiMotion.intensity` persists settings from 0.1 to 1 in the browser.

## Images and plots

Pass row-major RGBA bytes in a `Uint8List` to the converter. Use fixed-width
characters in the ramp, ordered from low to high brightness.

```dart
final picture = AsciiRaster(width, height, pixels).convert(
  columns: 96,
  ramp: ' ░▒▓█',
  color: AsciiImageColor.palette,
);
final image = AsciiImage(picture, label: 'A ringed planet');
```

`AsciiImageColor.original` samples the image colors and `single` uses one ink.
`picture.text` contains the copyable characters. The showcase decodes local
images in the browser and samples at most 640 pixels on the longest side.

`asciiSparkline` scales a series to its range. `asciiWaveform` draws values
from 0 to 1 in Braille. `AsciiRadialMeter` exposes a labelled percentage.
`AsciiSignal` calls a sampler with elapsed seconds while visible and playing.
Provide `history` for an initial plot when motion is off.

The bundled ArcaneMono subset derives from the repository's Hack Regular
and adds fixed-width Braille and stars. See [the license](FONT_LICENSE.txt).
The ArcaneCells display face uses the same 5 × 7 alphabet as `AsciiHeading`.
Documentation titles remain selectable text. Run `python3 tool/build_font.py`
with `fonttools[woff]` to regenerate both faces.

When a field has foreground content, the spiral widens around it and distant
dots remain visible between letters. The motion button in the docs header
and the showcase pause control share the same preference.

## Moving from Ascii 1

For the original paper and ink design, use `arcane_jaspr_minimalism`, replace the
`Ascii` prefix with `Minimalism` (including `MinimalismStylesheet`,
`MinimalismOrbit`, `MinimalismDatum`, `MinimalismText` and `MinimalismReveal`)
and use the `minimalism` stylesheet ID. The original showcase lives at `/minimalism`.

## Checking the showcase

Run `dart analyze` and `dart test` in this package. With the docs build
served locally, run the browser checks from the repository root.

```sh
npm --prefix tool/browser_policy install
(cd tool/browser_policy && npx playwright install chromium)
ARCANE_DOCS_URL=http://127.0.0.1:8163 npm --prefix tool/browser_policy run test:ascii
```

The browser suite checks interactions, keyboard access, WCAG A and AA
rules through 2.1, responsive layouts and eight visual snapshots. The
snapshots use paused scenes and average small regions to tolerate font
rasterization differences. Inspect any `*-actual.png` output before using
`npm --prefix tool/browser_policy run update:ascii` with the same URL.

To repeat the mobile palette test, install WebKit with
`npx playwright install webkit` in `tool/browser_policy` and run
`npm --prefix tool/browser_policy run test:ascii:webkit` from the root
with the same URL.

For a release, check scrolling and scene gestures on a phone. With VoiceOver
or TalkBack, verify that the banner and converted image have short descriptions,
the meter announces its value and the artwork does not interrupt navigation.
