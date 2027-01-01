# LG TV Remote — iOS Craft (Apple HIG) Visual Design, Motion & UX Refinement

> Design audit, moodboard, token architecture, and motion specification for `lgcontrolapp` (Flutter).

---

## 1. Baseline UI & Code Audit (`main` @ `d8960c9`)

Before modifying any UI code, all screens, sheets, and theme tokens (`lib/theme/app_theme.dart`, `lib/ui/*.dart`, `lib/main.dart`) were audited:

### Concrete Findings
1. **Single Hardcoded Dark Palette & AI-Slop Accents:**
   - Every widget reads static `AppColors.*` constants directly instead of a theme-aware `ThemeExtension`, making Light and true OLED Dark modes impossible without rewriting widgets.
   - Neon cyan (`#00E5FF`) highlights, colored drop glows (`accentCyanGlow`, `statusConnectedGlow`, `powerRed` blur halos), and heavy `1.5–2.0 px` borders across cards and buttons create visual noise rather than calm tactile precision.
2. **Inconsistent Touch Targets & Ergonomics:**
   - Color quick buttons (`Red`, `Green`, `Yellow`, `Blue`) in `RemoteScreen` render `20×20` dots with no `44×44` minimum touch area, making one-handed thumb taps error-prone.
   - `RemoteScreen` uses fixed sizes (`DpadWidget(size: 240)`, `QuickActionsWidget(buttonSize: 52)`, `MediaControlsWidget(buttonSize: 50)`), risking horizontal crowding on compact viewports (`360×640`) and pushing lower controls below the fold on `375×812`.
3. **Disconnected Motion Language & Missing Reduced-Motion Compliance:**
   - Press states only change border/fill color abruptly (`90–150 ms`) with no subtle tactile press scale.
   - None of the animated containers or status indicators check `MediaQuery.disableAnimationsOf(context)`, violating iOS Reduce Motion accessibility.
4. **Feedback & Hierarchy Gaps:**
   - `TvKeyboardBottomSheet` triggers floating `ScaffoldMessenger` snackbars on every send, which compete with the on-screen keyboard and bottom sheet chrome instead of showing calm inline confirmation.
   - `ConnectionStatusBar` mixes heavy borders and shadows rather than an Apple Live Activity–inspired tonal status pill with clear semantic states (Connected, Connecting, Standby, Pairing, Disconnected, Error).
   - `DiscoverySheet` uses boxy `OutlinedButton`/`ElevatedButton` styles with harsh cyan fills instead of iOS Inset Grouped sections, crisp hairline dividers, and clear primary/tonal/destructive action hierarchy.

---

## 2. Synthesis of the 10 Design & Motion References

| Reference | Principle Applied in `lgcontrolapp` |
| --- | --- |
| **No Slop Design** | Audit and moodboard first (`docs/design-refinement.md`), then centralized tokens, then components and screens, then automated visual/viewport verification. |
| **Design Anti-Slop** | Zero neon cyan/glow halos, zero generic gradients, zero glassmorphism gimmicks, zero heavy borders on every container. |
| **Taste Skill & No Slop UI** | Clean tonal hierarchy inspired by Apple TV Remote, iOS Control Center, and iOS Settings Inset Grouped; strict `4 / 8 / 12 / 16 / 20 px` rhythm and one-handed thumb ergonomics. |
| **Hallmark & Anthropic Skills** | Centralized design tokens (`lib/theme/app_theme.dart`) and motion primitives (`lib/theme/app_motion.dart`), completely decoupled from WebOS/SSDP/WOL services and `TvRemoteController`. |
| **AffectUI** | Crisp tactile micro-interactions, Live Activity status pill (`Connected` / `Connecting` / `Standby` / `Pairing` / `Disconnected` / `Error`), and calm inline feedback in keyboard/discovery sheets without snackbar spam. |
| **UI UX Pro Max** | High-contrast **iOS Light** (`#F2F2F7` / `#FFFFFF`), **iOS Dark** (`#0E0E10` / `#1C1C1E`), and **iOS Dark OLED** (`#000000` / `#141416`); `>= 44×44` touch targets everywhere; explicit `Semantics` labels; distinct primary, tonal, and destructive actions. |
| **Emil Kowalski Skills** | Fast, purposeful motion (`120–240 ms`, strictly `< 300 ms`, `Curves.easeOutCubic`), subtle tactile press scale (`0.96`) paired with `HapticFeedback`, and strict `MediaQuery.disableAnimationsOf(context)` compliance. |
| **Impeccable** | Self-review pass verifying zero overflow across compact mobile viewports (`360×640`, `375×812`), all 3 themes, reduced motion, `flutter analyze` (`No issues found!`), and 100% green `flutter test`. |

---

## 3. Moodboard & Visual Direction

### Product Personality
**iOS Craft TV Remote** — calm, tactile, immediately legible in a dark living room or sunlit room, inspired by Apple TV Remote + iOS Control Center + Settings Inset Grouped.

### Three Intentional Themes (`AppThemeMode`)

| Token | iOS Light | iOS Dark | iOS Dark OLED |
| --- | --- | --- | --- |
| `canvas` | `#F2F2F7` | `#0E0E10` | `#000000` |
| `surface` (Inset Grouped Card) | `#FFFFFF` | `#1C1C1E` | `#141416` |
| `surfaceElevated` | `#F5F5F8` | `#242426` | `#1C1C1E` |
| `control` (Key Surface) | `#E5E5EA` | `#2C2C2E` | `#222226` |
| `controlPressed` | `#D8D8DF` | `#3A3A3C` | `#2E2E33` |
| `divider` (Hairline) | `rgba(60,60,67,0.12)` | `rgba(84,84,88,0.42)` | `rgba(255,255,255,0.10)` |
| `textPrimary` | `#000000` | `#FFFFFF` | `#FFFFFF` |
| `textSecondary` | `#6C6C70` | `#AEAEB2` | `#AEAEB2` |
| `textMuted` | `#8E8E93` | `#8E8E93` | `#8E8E93` |
| `accent` (iOS Blue) | `#007AFF` | `#0A84FF` | `#0A84FF` |
| `success` (Connected) | `#34C759` | `#30D158` | `#30D158` |
| `warning` (Pairing) | `#FF9500` | `#FF9F0A` | `#FF9F0A` |
| `danger` (Power / Error) | `#FF3B30` | `#FF453A` | `#FF453A` |

### Spacing, Radius & Touch Ergonomics
- **Spacing scale:** `4 / 8 / 12 / 16 / 20 px`.
- **Radii:** `20–24 px` grouped surfaces, `16 px` sheets/inputs, `999 px` Live Activity pill and circular remote keys.
- **Touch targets:** Strictly `>= 44×44` logical pixels on every interactive control (including color keys, close icons, and action chips).
- **Responsive fit:** On compact screens (`width < 380` or `height < 700`), spacing and D-Pad diameter adapt smoothly so the full remote remains ergonomic with zero horizontal or vertical overflow.

---

## 4. Motion Language (`lib/theme/app_motion.dart`)

- **Durations:** `fast = 120 ms` (press scale, key highlight), `standard = 180 ms` (status pill transitions, inline feedback reveal), `emphasis = 240 ms` (sheet/state crossfades). All strictly `< 300 ms`.
- **Curve:** `Curves.easeOutCubic` for tactile settles and state transitions.
- **Tactile Press (`TactilePress`):** Scales down subtly to `0.96` on press and springs back on release, paired with semantic `AppHaptics`.
- **Reduced Motion:** `AppMotion.isReduced(context)` reads `MediaQuery.disableAnimationsOf(context)`. When enabled, `AppMotion.duration(context, ...)` returns `Duration.zero` and scale animations snap without motion.

---

## 5. Phased Implementation Plan

1. **Commit 1 (`docs(design)`):** This design audit, moodboard, token table, and motion specification (`docs/design-refinement.md`).
2. **Commit 2 (`feat(theme)`):** Centralized `IosCraftColors` `ThemeExtension`, `AppThemeMode` (`light`, `dark`, `darkOled`), `AppTheme.lightTheme` / `darkTheme` / `darkOledTheme`, and `lib/theme/app_motion.dart` (`AppMotion`, `TactilePress`).
3. **Commit 3 (`feat(ui)`):** iOS Craft redesign across `RemoteScreen`, `ConnectionStatusBar` (Live Activity pill + theme switcher), `PowerButton`, `RemoteButton`, `DpadWidget`, `QuickActionsWidget`, `VolumeControlsWidget`, `MediaControlsWidget`, `TextInputButton` / `TvKeyboardBottomSheet` (inline feedback), `DiscoverySheet` (Inset Grouped), and `LgRemoteApp` (`main.dart`).
4. **Commit 4 (`test(ui)`):** Comprehensive widget tests covering Light/Dark/Dark OLED themes, `MediaQuery` reduced motion, `>= 44×44` touch targets, inline keyboard feedback, and zero-overflow compact mobile viewports (`360×640`, `375×812`).
