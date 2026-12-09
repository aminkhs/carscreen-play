# Changelog

All notable changes to this project are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/).

## [1.3.0] - 2026-12-10

### Added
- **+15s quick skip for YouTube & video:**
  - Dedicated **`+15s`** button in the Android Auto top action strip while in browser/YouTube mode (`CarBrowser.seekMedia(15.0)` works on YouTube mobile/desktop, Shorts, and HTML5 video/audio, including Shadow DOM).
  - KHS Lime **`+15`** forward button in Android Auto video mode (`+15s`) and inside the in-car Menu.
  - **`+15s`** pill buttons in the phone browser toolbar, phone browser fullscreen overlay, and phone Media3 video player.
- **KHS / Binusha in-car Menu & Surface redesign:**
  - Categorized Android Auto `MenuScreen` (`Watch & YouTube`, `Browser & Controls`, `Car Display & Tools`) and `DisplaySettingsScreen` (`Layout & Side Card`, `Controls & Safety`) with full-color KHS pastel/lime/ink squircle badge icons (`48dp`) and colored `CarColor` status accents.
  - Redesigned Android Auto home surface with KHS dark canvas, Lime brand pill, and pastel feature badges; updated driving-lock speaker icon to KHS Lime (`#D4FA56`).
- **KHS Persian Landing Page (`site/`):** standalone RTL landing website modeled on the KHS / Binosha Design System with bundled Estedad font, Light/Dark mode toggle, interactive Android Auto head-unit preview (`+15s` live demo, Side Card next to Maps, KHS car menu, Driving Lock), setup guide, safety section, and FAQ.

## [1.2.0] - 2026-12-07

### Added
- **KHS / Binusha Design System redesign** across all phone screens and car-screen overlays: calm off-white canvas (`#F5F5F2`), ink dark feature cards (`#161715`), primary lime CTAs (`#D4FA56`), pastel category cards (Mint, Butter, Sky, Lilac), and Light / Dark / System theme support.
- **Offline Estedad typeface** (OFL-1.1, weights 400–800) bundled in `:core`.
- **Rounded bottom navigation bar** (Home, Car Setup, Videos, Settings) and streamlined 7-module Home Bento grid.
- **Live car-screen layout preview** inside *Android Auto Setup → Car screen display*.
- **Individual permission status pills** (Video library, GPS location, Car speed) with automatic `ON_RESUME` refresh.
- Active-track indicator in the phone player playlist and real filename resolution (`OpenableColumns.DISPLAY_NAME`) for local videos and URLs.

### Fixed
- **Car browser fullscreen stuck view:** switching from browser to video or home now calls `exitFullscreen()`.
- **Car browser renderer crash recovery:** automatically recreates the car WebView and reloads the last URL after `onRenderProcessGone`.
- **Car video replay & error feedback:** tapping Play after `STATE_ENDED` restarts from 0:00; playback exceptions show a `CarToast`.
- **Car media service threading:** `CarMediaService.onGetChildren` now loads phone videos and the saved playlist on `Dispatchers.IO` instead of blocking the main thread.
- **LiveCover & SharedPlayer stability:** synchronized `ImageReader` close against the worker thread; replaced unbounded thumbnail tracking set with a bounded `LruCache` so replayed videos retain cover art.
- **Car browser typing fallback:** `CarBrowser.typeText` now falls back to focusing the visible search/text input if no element is focused.
- **Phone player & ViewModel polish:** pruned temporary subtitle cache files, skipped redundant DataStore saves, moved diagnostics `refresh()` to `Dispatchers.IO`, replaced deprecated `defaultDisplay` APIs, and updated outdated split-screen copy in *Android Auto Setup*.

## [1.1.0] - 2026-12-03

### Added
- **Live video picture in the side card next to Waze / Google Maps** (Android Auto split screen, like Spotify). The card's cover image is replaced with frames of the playing video at 1, 2 (default) or 4 fps, or a still picture. The sound keeps playing.
- The video picture moves automatically: full screen or left / right inside the app, and into the side card when you switch to your navigation app.
- *Side card* setting on the car (*Display settings*) and on the phone (*Android Auto Setup*).

### Safety
- Driving lock also covers the side card. In the public build, live frames are shown only with a GPS reading from the last 15 s at or below 30 km/h; otherwise the card shows a speaker icon.

### Fixed
- Instrumented tests: dashboard scrolling and the new header text.

## [1.0.0] - 2026-11-18

First public release.

### Added
- **Android Auto video screen** (Car App Library, navigation template surface): video player, web browser / YouTube, phone video library, video links (MP4 / MKV / HLS), app playlist and a bundled test video.
- **Android Auto media entry** (Media3 `MediaLibraryService`): browse phone videos and play them with a card next to the map in Android Auto's split screen (sound, still video frame as cover image, controls). It shares one player with the video screen.
- **Driving lock** (always on in the public `github` build): above 30 km/h, measured with the phone's GPS (plus the car's speed sensor when available), the car screen shows only an audio icon while the sound continues. The video returns after 10 s at or below 30 km/h. It fails closed without location permission or with location off.
- **Car screen display settings**, on the car and on the phone: video position (full screen / right / left), width (40–70 %), picture mode (full size / cropped / stretched), browser beside the video, and collapsible control buttons (› / ‹).
- Touch on the car screen (tap, pan-drag, pinch zoom in the browser), car keyboard input into web pages, and desktop-site mode.
- Screenshots of the phone screen and the car screen, saved to `Pictures/CarScreen Play`.
- **Android Auto Setup** page: shows the install source that Android Auto checks, step-by-step setup, permissions and display settings.
- Shared Google / YouTube sign-in between the phone browser and the car browser.
- Build flavors `github` (public, lock always on) and `personal` (lock optional), and release signing through `keystore.properties`.

### Changed
- Google sign-in now happens in the embedded browser (Chrome mobile user agent) instead of a Custom Tab, so the car screen can use the same login.
- Release builds accept only the official Android Auto / Automotive hosts.

### Earlier development versions (0.1 – 0.5, unreleased)
- Phone player (Media3, subtitles, playlists), MediaProjection mirroring lab with an experimental LAN receiver, diagnostics export, and an embedded browser.

[1.3.0]: ../../releases/tag/v1.3.0
[1.2.0]: ../../releases/tag/v1.2.0
[1.1.0]: ../../releases/tag/v1.1.0
[1.0.0]: ../../releases/tag/v1.0.0
