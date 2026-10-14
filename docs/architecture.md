# System Architecture & Multi-Agent Interface Specification

## 1. System Overview & Architecture Goals

The `lg_remote_control` application is a high-performance, resilient Flutter application designed to control LG webOS Smart TVs (specifically targeting **webOS 6.x** on the **LG OLED48C1PSA**).

### 1.1 Multi-Agent Decomposition
The project is engineered through a distributed 4-agent division of labor:

```
+-----------------------------------------------------------------------------------+
|                        Agent A: Protocol & Architecture                           |
|  - WebOS 6.x protocol specification (docs/protocol_webos.md)                      |
|  - Architectural contracts & interface specifications (docs/architecture.md)       |
+-----------------------------------------+-----------------------------------------+
                                          |
            +-----------------------------+-----------------------------+
            |                                                           |
            v                                                           v
+-----------------------+                                   +-----------------------+
|      Agent B: UI      |                                   |  Agent C: Connectivity|
|  - Flutter Screens    |                                   |  - WSS TLS Client     |
|  - Remote Controls    | <===== [ Reactive Contracts ] === |  - Pointer Channel    |
|  - Virtual Touchpad   |        (ITvStateController)       |  - SSDP Discovery     |
|  - Favorites / Inputs |                                   |  - Wake-on-LAN        |
+-----------+-----------+                                   +-----------+-----------+
            |                                                           |
            +-----------------------------+-----------------------------+
                                          |
                                          v
+-----------------------------------------------------------------------------------+
|                           Agent D: Quality Assurance (QA)                         |
|  - Offline Mock WebOS Server (TLS + SSAP + Pointer socket)                        |
|  - Protocol codec unit tests (WoL, SSDP, SSAP framing, Pointer text protocol)     |
|  - Widget tests, integration tests, contract compliance verification              |
+-----------------------------------------------------------------------------------+
```

### 1.2 Core Architectural Principles
1. **Unidirectional Data Flow**: State flows down from `TvStateController` to UI widgets as immutable state objects; user intents flow up as asynchronous commands.
2. **Strict Layer Decoupling**: Agent B (UI) interacts solely through abstract interfaces. It has zero knowledge of WebSockets, sockets, SSL certificates, or JSON wire framing.
3. **Offline Testability**: Agent D can run full end-to-end integration tests without physical hardware via an in-process mock WebOS server.
4. **Deterministic Concurrency**: Pointer movements and remote button presses are queued through a single-writer FIFO pipe, avoiding overlapping WebSocket frame corruption.

---

## 2. Domain Models & Data Contracts

All agents must share the identical data models defined below.

```dart
// lib/domain/models/tv_device.dart

enum ConnectionStatus {
  disconnected,
  discovering,
  connecting,
  pairingPrompt,
  connected,
  error,
}

enum TvPowerState {
  unknown,
  active,
  standby,
  screenOff,
}

class TvDevice {
  final String host;
  final String name;
  final String model;
  final String mac;

  const TvDevice({
    required this.host,
    this.name = 'LG TV',
    this.model = 'OLED48C1PSA',
    this.mac = '',
  });

  TvDevice copyWith({
    String? host,
    String? name,
    String? model,
    String? mac,
  }) {
    return TvDevice(
      host: host ?? this.host,
      name: name ?? this.name,
      model: model ?? this.model,
      mac: mac ?? this.mac,
    );
  }

  Map<String, dynamic> toJson() => {
    'host': host,
    'name': name,
    'model': model,
    'mac': mac,
  };

  factory TvDevice.fromJson(Map<String, dynamic> json) => TvDevice(
    host: json['host'] as String? ?? '',
    name: json['name'] as String? ?? 'LG TV',
    model: json['model'] as String? ?? 'OLED48C1PSA',
    mac: json['mac'] as String? ?? '',
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TvDevice &&
          runtimeType == other.runtimeType &&
          host == other.host &&
          mac == other.mac;

  @override
  int get hashCode => host.hashCode ^ mac.hashCode;
}

class TvApp {
  final String id;
  final String title;
  final String? iconUrl;
  final bool isFavorite;

  const TvApp({
    required this.id,
    required this.title,
    this.iconUrl,
    this.isFavorite = false,
  });

  TvApp copyWith({
    String? id,
    String? title,
    String? iconUrl,
    bool? isFavorite,
  }) {
    return TvApp(
      id: id ?? this.id,
      title: title ?? this.title,
      iconUrl: iconUrl ?? this.iconUrl,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}

class TvInput {
  final String id;
  final String label;
  final bool connected;
  final String appId;
  final String? osdName;

  const TvInput({
    required this.id,
    required this.label,
    required this.connected,
    required this.appId,
    this.osdName,
  });

  String get displayName => (osdName != null && osdName!.isNotEmpty) ? osdName! : label;
}

class VolumeState {
  final int volume;
  final bool isMuted;
  final int maxVolume;
  final String soundOutput;

  const VolumeState({
    this.volume = 0,
    this.isMuted = false,
    this.maxVolume = 100,
    this.soundOutput = 'tv_speaker',
  });
}

class PictureSettings {
  final int contrast;
  final int backlight;
  final int brightness;
  final int color;

  const PictureSettings({
    this.contrast = 85,
    this.backlight = 100,
    this.brightness = 50,
    this.color = 50,
  });

  PictureSettings copyWith({
    int? contrast,
    int? backlight,
    int? brightness,
    int? color,
  }) {
    return PictureSettings(
      contrast: contrast ?? this.contrast,
      backlight: backlight ?? this.backlight,
      brightness: brightness ?? this.brightness,
      color: color ?? this.color,
    );
  }
}
```

---

## 3. Agent C: Connectivity & Infrastructure Contract

Agent C owns network transport, device discovery, security validation, and SSAP protocol execution.

### 3.1 Interface Specifications

```dart
// lib/domain/services/i_webos_client.dart

abstract class IWebOSClient {
  /// Stream of connection lifecycle events.
  Stream<ConnectionStatus> get statusStream;

  /// Whether client is currently authenticated and ready for SSAP requests.
  bool get isConnected;

  /// Currently connected device metadata.
  TvDevice? get currentDevice;

  /// Connect and authenticate with the TV.
  /// If [clientKey] is omitted, executes first-time pairing handshake.
  Future<void> connect(
    String host, {
    String? clientKey,
    Duration timeout = const Duration(seconds: 90),
  });

  /// Disconnects main SSAP channel and secondary pointer channel.
  Future<void> disconnect();

  /// Issues an SSAP request envelope and returns the parsed payload.
  Future<Map<String, dynamic>> request(
    String uri, [
    Map<String, dynamic> payload = const {},
    Duration timeout = const Duration(seconds: 15),
  ]);

  /// Subscribes to an SSAP push notification stream.
  Stream<Map<String, dynamic>> subscribe(String uri);

  /// Unsubscribes an existing subscription.
  Future<void> unsubscribe(String subscriptionId);

  /// Low-latency pointer input channel.
  IPointerChannel get pointer;
}
```

```dart
// lib/domain/services/i_pointer_channel.dart

abstract class IPointerChannel {
  /// Whether pointer socket is connected and verified.
  bool get isReady;

  /// Emulates pressing a physical Magic Remote button.
  /// Protocol: "type:button\nname:<buttonName>\n\n"
  Future<void> sendButton(String buttonName);

  /// Emulates moving the on-screen Magic Remote cursor.
  /// Protocol: "type:move\ndx:<dx>\ndy:<dy>\ndown:<0|1>\n\n"
  Future<void> movePointer(int dx, int dy, {bool isDown = false});

  /// Emulates clicking the center wheel/OK button.
  /// Protocol: "type:click\n\n"
  Future<void> click();

  /// Emulates scrolling the physical center wheel.
  /// Protocol: "type:scroll\ndx:<dx>\ndy:<dy>\n\n"
  Future<void> scroll(int dx, int dy);

  /// Preflight health check ping to ensure input socket is live.
  Future<void> checkLive();

  /// Closes the pointer socket.
  Future<void> close();
}
```

```dart
// lib/domain/services/i_ssdp_discovery.dart

abstract class ISsdpDiscovery {
  /// Broadcasts SSDP M-SEARCH packet and streams discovered TV devices.
  Stream<TvDevice> discover({
    Duration timeout = const Duration(seconds: 4),
  });
}
```

```dart
// lib/domain/services/i_wake_on_lan.dart

abstract class IWakeOnLan {
  /// Transmits 102-byte Wake-on-LAN magic packet over UDP broadcast (port 9).
  Future<void> wake(String macAddress, {String? targetHost});
}
```

```dart
// lib/domain/repositories/i_tv_config_repository.dart

abstract class ITvConfigRepository {
  Future<TvDevice?> loadConfig();
  Future<void> saveConfig(TvDevice device);
  Future<String?> loadClientKey(String host);
  Future<void> saveClientKey(String host, String clientKey);
  Future<void> deleteClientKey(String host);
  Future<String?> loadCertificatePin(String host);
  Future<void> saveCertificatePin(String host, String sha256Fingerprint);
  Future<void> deleteCertificatePin(String host);
  Future<List<String>> loadFavorites();
  Future<void> saveFavorites(List<String> appIds);
}
```

---

## 4. Agent B: UI & State Management Contract

Agent B owns UI widgets, themes, user flows, and consumes the `ITvStateController`.

### 4.1 State Management Facade (`ITvStateController`)

Agent C provides, or Agent B creates, a state controller exposing high-level reactive state:

```dart
// lib/domain/controllers/i_tv_state_controller.dart

abstract class ITvStateController {
  // State ValueNotifiers / Streams for reactive UI rebuilding
  ValueNotifier<ConnectionStatus> get status;
  ValueNotifier<TvDevice?> get activeDevice;
  ValueNotifier<VolumeState> get volume;
  ValueNotifier<TvPowerState> get powerState;
  ValueNotifier<String> get foregroundAppId;
  ValueNotifier<String> get foregroundAppTitle;
  ValueNotifier<List<TvApp>> get installedApps;
  ValueNotifier<List<TvApp>> get favoriteApps;
  ValueNotifier<List<TvInput>> get externalInputs;
  ValueNotifier<PictureSettings> get pictureSettings;
  ValueNotifier<String?> get errorMessage;

  // Power & Connectivity Actions
  Future<void> connect(TvDevice device);
  Future<void> disconnect();
  Future<void> powerToggle(); // WOL if off, system/turnOff if on
  Future<void> forgetDevice();

  // Navigation & Button Actions
  Future<void> pressButton(String buttonName);
  Future<void> sendHome(); // Executes Clean Home Navigation sequence
  Future<void> movePointer(int dx, int dy);
  Future<void> clickPointer();

  // Media & Audio Actions
  Future<void> setVolume(int level);
  Future<void> stepVolume(bool up);
  Future<void> toggleMute();
  Future<void> mediaControl(String command); // play, pause, stop, rewind, fastForward

  // App & Input Switching
  Future<void> launchApp(String appId);
  Future<void> switchInput(String inputId);
  Future<void> toggleFavorite(String appId);

  // Keyboard / IME
  Future<void> sendText(String text);
  Future<void> enterKey();

  // Picture Calibration
  Future<void> applyPictureSettings(PictureSettings settings);
}
```

### 4.2 Screen Specifications for Agent B

1. **`RemoteScreen` (Primary D-Pad & Control Canvas)**:
   - D-Pad directional cross (`UP`, `DOWN`, `LEFT`, `RIGHT`) with prominent center `OK` button (`click()`).
   - Function keys: `HOME`, `BACK`, `MENU`, `EXIT`.
   - Audio card: Master slider (`0..100`), mute toggle button, `+` and `-` steppers.
   - Channel rockers: `CHANNELUP`, `CHANNELDOWN`.
   - Media transport bar: Rewind, Play, Pause, Stop, Fast Forward.
   - Color button row: Red, Green, Yellow, Blue.
2. **`TouchpadScreen` (Virtual Magic Remote Surface)**:
   - Full gesture canvas detecting pan/drag movements.
   - Calculates relative $dx, dy$ deltas, scaled and clamped to $[-80, 80]$.
   - Single tap fires `click()`.
   - Displays real-time pointer status indicator ("Remote ready" vs "Connecting").
3. **`AppLauncherScreen` & Favorites**:
   - Grid view displaying installed apps (`com.webos.applicationManager/listLaunchPoints`).
   - Highlighting pinned favorites (e.g. Netflix, YouTube, Prime Video, Disney+).
   - Long-press to toggle favorite status.
4. **`InputSwitcherScreen`**:
   - Cards representing HDMI 1 through 4.
   - Displays resolved Simplink / CEC names (e.g., "PlayStation 5" on HDMI 1).
   - Shows active input badge.
5. **`DiscoveryAndPairingDialog`**:
   - List of TVs discovered via SSDP.
   - Manual IP address text field.
   - Visual state for `pairingPrompt` instructing user to look at the TV screen.
   - Error banner with actionable remediation (e.g., "Check that TV is powered on").

---

## 5. Agent D: Quality Assurance & Mock Infrastructure Contract

Agent D develops automated test suites and the simulated TV mock environment.

### 5.1 In-Process Mock WebOS Server (`IMockWebOSServer`)

To allow testing without a physical TV, Agent D implements `MockWebOSServer`:

```dart
// test/mocks/mock_webos_server.dart

abstract class IMockWebOSServer {
  /// Starts localhost secure WebSocket server on port 3001 (or ephemeral port for testing).
  Future<void> start({int port = 3001});

  /// Stops server and closes all active client sockets.
  Future<void> stop();

  /// Gets the local listening port.
  int get port;

  /// The list of received pointer button names.
  List<String> get receivedButtons;

  /// The list of received pointer movements [(dx, dy, isDown)].
  List<({int dx, int dy, bool down})> get receivedPointerMoves;

  /// The list of launched application IDs.
  List<String> get launchedAppIds;

  /// Sets whether the mock TV will approve or reject pairing.
  void setPairingApproval(bool approve);

  /// Simulates TV power state changes.
  void setPowerState(String state);

  /// Simulates volume changes and emits to subscribers.
  void setVolume(int volume, bool muted);
}
```

### 5.2 QA Test Matrix & Verification Checklist

| Test Suite | Scope | Acceptance Criteria |
| :--- | :--- | :--- |
| **`wol_test.dart`** | Wake-on-LAN Packet Encoder | Verifies output byte array is exactly 102 bytes: 6 bytes `0xFF` followed by 16 repetitions of target MAC. |
| **`ssdp_test.dart`** | SSDP Discovery & XML Parser | Verifies M-SEARCH format, unicast response parsing, location URL security invariants (RFC 1918 host match). |
| **`tofu_security_test.dart`** | Certificate Pinning & TOFU | Verifies SHA-256 fingerprint generation, approval persistence, and immediate rejection on fingerprint mismatch. |
| **`ssap_framing_test.dart`** | SSAP Protocol Serialization | Verifies JSON envelope IDs, request/response correlation, and timeout handling. |
| **`pointer_protocol_test.dart`** | Pointer Channel Text Protocol | Verifies `type:button\nname:<NAME>\n\n`, `type:click\n\n`, `type:move...` text framing and delta bounds ($[-80, 80]$). |
| **`clean_home_nav_test.dart`** | Home Navigation Invariant | Verifies that user apps (Netflix, YouTube) are closed via `system.launcher/close` before sending `HOME`, but HDMI inputs and system apps are never closed. |
| **`remote_widget_test.dart`** | UI Button Wiring | Verifies each remote button click invokes the corresponding `ITvStateController` method. |

---

## 6. Implementation Directory Structure

```
lgcontrolapp/
├── docs/
│   ├── protocol_webos.md           # [Agent A] Complete webOS protocol specification
│   └── architecture.md             # [Agent A] Multi-agent contracts & architecture
├── lib/
│   ├── domain/
│   │   ├── models/                 # Shared data contracts (TvDevice, TvApp, etc.)
│   │   ├── services/               # [Agent C] Interface definitions (IWebOSClient, etc.)
│   │   └── controllers/            # [Agent B/C] ITvStateController facade
│   ├── infrastructure/             # [Agent C] Concrete implementations
│   │   ├── security/               # TOFU certificate verification & pinning
│   │   ├── ssdp/                   # SSDP discovery implementation
│   │   ├── wol/                    # Wake-on-LAN socket sender
│   │   ├── webos/                  # WebOSClient (WSS SSAP) & PointerChannel
│   │   └── repositories/           # SharedPreferences config & token storage
│   └── presentation/               # [Agent B] Flutter UI
│       ├── controllers/            # TvStateController implementation
│       ├── screens/                # RemoteScreen, TouchpadScreen, AppLauncherScreen
│       ├── widgets/                # D-Pad, VolumeSlider, TouchpadArea, InputCard
│       └── theme/                  # Dark OLED theme & styling
└── test/
    ├── mocks/                      # [Agent D] MockWebOSServer
    ├── unit/                       # [Agent D] Unit tests for WoL, SSDP, SSAP, Pointer
    └── widget/                     # [Agent D] Widget tests for Remote UI
```
