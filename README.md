# LG TV Remote (`lgcontrolapp`)

A clean, native-feeling **Flutter** remote control app for **LG webOS Smart TVs**, redesigned with **iOS Craft (Apple HIG)** aesthetics, Light / Dark / Dark OLED themes, and tactile motion with reduced-motion support.

> Built with **Flutter** (Dart SDK `^3.5.4`, compatible with Flutter `3.44+`) and local network communication directly over the LG webOS WebSocket / SSAP protocol — no cloud relay or external backend required.

---

## Features

- **Automatic TV Discovery (SSDP) & Manual Connection**
  - Discovers LG webOS TVs on the local LAN via SSDP (`M-SEARCH`), clearing stale results on refresh.
  - Inset Grouped `DiscoverySheet` with strict IPv4 validation, custom port and `ws`/`wss` scheme support, and inline connection error feedback.
  - Saves paired TVs locally (`shared_preferences`), persists pairing `clientKey`, and automatically clears stale keys on `403` pairing rejection.
- **Full Remote Controls**
  - **Power & Wake-on-LAN:** turn TVs on via Wake-on-LAN (using the saved MAC address) and off/on via `DefaultTvRemoteController.power()`.
  - **Apple TV–style Circular D-Pad:** Up, Down, Left, Right, and OK navigation with tactile press feedback.
  - **Volume & Mute Sync:** real-time volume and mute state bridged from `WebOsClient.volumeStream` to the UI with tabular numerals.
  - **Media & Navigation:** Play/Pause, Rewind, Fast Forward, Stop, Home, Back, Info, Exit, Settings, and Input switching.
  - **Color Quick Buttons:** wired Red, Green, Yellow, and Blue quick-action keys.
  - **Text Input Keyboard:** dedicated dialog for sending text directly to TV search/input fields.
- **iOS Craft (Apple HIG) Design System**
  - Three native themes via `IosCraftColors` `ThemeExtension` with live theme switcher:
    - **Light:** `#F2F2F7` / `#FFFFFF`
    - **Dark:** `#0E0E10` / `#1C1C1E`
    - **Dark OLED:** `#000000` / `#141416`
  - Live Activity–style `ConnectionStatusBar`, grouped controls, and `>= 44×44` touch targets.
  - `TactilePress` + `AppHaptics` animations (`< 300ms`, `Curves.easeOutCubic`) respecting `MediaQuery.disableAnimationsOf(context)`.
- **Offline Mock Mode & Protocol Hardening**
  - `MockTvClient` and mock WebSocket server helpers for local UI testing without a physical TV.
  - Proper subscription, `HttpClient`, and pointer socket lifecycle cleanup to prevent leaks and concurrent socket races.

---

## Project Structure

```text
lib/
├── client/        # TvClient abstraction, WebOsTvClient, and MockTvClient
├── controllers/   # DefaultTvRemoteController state & command orchestration
├── core/          # Constants, SHA-256 helper, shared interfaces
├── models/        # TvDevice, DiscoveredTv, TvKey, TvVolume, connection states
├── services/      # WebOsClient (WS/SSAP), SSDP discovery, Wake-on-LAN, DeviceStorage
├── theme/         # IosCraftColors (Light/Dark/OLED), AppMotion, TactilePress, AppHaptics
└── ui/            # RemoteScreen, DpadWidget, DiscoverySheet, Volume/Media/QuickActions
docs/
├── architecture.md       # System architecture & layers
├── design-refinement.md  # iOS Craft audit, moodboard, tokens & motion spec
└── protocol_webos.md     # LG webOS SSAP / WebSocket protocol notes
test/              # Unit, security audit, controller, mock server & UI widget tests
```

---

## Getting Started

### Prerequisites

- **Flutter SDK** (`>= 3.44` recommended; Dart `^3.5.4`)
- An **LG webOS TV** on the same local network (for real hardware control) — or run in mock mode / tests without hardware

### Run Locally

```bash
flutter pub get
flutter run
```

### Run Using Docker (no local Flutter install needed)

```bash
docker run --rm -v "$PWD":/app -w /app ghcr.io/cirruslabs/flutter:stable \
  bash -lc "flutter pub get && flutter analyze && flutter test"
```

---

## Verification & Quality

Verified on `main` (`1438e91`):

- `flutter analyze`: **No issues found!**
- `flutter test`: **131/131 passing** (unit, protocol handshake, security audit, controller, mock server, Light/Dark/OLED themes, reduced motion, touch targets, and zero overflow on `360×640` and `375×812` viewports).

### Limitations

- Protocol, pairing (`403` key invalidation), Wake-on-LAN, and UI flows are tested against mocks and headless widget tests; end-to-end validation on a physical LG webOS TV on a real LAN is still required.
- Legacy screenshots in `screenshots/` predate the iOS Craft redesign (PR `#15`) and can be refreshed on a connected device/emulator.

---

## Documentation

- [Architecture](docs/architecture.md)
- [LG webOS Protocol Reference](docs/protocol_webos.md)
- [iOS Craft Design & Motion Spec](docs/design-refinement.md)

---

## Recent Milestones

- **PR `#12`:** Flutter `3.44+` `ThemeData` compatibility (`CardThemeData` / `DialogThemeData`), stale discovery cleanup, and `.withOpacity()` migration.
- **PR `#13`:** Honor custom `device.port` and `ws`/`wss` scheme, preserve handshake error state, clear stale `clientKey` on `403`, and clean up socket/subscription/`HttpClient` leaks.
- **PR `#14`:** Fix `power()` toggle initialization and Wake-on-LAN targeting, bridge `volumeStream` to UI, wire Red/Green/Yellow/Blue buttons, and harden `DiscoverySheet` IPv4 validation.
- **PR `#15`:** Complete iOS Craft (Apple HIG) visual redesign, Light/Dark/OLED themes, motion primitives, and accessibility/responsive test coverage.
