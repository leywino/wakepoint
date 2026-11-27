# Screenshot harness

Renders the main WakePoint screens at 412 × 915 (2× pixel ratio) using the real
widget tree and design system, then writes PNGs to `docs/screenshots/`.

```sh
flutter test tool/screenshots/screenshot_test.dart
```

Google Maps is a platform view. It renders as a blank area in widget tests, so
map visual QA still needs a device or emulator. Everything else (layout,
typography, colors, spacing, states) is real.

The harness lives outside `test/` because headless image rasterization is slow
and should not run in the regular regression suite.
