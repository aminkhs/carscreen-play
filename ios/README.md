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

`Config/CarScreenPlay.entitlements` is intentionally empty so Simulator and local unsigned builds succeed out of the box.

When signing for a physical iPhone with a paid Apple Developer account and an Apple-approved CarPlay profile:
1. Update `CODE_SIGN_ENTITLEMENTS` for your target in `project.yml` (or Xcode Signing & Capabilities) to `Config/CarScreenPlay-CarPlay.entitlements`, which enables `com.apple.developer.carplay-audio` (and optional `com.apple.developer.carplay-maps` when approved).
2. Re-run `xcodegen generate` and select your Development Team.
