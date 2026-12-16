---
title: Ascii
description: Explore interactive character art, convert images to text and try Ascii controls.
layout: kb
landing: true
component: ascii-showcase
pageNav: false
order: 0
---

## 06   Reading a Braille plot

Each Braille character stores eight dots in two columns and four rows. A plot just 30 characters wide can show 60 horizontal samples. The chart above joins the points in order and lists the exact readings below the line.

| Character | Left column | Right column |
| --- | --- | --- |
| ⡇ | Four dots | Empty |
| ⢸ | Empty | Four dots |
| ⣿ | Four dots | Four dots |

> Keep the source values beside a plot. Readers can compare exact numbers and screen readers can skip the artwork.

## 07   Installation

Add the theme and core from the same checkout.

```yaml
dependencies:
  arcane_jaspr:
    path: ../arcane_jaspr
  arcane_jaspr_ascii:
    path: ../arcane_jaspr/packages/arcane_jaspr_ascii
dependency_overrides:
  arcane_jaspr:
    path: ../arcane_jaspr
```

```dart
import 'package:arcane_jaspr/arcane_jaspr.dart';
import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart';

ArcaneApp(
  stylesheet: const AsciiStylesheet(),
  brightness: Brightness.dark,
  home: const AsciiNebula(
    child: Column(children: [
      AsciiHeading('ARCANE'),
      AsciiText('Welcome to the observatory.'),
      Button(label: 'Explore', href: '/docs'),
    ]),
  ),
)
```

## 08   Make a scene

Choose one of 15 backgrounds from the menu above. In **Living illustrations**, try **ocean** with **ripple** or **cybercity** with **disperse**. Move the pointer across the scene and let the characters settle. The speed, density, character set and pointer settings also apply to the header.

**Copy frame** saves the visible characters as plain text. **Copy Dart** gives you the field and stylesheet for your chosen settings. Use the palette menu beside the theme name to try Phosphor green, Amber CRT, Ultraviolet, Monochrome or Deep ocean in either brightness.

In **The alphabet**, enter up to ten letters or digits and choose **Copy art**. Paste into a monospaced editor to keep the seven rows aligned. Use `asciiBanner('HELLO', ink: '#@')` to create lettering in Dart.

The image converter reads files in your browser. Choose a shading set, adjust the column count and try **Invert** for a dark subject on a light background. **Copy image** copies plain text without the colors.

Set `AsciiMotion.intensity = .5` for gentler movement or `AsciiMotion.enabled = false` to pause across visits. The browser’s reduced-motion preference takes priority.

[Read the docs](/docs) · [Explore Minimalism](/minimalism) · [Component catalog](/docs/components-catalog)
