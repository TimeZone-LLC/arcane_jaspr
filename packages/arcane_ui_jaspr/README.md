# arcane_ui_jaspr

Jaspr adapter for shared Arcane UI widgets with HTML rendering, hydration, browser services and responsive layout.

Return `ArcaneApp(child: screen)` from a Jaspr client component. Use `webSlots()` for DOM-specific controls. Make the first server and client builds deterministic. Access browser services after hydration from user interactions.

This preview targets Dart 3.13. Use matching preview versions across the shared app and hosts. The Windows x64 preview was cross-compiled and exercised under Wine. Native Windows and physical phone verification remain open.
