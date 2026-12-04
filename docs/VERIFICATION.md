# Verification: version 1.1.0 (2026-12-03)

This file records checks that were actually run. No physical phone, Android Auto head unit or car was available.

## Build

- Gradle 9.4.1, AGP 9.2.1, JDK 17, compile / target API 37, minimum API 29.
- `assembleGithubRelease`, `assemblePersonalRelease`: **BUILD SUCCESSFUL** (including lint-vital checks).
- Both release APKs are verified with `apksigner` (v2). Certificate SHA-256 `60f973bfc9d627a4190e3ddb5ac88e6608f01a03fe6f7847984455b71061a9fb`, the same as 1.0.0.

## Unit tests: 28 tests, all passed

`SpeedLockPolicyTest` (7), `CarDisplayTest` (3, including the side-card rate), `CapabilityPolicyTest` (3), `BrowserUrlPolicyTest` (4), `BoundedInputTest` (3), `MirrorProtocolTest` (4), `PlaylistParserTest` (4). The app-module suites pass in both flavors (38 runs in total).

## Instrumented tests (Android 17 AOSP emulator, x86_64): 8 of 8 passed (github flavor)

The emulator was started with `-gpu swiftshader_indirect -feature -HardwareDecoder`. Its host-accelerated video decoders (`c2.goldfish.*`) fail on this machine; Android's software decoders work.

- Dashboard + Android Auto entry points registered (car app service, media browser service).
- Bundled MP4 decodes, pauses and seeks.
- Screen capture consent, frames and stop.
- Browser: JavaScript, navigation, rotation, HTML5 fullscreen, Google sign-in inside the WebView, cookie clearing.
- **Side card (`SideCardInstrumentedTest`)**, connecting with a Media3 `MediaBrowser` the way Android Auto does:
  - Personal flavor (lock off), 2 fps, 7 s of playback: **11 distinct live cover frames** (H.264 bundled clip) and **12** (VP9 clip).
  - GitHub flavor: exactly **one** cover, the speaker icon. The emulator has no GPS reading, so the lock fails closed as designed.

## Not verified (needs a real phone with Android Auto and a car)

- How often Android Auto actually redraws the side card when its cover changes 1–4 times per second.
- The video picture moving between the car screen and the side card when you switch to Waze / Google Maps and back.
- The video screen appearing in the launcher after a KingInstaller install; car-screen rendering, touch, layouts and screenshots.
- The driving lock with real GPS while driving; the car speed sensor.
- Google / YouTube sign-in with a real account.
