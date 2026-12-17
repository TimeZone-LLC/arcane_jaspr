# arcane_ui_test

Shared behavior scenarios, lifecycle probes and in-memory platform services for Arcane UI adapter tests.

Implement `Driver` with your host test library. Pass it to `dashboardScenario` to exercise the starter project. Use `memoryServices()` for isolated preferences and `probeTree` to verify state identity during reordering.

Use `frameStatistics` to summarize batched host timings between two frame numbers. Pass the frame number observed immediately before the exercise as `afterFrame` and the last observed one as `throughFrame`. Durations and timestamps use microseconds.

This preview targets Dart 3.13. Use matching preview versions across the shared app and hosts. The Windows x64 preview was cross-compiled and exercised under Wine. Native Windows and physical phone verification remain open.
