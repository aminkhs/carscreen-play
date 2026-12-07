# Verification: version 1.2.0 (2026-12-07)

This file records checks that were actually run. No physical phone, Android Auto head unit or car was available.

## Build

- Gradle 9.4.1, AGP 9.2.1, JDK 17, compile / target API 37, minimum API 29.
- `assembleGithubRelease`, `assemblePersonalRelease`: **BUILD SUCCESSFUL** (including lint-vital checks).
- Both release APKs are verified with `apksigner` (v2). Certificate SHA-256 `60f973bfc9d627a4190e3ddb5ac88e6608f01a03fe6f7847984455b71061a9fb`, the same as 1.0.0 and 1.1.0.

## Unit tests: all passed

`SpeedLockPolicyTest`, `CarDisplayTest`, `CapabilityPolicyTest`, `BrowserUrlPolicyTest`, `BoundedInputTest`, `MirrorProtocolTest`, `PlaylistParserTest` — passed across both flavors (`testGithubDebugUnitTest`, `testPersonalDebugUnitTest`) and all library modules (`testDebugUnitTest`).

## Instrumented tests (Android 17 AOSP emulator, x86_64): 8 of 8 passed (github flavor)

The emulator was started with `-gpu swiftshader_indirect -feature -HardwareDecoder`.

- Dashboard (KHS / Binusha redesign) + Android Auto entry points registered (car app service, media browser service).
- Bundled MP4 decodes, pauses, seeks, and handles rotation.
- Screen capture consent, frames, rotation, and clean teardown.
- Browser: JavaScript, navigation, rotation, HTML5 fullscreen, Google sign-in inside the WebView, cookie clearing.
- Side card (`SideCardInstrumentedTest`): driving lock fails closed to the speaker cover without GPS on the public build.
- Visual verification: screenshots captured and inspected for Home, Android Auto Setup, Car Screen Display, Watch Videos, and Settings.

## Not verified (needs a real phone with Android Auto and a car)

- How often Android Auto actually redraws the side card when its cover changes 1–4 times per second.
- The video picture moving between the car screen and the side card when you switch to Waze / Google Maps and back.
- The video screen appearing in the launcher after a KingInstaller install; car-screen rendering, touch, layouts and screenshots.
- The driving lock with real GPS while driving; the car speed sensor.
- Google / YouTube sign-in with a real account.
