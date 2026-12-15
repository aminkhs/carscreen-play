# CarScreen Play for iOS & Apple CarPlay

Native Swift / SwiftUI iOS 17+ and Apple CarPlay counterpart of `CarScreen Play`, styled with the **KHS / Binosha Design System** (`#D4FA56` Lime, `#161715` Ink, `#F5F5F2` Canvas, pastel Bento cards, and bundled `Estedad` fonts).

## Schemes & Build Variants

| Scheme | Bundle ID | Display Name | Driving Lock |
| --- | --- | --- | --- |
| `CarScreenPlay` | `com.cartvlab.ios` | `CarScreen Play` | Enforced (`DRIVING_LOCK` Swift flag, 30 km/h) |
| `CarScreenPlayPersonal` | `com.cartvlab.ios.personal` | `CarScreen Personal` | Optional toggle (off by default) |

## Generate & Run in Xcode / Simulator

```bash
cd ios
xcodegen generate
open CarScreenPlay.xcodeproj
```

1. Select `CarScreenPlay` or `CarScreenPlayPersonal` and run on an iOS Simulator (e.g., `iPhone 17`).
2. In Simulator, open **I/O → External Displays → CarPlay** to inspect the `CarPlaySceneDelegate` (`Videos`, `Now Playing` with `+15s`, and `Display`).

## Run Unit Tests

```bash
xcodebuild test \
  -project CarScreenPlay.xcodeproj \
  -scheme CarScreenPlay \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' \
  CODE_SIGNING_ALLOWED=NO
```

## Real iPhone + CarPlay Entitlements

`Config/CarScreenPlay.entitlements` is intentionally empty so Simulator and Free Personal Team iPhone builds compile and run out of the box.

> **Why doesn't the app icon appear on a physical car's CarPlay screen with a Free Personal Apple ID?**
> Apple strictly requires an approved CarPlay entitlement in your provisioning profile for iOS to display any app on a car's CarPlay head unit. (The old iOS 26.4 loophole used by apps like APTV was patched by Apple in newer iOS updates such as iOS 27.2.)

When signing with a paid Apple Developer account and an Apple-approved CarPlay profile (`https://developer.apple.com/contact/carplay/`):
1. For **CarPlay Video (iOS 26.4+)** (`CPPlaybackConfiguration.video` + AirPlay video-in-car while parked): set `CODE_SIGN_ENTITLEMENTS` to `Config/CarScreenPlay-CarPlay-Video.entitlements` (`com.apple.developer.carplay-video`).
2. Or for **CarPlay Audio + Live Side Card** only: set `CODE_SIGN_ENTITLEMENTS` to `Config/CarScreenPlay-CarPlay.entitlements` (`com.apple.developer.carplay-audio`). *(Apple forbids combining `carplay-video` and `carplay-audio` in the same binary on iOS 26.3+.)*
3. Re-run `xcodegen generate` and select your paid Development Team.
