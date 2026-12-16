import 'package:arcane_jaspr/arcane_jaspr.dart';

import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart';

AsciiScheme currentAsciiScheme() => AsciiScheme.original;
ArcaneStylesheet resolveDemoStylesheet(
  ArcaneStylesheet? parentStylesheet, {
  required Map<String, ArcaneStylesheet> shadcnStylesheets,
  required Map<String, ArcaneStylesheet> neonStylesheets,
  required Map<String, ArcaneStylesheet> neubrutalismStylesheets,
  required Map<String, ArcaneStylesheet> win95Stylesheets,
  required ArcaneStylesheet asciiStylesheet,
  required ArcaneStylesheet minimalismStylesheet,
  required ArcaneStylesheet fallbackStylesheet,
}) => parentStylesheet ?? fallbackStylesheet;

Brightness resolveDemoBrightness(Brightness fallbackBrightness) =>
    fallbackBrightness;
