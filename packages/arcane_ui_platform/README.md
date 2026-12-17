# arcane_ui_platform

Typed service requests, capability discovery, file streams and lifecycle events for shared Arcane UI applications.

Create a constant `Operation<I, O>` in shared code and register it on a `PlatformServices` instance in each supporting host. Check `supports` before calling and handle cancellation separately from failure. Read large files with `SharedFile.openRead()`.

Use `Operation.secureWrite` for a protected key and value, `Operation.secureRead` to retrieve it and `Operation.secureDelete` to remove just that entry. Check the result status before interpreting a null value. Hosts without protected storage return `ServiceStatus.unavailable`. Avoid falling back to ordinary preferences for private data.

This preview targets Dart 3.13. Use matching preview versions across the shared app and hosts. The Windows x64 preview was cross-compiled and exercised under Wine. Native Windows and physical phone verification remain open.
