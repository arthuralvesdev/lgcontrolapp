# LG webOS TV Protocol Specification (webOS 6.x / OLED48C1PSA)

## 1. Document Overview & Hardware Profile

This document specifies the complete, production-grade network protocol for controlling LG webOS Smart TVs, with specific focus on **webOS 6.x** running on the **LG OLED48C1PSA** (LG C1 2021 4K OLED Series, Alpha 9 Gen 4 AI Processor).

### 1.1 Target Device Profile
| Attribute | Specification |
| :--- | :--- |
| **Model** | LG OLED48C1PSA |
| **Platform** | webOS 6.x (webOS 6.0 / 6.2 / 6.3) |
| **System Architecture** | ARMv7 / ARM64 SoC (LG Alpha 9 Gen 4 4K Processor) |
| **Network Interfaces** | Fast Ethernet (100BASE-TX RJ-45), Wi-Fi 5 (802.11ac 2.4/5GHz), Bluetooth 5.0 |
| **Primary Remote Interface** | LG Magic Remote (MR21GA / MR21GC with RF gyro pointer + IR) |
| **Reference User Configuration** | IP: `192.168.1.19`, MAC: `64:cb:e9:04:bd:44`, Device: `ArthurTV` |

### 1.2 webOS 6.x Architectural Differences from Legacy webOS
1. **Mandatory WebSocket over TLS (WSS)**: Legacy webOS 3.x/4.x accepted unencrypted WebSocket connections on TCP port `3000` (`ws://<host>:3000/`). On webOS 6.x, port `3000` is disabled or blocked for security; clients **must** connect via TLS on port `3001` (`wss://<host>:3001/`).
2. **Local Self-Signed Certificates**: Each TV generates an internal, self-signed X.509 certificate bound to its local IP or hostname. Clients must implement Trust-On-First-Use (TOFU) certificate pinning.
3. **Full-Screen Home Dashboard**: webOS 6.x replaced the legacy bottom-card ribbon with a full-screen home UI (`com.webos.app.home`). Navigation commands and home button sequencing must handle this full-screen transition.
4. **Dual WebSocket Channel Architecture**: Control is bifurcated into:
   - **Main SSAP Command Channel**: Request/response and event subscription channel for RPC services.
   - **Pointer Input Channel**: High-speed, lightweight text-framed WebSocket channel for cursor movement, clicks, and remote buttons.

---

## 2. Transport & Security Layer

```
+-------------------------------------------------------------------------+
|                              Client Application                         |
+------------------------------------+------------------------------------+
                                     |
               +---------------------+---------------------+
               | wss://<tv-ip>:3001/ | wss://<tv-ip>:3001/ |
               | (Main SSAP Channel) |   (Pointer Channel) |
               +----------+----------+----------+----------+
                          |                     |
                          v                     v
+-------------------------------------------------------------------------+
|                           LG webOS 6.x TV                               |
|   - Port 3001 (TLS 1.2 / 1.3)                                           |
|   - Self-Signed X.509 Certificate                                       |
|   - SSAP Message Dispatcher & Input Daemon                              |
+-------------------------------------------------------------------------+
```

### 2.1 Endpoint & TLS Parameters
- **URI**: `wss://<tv-ip>:3001/`
- **TLS Version**: TLS 1.2 or TLS 1.3
- **Port**: `3001` (TCP)
- **Path**: `/` (root for main connection; dynamic path for pointer connection)

### 2.2 Self-Signed Certificate Handling & Trust-On-First-Use (TOFU)
Because the TV runs on a private local area network (RFC 1918), its TLS certificate cannot be validated by public Certificate Authorities (CA). 

#### 2.2.1 Anti-Pattern: Blanket SSL Bypass
In naive development environments (e.g. `NODE_TLS_REJECT_UNAUTHORIZED=0`), certificates are ignored entirely. In production Flutter/Dart clients, this exposes the user to local network spoofing (ARP poisoning / rogue Wi-Fi MitM).

#### 2.2.2 Production Standard: TOFU Certificate Pinning
1. **Host Boundary Enforcement**:
   Connections must only be permitted to local IPv4 addresses:
   - `10.0.0.0/8` (`10.0.0.0` - `10.255.255.255`)
   - `172.16.0.0/12` (`172.16.0.0` - `172.31.255.255`)
   - `192.168.0.0/16` (`192.168.0.0` - `192.168.255.255`)
   - `169.254.0.0/16` (Link-Local)
   Reject public WAN IP addresses, loopback addresses (`127.0.0.1`), broadcast (`255.255.255.255`), and link-local multicast.
2. **Certificate Fingerprinting**:
   During the TLS handshake, intercept the server's leaf certificate and compute its SHA-256 digest:
   $$\text{Fingerprint} = \text{SHA256}(\text{DER}(\text{Certificate})) = [0-9a-f]{64}$$
3. **Pinning State Machine**:
   - **First Connection (Unpinned)**: Prompt user or record the SHA-256 fingerprint. The certificate pin is formally committed to persistent storage **only after** the user accepts pairing on the TV screen.
   - **Subsequent Connections (Pinned)**: Compare incoming leaf certificate SHA-256 digest with the stored fingerprint:
     - `Digest == Stored`: Accept TLS handshake (`SecurityContext` or `badCertificateCallback` evaluates to `true`).
     - `Digest != Stored`: Abort connection immediately. Display a security warning indicating the TV's certificate has changed or another device is impersonating the TV.

### 2.3 Connection Lifecycle & Keep-Alive
- **Client Heartbeats**: WebSocket ping frames must be issued every 15–30 seconds when idle, or before executing interactive pointer movements.
- **Request Timeout**:
  - General SSAP requests: `15,000 ms` (15 seconds).
  - Pairing handshake (`register`): `90,000 ms` (90 seconds, allowing sufficient time for the user to find the physical remote and click "Yes" on the TV screen).
- **Graceful Teardown**:
  1. Close pointer input WebSocket (`1000 Normal Closure` or `1001 Going Away`).
  2. Close main SSAP WebSocket.
  3. Clear all pending request waiter continuations with `CancellationError` / `TimeoutException`.

---

## 3. SSDP Discovery Protocol

LG webOS TVs broadcast their presence and listen for discovery requests using the UPnP / SSDP (Simple Service Discovery Protocol) standard.

### 3.1 Multicast Parameters
- **Multicast Group Address**: `239.255.255.250`
- **UDP Port**: `1900`
- **Search Target (ST)**: `urn:lge-com:service:webos-second-screen:1`
- **Maximum Wait Time (MX)**: `2` (seconds)

### 3.2 SSDP M-SEARCH Request Packet
The client sends the following plain-text UDP datagram to `239.255.255.250:1900`:

```http
M-SEARCH * HTTP/1.1\r\n
HOST: 239.255.255.250:1900\r\n
MAN: "ssdp:discover"\r\n
MX: 2\r\n
ST: urn:lge-com:service:webos-second-screen:1\r\n
\r\n
```

### 3.3 SSDP Unicast Response Packet
The TV responds with a unicast UDP datagram to the client's source IP and port:

```http
HTTP/1.1 200 OK\r\n
CACHE-CONTROL: max-age=1800\r\n
DATE: Wed, 14 Oct 2026 12:00:00 GMT\r\n
EXT:\r\n
LOCATION: http://192.168.1.19:1537/roap/api/device.xml\r\n
SERVER: Linux/3.10.0 UPnP/1.0 DLNADOC/1.50\r\n
ST: urn:lge-com:service:webos-second-screen:1\r\n
USN: uuid:12345678-abcd-ef01-2345-6789abcdef01::urn:lge-com:service:webos-second-screen:1\r\n
\r\n
```

### 3.4 Device Description XML Inspection
The client extracts the `LOCATION` HTTP URL from the header and performs an HTTP GET request (with a 4-second timeout).

#### Security Invariants:
1. `LOCATION` host **must** match the IP address of the UDP packet sender.
2. `LOCATION` host **must** be a valid local IPv4 address (RFC 1918).
3. HTTP redirects must be rejected (`maxRedirects: 0`) to prevent SSDP reflection attacks.

#### Sample `device.xml` Response:
```xml
<?xml version="1.0" encoding="utf-8"?>
<root xmlns="urn:schemas-upnp-org:device-1-0">
  <specVersion>
    <major>1</major>
    <minor>0</minor>
  </specVersion>
  <device>
    <deviceType>urn:schemas-upnp-org:device:Basic:1</deviceType>
    <friendlyName>ArthurTV</friendlyName>
    <manufacturer>LG Electronics</manufacturer>
    <manufacturerURL>http://www.lge.com</manufacturerURL>
    <modelDescription>LG webOS TV</modelDescription>
    <modelName>OLED48C1PSA</modelName>
    <modelNumber>webOS</modelNumber>
    <modelURL>http://www.lge.com</modelURL>
    <serialNumber>105NDBGD4892</serialNumber>
    <UDN>uuid:12345678-abcd-ef01-2345-6789abcdef01</UDN>
  </device>
</root>
```

---

## 4. Wake-on-LAN (WoL) Protocol

When the TV is in standby / powered off, its main system CPU and Wi-Fi processor sleep, but the network interface maintains a low-power listening state for Ethernet or Wi-Fi Wake packets.

### 4.1 Prerequisites on the TV
The user must enable network power management in webOS settings:
- **webOS 6.x**: `Settings` $\rightarrow$ `All Settings` $\rightarrow$ `General` $\rightarrow$ `Devices` $\rightarrow$ `External Devices` $\rightarrow$ `TV On With Mobile` $\rightarrow$ Enable **Turn on via Wi-Fi** and **Turn on via Bluetooth**.

### 4.2 Magic Packet Structure
A Wake-on-LAN magic packet is a raw broadcast UDP packet of exactly **102 bytes**:
1. **Synchronization Stream**: 6 consecutive bytes of `0xFF` (`FF FF FF FF FF FF`).
2. **MAC Repetition Stream**: Target device's 6-byte IEEE 802 MAC address repeated exactly 16 times in succession.

$$\text{MagicPacket} = \underbrace{\text{0xFF} \times 6}_{\text{6 bytes}} + \underbrace{(\text{MAC}_{0..5}) \times 16}_{\text{96 bytes}} = \text{102 bytes}$$

### 4.3 Concrete Packet Example for `64:cb:e9:04:bd:44`
```hex
ff ff ff ff ff ff
64 cb e9 04 bd 44 64 cb e9 04 bd 44 64 cb e9 04 bd 44 64 cb e9 04 bd 44
64 cb e9 04 bd 44 64 cb e9 04 bd 44 64 cb e9 04 bd 44 64 cb e9 04 bd 44
64 cb e9 04 bd 44 64 cb e9 04 bd 44 64 cb e9 04 bd 44 64 cb e9 04 bd 44
64 cb e9 04 bd 44 64 cb e9 04 bd 44 64 cb e9 04 bd 44 64 cb e9 04 bd 44
```

### 4.4 Transmission Strategy
UDP datagrams should be broadcast on port `9` (and optionally port `7`):
1. Send to subnet broadcast address: `255.255.255.255:9`.
2. Send to directed broadcast address if known: `192.168.1.255:9`.
3. Send to last known unicast address: `192.168.1.19:9`.
4. Transmit in a burst of 3 packets spaced 100ms apart to overcome wireless packet loss.

---

## 5. Pairing Handshake & Authentication

Authentication in webOS is established via an SSAP registration handshake containing a cryptographically signed application manifest.

### 5.1 Registration Manifest Structure
The registration packet contains permissions required to execute control APIs. LG webOS TVs recognize the canonical pairing signature signed by LG's developer certificate:

```json
{
  "forcePairing": false,
  "pairingType": "PROMPT",
  "manifest": {
    "manifestVersion": 1,
    "appVersion": "1.1",
    "permissions": [
      "LAUNCH",
      "CONTROL_AUDIO",
      "CONTROL_INPUT_MEDIA_PLAYBACK",
      "CONTROL_INPUT_TV",
      "CONTROL_POWER",
      "READ_APP_STATUS",
      "READ_CURRENT_CHANNEL",
      "READ_INPUT_DEVICE_LIST",
      "READ_RUNNING_APPS",
      "READ_POWER_STATE",
      "READ_TV_CHANNEL_LIST",
      "READ_STORAGE_DEVICE_LIST",
      "READ_SETTINGS",
      "READ_NETWORK_STATE",
      "READ_COUNTRY_INFO",
      "READ_TV_PROGRAM_INFO",
      "READ_RECORDING_STATE",
      "READ_RECORDING_LIST",
      "READ_RECORDING_SCHEDULE",
      "READ_TV_CURRENT_TIME",
      "READ_TV_CONTENT_STATE"
    ],
    "signatures": [
      {
        "signatureVersion": 1,
        "signature": "eyJhbGdvcml0aG0iOiJSU0EtU0hBMjU2Iiwia2V5SWQiOiJ0ZXN0LXNpZ25pbmctY2VydCIsInNpZ25hdHVyZVZlcnNpb24iOjF9.hrVRgjCwXVvE2OOSpDZ58hR+59aFNwYDyjQgKk3auukd7pcegmE2CzPCa0bJ0ZsRAcKkCTJrWo5iDzNhMBWRyaMOv5zWSrthlf7G128qvIlpMT0YNY+n/FaOHE73uLrS/g7swl3/qH/BGFG2Hu4RlL48eb3lLKqTt2xKHdCs6Cd4RMfJPYnzgvI4BNrFUKsjkcu+WD4OO2A27Pq1n50cMchmcaXadJhGrOqH5YmHdOCj5NSHzJYrsW0HPlpuAx/ECMeIZYDh6RMqaFM2DXzdKX9NmmyqzJ3o/0lkk/N97gfVRLW5hA29yeAwaCViZNCP8iC9aO0q9fQojoa7NQnAtw=="
      }
    ],
    "signed": {
      "appId": "com.lge.test",
      "created": "20140509",
      "localizedAppNames": {
        "": "LG Remote App",
        "ko-KR": "리모컨 앱",
        "zxx-XX": "ЛГ Rэmоtэ AПП"
      },
      "localizedVendorNames": {
        "": "LG Electronics"
      },
      "permissions": [
        "TEST_SECURE",
        "CONTROL_INPUT_TEXT",
        "CONTROL_MOUSE_AND_KEYBOARD",
        "READ_INSTALLED_APPS",
        "READ_LGE_SDX",
        "READ_NOTIFICATIONS",
        "SEARCH",
        "WRITE_SETTINGS",
        "WRITE_NOTIFICATION_ALERT",
        "CONTROL_POWER",
        "READ_CURRENT_CHANNEL",
        "READ_RUNNING_APPS",
        "READ_UPDATE_INFO",
        "UPDATE_FROM_REMOTE_APP",
        "READ_LGE_TV_INPUT_EVENTS",
        "READ_TV_CURRENT_TIME"
      ],
      "serial": "2f930e2d2cfe083771f68e4fe7bb07",
      "vendorId": "com.lge"
    }
  }
}
```

### 5.2 Handshake Sequence Flows

#### 5.2.1 First-Time Pairing (No Prior Client Key)
```
Client                                                  LG TV (webOS 6.x)
  |                                                             |
  | -------- TLS Handshake (WSS :3001) -----------------------> |
  | <------- Server Leaf Cert (Verify SHA256 TOFU) ------------ |
  |                                                             |
  | -------- register (id: "register_0", without client-key) -> |
  | <------- response (id: "register_0", pairingType: "PROMPT") |
  |                                                             |
  |                      [ TV Displays Prompt ]                 |
  |                 "LG Remote App wants to connect"            |
  |                      [ User Presses "Yes" ]                 |
  |                                                             |
  | <------- registered (id: "register_0", client-key: "...") - |
  |                                                             |
  | [ Client Stores client-key & Cert Pin ]                     |
  | [ Session is now Authenticated ]                            |
```

1. **Client Sends Registration Request**:
   ```json
   {
     "type": "register",
     "id": "register_0",
     "payload": {
       "forcePairing": false,
       "pairingType": "PROMPT",
       "manifest": { ... }
     }
   }
   ```
2. **TV Emits Pairing Prompt Event**:
   ```json
   {
     "type": "response",
     "id": "register_0",
     "payload": {
       "pairingType": "PROMPT"
     }
   }
   ```
   *Action*: The client UI displays "Please accept the prompt on your TV".
3. **User Accepts on TV $\rightarrow$ TV Sends Client Key**:
   ```json
   {
     "type": "registered",
     "id": "register_0",
     "payload": {
       "client-key": "390fd7a7f8bdf98255636e3f9c99b697"
     }
   }
   ```
   *Action*: Client securely persists `clientKey` and commits the certificate fingerprint.

#### 5.2.2 Authenticated Reconnection (With Client Key)
When connecting with a stored `client-key`, the key is placed directly in the registration payload:

```json
{
  "type": "register",
  "id": "register_0",
  "payload": {
    "forcePairing": false,
    "pairingType": "PROMPT",
    "client-key": "390fd7a7f8bdf98255636e3f9c99b697",
    "manifest": { ... }
  }
}
```

The TV verifies the key against its internal authorized device database. If valid, it immediately returns:

```json
{
  "type": "registered",
  "id": "register_0",
  "payload": {
    "client-key": "390fd7a7f8bdf98255636e3f9c99b697"
  }
}
```
No TV prompt is shown. The session is immediately ready for SSAP requests.

#### 5.2.3 Error and Rejection
If the user clicks "No" on the TV, or if the stored `client-key` was revoked in the TV's menu (`Connection` $\rightarrow$ `Mobile Connection Management` $\rightarrow$ `Device List` $\rightarrow$ `Delete`):

```json
{
  "type": "error",
  "id": "register_0",
  "error": "403 Forbidden: User rejected pairing or invalid client-key"
}
```
*Action*: Client must discard the invalid `client-key` and trigger a fresh first-time pairing flow.

---

## 6. Pointer Input Socket & Button Protocol

For low-latency directional input, Magic Remote mouse emulation, and physical button simulation, webOS does not use SSAP JSON envelopes. Instead, it provides a dedicated secondary WebSocket with a lightweight, line-oriented text protocol.

### 6.1 Acquiring the Pointer Input Socket
Client issues an SSAP request over the main connection:

```json
{
  "type": "request",
  "id": "req_ptr_sock",
  "uri": "ssap://com.webos.service.networkinput/getPointerInputSocket"
}
```

The TV responds with the URI for the specialized input WebSocket:

```json
{
  "type": "response",
  "id": "req_ptr_sock",
  "payload": {
    "returnValue": true,
    "socketPath": "wss://192.168.1.19:3001/ws/input/b182cb6a-0498-4c6e-826d-fbcf0c29f8a4"
  }
}
```

### 6.2 Pointer WebSocket Connection Rules
1. Connect via TLS to the exact `socketPath` provided.
2. Must reuse the same TLS trust configuration (certificate fingerprint check).
3. The pointer socket should be opened lazily (on first navigation/pointer command) or immediately after registration, and kept open during active user interaction.
4. **Ordering & Concurrency**: Input messages must be strictly serialized. A background read loop must be maintained to observe server-side disconnects. If the input socket closes, drop stale queued movements and reconnect before sending the next command.

### 6.3 Input Message Framing Format
All commands sent over the pointer socket use UTF-8 plain text with HTTP/MIME-style headers:
- Fields are formatted as `key:value\n`.
- The message is terminated by a double newline: `\n\n`.

### 6.4 Supported Input Command Types

#### 1. Button Press (`type:button`)
Simulates pressing a button on the LG Magic Remote:

```text
type:button\nname:<BUTTON_NAME>\n\n
```

##### Supported Button Reference Catalog:
| Button Name | Category | Description |
| :--- | :--- | :--- |
| `UP` | D-Pad Navigation | Navigate cursor/focus upward |
| `DOWN` | D-Pad Navigation | Navigate cursor/focus downward |
| `LEFT` | D-Pad Navigation | Navigate cursor/focus leftward |
| `RIGHT` | D-Pad Navigation | Navigate cursor/focus rightward |
| `ENTER` | Selection | OK / Select / Confirm button |
| `BACK` | Navigation | Return to previous screen or menu |
| `HOME` | Navigation | Open Home Dashboard launcher |
| `EXIT` | Navigation | Exit current overlay / broadcast |
| `MENU` | Settings | Open quick settings or system menu |
| `RED` | Teletext / Color | Red contextual action button |
| `GREEN` | Teletext / Color | Green contextual action button |
| `YELLOW` | Teletext / Color | Yellow contextual action button |
| `BLUE` | Teletext / Color | Blue contextual action button |
| `0` - `9` | Numeric Keypad | Channel / PIN numeric entry |
| `VOLUMEUP` | Audio | Step volume up |
| `VOLUMEDOWN` | Audio | Step volume down |
| `MUTE` | Audio | Toggle mute |
| `CHANNELUP` | Tuner | Next TV channel |
| `CHANNELDOWN`| Tuner | Previous TV channel |
| `PLAY` | Playback | Resume media playback |
| `PAUSE` | Playback | Pause media playback |
| `STOP` | Playback | Stop media playback |
| `REWIND` | Playback | Rewind media stream |
| `FASTFORWARD`| Playback | Fast-forward media stream |
| `POWER` | System | Toggle TV power state |
| `INFO` | Display | Show current program/input info banner |
| `ASPECT` | Display | Change aspect ratio (16:9, Original, 4:3) |
| `CC` | Accessibility | Toggle closed captioning / subtitles |

#### 2. Relative Pointer Movement (`type:move`)
Controls the on-screen Magic Remote cursor:

```text
type:move\ndx:<dx>\ndy:<dy>\ndown:<0|1>\n\n
```
- `dx`: Horizontal relative offset (integer, positive = right, negative = left).
- `dy`: Vertical relative offset (integer, positive = down, negative = up).
- `down`: `1` if dragging (mouse button held down), `0` for free hover motion.
- **Motion Bounds & Smoothing**:
  Deltas should be clamped to $[-80, 80]$ pixels per frame. High-frequency touchpad events should be accumulated into an accumulator and dispatched at 60Hz (16ms intervals) to avoid buffer congestion.

#### 3. Pointer Click (`type:click`)
Emulates clicking the Magic Remote scroll wheel:

```text
type:click\n\n
```

#### 4. Pointer Scroll (`type:scroll`)
Emulates spinning the physical Magic Remote center wheel:

```text
type:scroll\ndx:<dx>\ndy:<dy>\n\n
```

---

## 7. SSAP Message Framing & Core URI Catalog

Every message on the main WebSocket channel uses a JSON envelope with an SSAP URI (`ssap://<service>/<method>`).

### 7.1 SSAP Request/Response Schemas

#### Request Envelope:
```json
{
  "type": "request",
  "id": "req_101",
  "uri": "ssap://audio/setVolume",
  "payload": {
    "volume": 25
  }
}
```

#### Standard Success Response:
```json
{
  "type": "response",
  "id": "req_101",
  "payload": {
    "returnValue": true
  }
}
```

#### Standard Error Response:
```json
{
  "type": "error",
  "id": "req_101",
  "error": "404 Not Found / Service not available"
}
```

#### Subscription Request Envelope:
```json
{
  "type": "subscribe",
  "id": "sub_vol_01",
  "uri": "ssap://audio/getVolume"
}
```

#### Unsubscribe Envelope:
```json
{
  "type": "unsubscribe",
  "id": "sub_vol_01"
}
```

---

### 7.2 Comprehensive SSAP URI Directory

#### 7.2.1 System & Power Control

##### `system/turnOff`
Turns off the TV display and enters standby.
- **URI**: `ssap://system/turnOff`
- **Fallback URI**: `ssap://com.webos.service.tvpower/power/turnOff`
- **Payload**: `{}`
- **Response**: `{"returnValue": true}`

##### `com.webos.service.tvpower/power/getPowerState`
Retrieves or subscribes to power state changes.
- **URI**: `ssap://com.webos.service.tvpower/power/getPowerState`
- **Subscribable**: Yes
- **Response Payload**:
  ```json
  {
    "returnValue": true,
    "state": "Active",
    "processing": "none"
  }
  ```
  *(Possible `state` values: `Active`, `Standby`, `Suspend`, `Screen Off`)*

##### `system/getSystemInfo`
Fetches hardware and model information.
- **URI**: `ssap://system/getSystemInfo`
- **Response Payload**:
  ```json
  {
    "returnValue": true,
    "modelName": "OLED48C1PSA",
    "receiverType": "webOS",
    "serialNumber": "105NDBGD4892"
  }
  ```

##### `com.webos.service.update/getCurrentSWInformation`
Fetches software and firmware version numbers.
- **URI**: `ssap://com.webos.service.update/getCurrentSWInformation`
- **Response Payload**:
  ```json
  {
    "returnValue": true,
    "product_name": "webOS",
    "major_ver": "06",
    "minor_ver": "20",
    "micro_ver": "15"
  }
  ```

---

#### 7.2.2 Audio Management

##### `audio/getVolume`
Fetches or subscribes to volume and mute status.
- **URI**: `ssap://audio/getVolume`
- **Subscribable**: Yes (Primary volume state listener)
- **Response Payload**:
  ```json
  {
    "returnValue": true,
    "volume": 22,
    "muted": false,
    "volumeStatus": {
      "volume": 22,
      "muteStatus": false,
      "soundOutput": "tv_speaker",
      "maxVolume": 100
    }
  }
  ```

##### `audio/setVolume`
Sets absolute master volume.
- **URI**: `ssap://audio/setVolume`
- **Payload**:
  ```json
  {
    "volume": 25
  }
  ```
  *(Integer clamped between `0` and `100`)*
- **Response**: `{"returnValue": true}`

##### `audio/volumeUp`
Increments volume by 1 unit.
- **URI**: `ssap://audio/volumeUp`
- **Payload**: `{}`
- **Response**: `{"returnValue": true}`

##### `audio/volumeDown`
Decrements volume by 1 unit.
- **URI**: `ssap://audio/volumeDown`
- **Payload**: `{}`
- **Response**: `{"returnValue": true}`

##### `audio/setMute`
Mutes or unmutes the audio output.
- **URI**: `ssap://audio/setMute`
- **Payload**:
  ```json
  {
    "mute": true
  }
  ```
- **Response**: `{"returnValue": true}`

---

#### 7.2.3 Application & Launcher Management

##### `com.webos.applicationManager/listLaunchPoints`
Lists all installed applications and available launch points on the TV.
- **URI**: `ssap://com.webos.applicationManager/listLaunchPoints`
- **Response Payload**:
  ```json
  {
    "returnValue": true,
    "launchPoints": [
      {
        "id": "netflix",
        "title": "Netflix",
        "icon": "http://192.168.1.19:1537/resources/.../icon.png",
        "bgImage": "http://192.168.1.19:1537/resources/.../bg.png",
        "params": {}
      },
      {
        "id": "youtube.leanback.v4",
        "title": "YouTube",
        "icon": "http://192.168.1.19:1537/resources/.../icon.png"
      },
      {
        "id": "amazon",
        "title": "Prime Video",
        "icon": "http://192.168.1.19:1537/resources/.../icon.png"
      },
      {
        "id": "com.disney.disneyplus-prod",
        "title": "Disney+",
        "icon": "http://192.168.1.19:1537/resources/.../icon.png"
      }
    ]
  }
  ```

##### `com.webos.applicationManager/getForegroundAppInfo`
Gets or subscribes to the currently visible foreground application.
- **URI**: `ssap://com.webos.applicationManager/getForegroundAppInfo`
- **Subscribable**: Yes
- **Response Payload**:
  ```json
  {
    "returnValue": true,
    "appId": "netflix",
    "windowId": "",
    "processId": ""
  }
  ```

##### `system.launcher/launch`
Launches an application by its package identifier.
- **URI**: `ssap://system.launcher/launch`
- **Payload**:
  ```json
  {
    "id": "netflix",
    "params": {}
  }
  ```
- **Response Payload**:
  ```json
  {
    "returnValue": true,
    "sessionId": "...",
    "processId": "..."
  }
  ```

##### `system.launcher/close`
Closes a running user application.
- **URI**: `ssap://system.launcher/close`
- **Payload**:
  ```json
  {
    "id": "netflix"
  }
  ```
- **Response**: `{"returnValue": true}`

##### `system.launcher/open`
Opens system apps or dashboards.
- **URI**: `ssap://system.launcher/open`
- **Payload**: `{"id": "com.webos.app.home"}`
- **Response**: `{"returnValue": true}`

---

#### 7.2.4 External Inputs & HDMI Switching

##### `tv/getExternalInputList`
Returns all hardware HDMI, composite, and component inputs with live connection and CEC info.
- **URI**: `ssap://tv/getExternalInputList`
- **Response Payload**:
  ```json
  {
    "returnValue": true,
    "devices": [
      {
        "id": "HDMI_1",
        "label": "PlayStation 5",
        "port": 1,
        "connected": true,
        "appId": "com.webos.app.hdmi1",
        "icon": "...",
        "subList": [
          {
            "osdName": "PlayStation 5",
            "deviceId": "CEC_DEVICE_1"
          }
        ]
      },
      {
        "id": "HDMI_2",
        "label": "HDMI 2 (eARC)",
        "port": 2,
        "connected": true,
        "appId": "com.webos.app.hdmi2"
      },
      {
        "id": "HDMI_3",
        "label": "HDMI 3",
        "port": 3,
        "connected": false,
        "appId": "com.webos.app.hdmi3"
      },
      {
        "id": "HDMI_4",
        "label": "HDMI 4",
        "port": 4,
        "connected": false,
        "appId": "com.webos.app.hdmi4"
      }
    ]
  }
  ```

##### `tv/switchInput`
Switches active display input to the specified input port.
- **URI**: `ssap://tv/switchInput`
- **Payload**:
  ```json
  {
    "inputId": "HDMI_1"
  }
  ```
- **Response**: `{"returnValue": true}`

---

#### 7.2.5 Media Playback Controls

Controls playback in compatible streaming media applications and media player:
- `ssap://media.controls/play`: Resumes media.
- `ssap://media.controls/pause`: Pauses media.
- `ssap://media.controls/stop`: Stops playback.
- `ssap://media.controls/rewind`: Rewinds playback.
- `ssap://media.controls/fastForward`: Fast-forwards playback.
- **Payload for all**: `{}`
- **Response**: `{"returnValue": true}`

---

#### 7.2.6 Text Input (Virtual Keyboard / IME)

Allows sending text directly into an active on-screen text field on the TV:

##### `com.webos.service.ime/insertText`
- **URI**: `ssap://com.webos.service.ime/insertText`
- **Payload**:
  ```json
  {
    "text": "Cyberpunk 2077",
    "replace": 0
  }
  ```
  *(Setting `"replace": 1` replaces existing text in the input field; `"replace": 0` appends)*
- **Response**: `{"returnValue": true}`

##### `com.webos.service.ime/sendEnterKey`
Simulates pressing the "Enter" / "Done" key on the virtual keyboard.
- **URI**: `ssap://com.webos.service.ime/sendEnterKey`
- **Payload**: `{}`
- **Response**: `{"returnValue": true}`

##### `com.webos.service.ime/deleteCharacters`
Deletes $N$ characters backward (backspace).
- **URI**: `ssap://com.webos.service.ime/deleteCharacters`
- **Payload**: `{"count": 1}`
- **Response**: `{"returnValue": true}`

---

#### 7.2.7 Picture & Display Calibration

##### `settings/getSystemSettings`
Reads picture mode and OLED panel parameters.
- **URI**: `ssap://settings/getSystemSettings`
- **Payload**:
  ```json
  {
    "category": "picture",
    "keys": ["contrast", "backlight", "brightness", "color"]
  }
  ```
- **Response Payload**:
  ```json
  {
    "returnValue": true,
    "settings": {
      "contrast": "85",
      "backlight": "100",
      "brightness": "50",
      "color": "50"
    }
  }
  ```

##### `settings/setSystemSettings`
Modifies picture adjustments.
- **URI**: `ssap://settings/setSystemSettings`
- **Payload**:
  ```json
  {
    "category": "picture",
    "settings": {
      "contrast": 85,
      "backlight": 100,
      "brightness": 50,
      "color": 50
    }
  }
  ```
- **Response**: `{"returnValue": true}`

---

## 8. webOS 6.x / C1 OLED Nuances & Edge Cases

### 8.1 The Clean Home Navigation Pattern
On webOS 6.x, pressing the `HOME` button while inside a third-party streaming application (Netflix, YouTube, Disney+, Prime Video) will often leave the app running behind the full-screen launcher or cause audio to stutter.

**Protocol Rule (Home Navigation Invariant)**:
1. When user requests "Home", query the foreground app:
   `ssap://com.webos.applicationManager/getForegroundAppInfo`
2. If `appId` matches an installed third-party user app:
   - Criteria: `!appId.startsWith("com.webos.") && !appId.startsWith("com.lge.") && appId != ""`
   - Action: Issue `system.launcher/close` (`{"id": appId}`).
3. Then send `type:button\nname:HOME\n\n` over the pointer socket.
4. **Safety Rule**: **Never** issue `system.launcher/close` if the active foreground app is an HDMI input (e.g. `com.webos.app.hdmi1`), Live TV (`com.webos.app.livetv`), or the system dashboard itself.

### 8.2 HDMI-CEC / Simplink Label Resolution
On the LG OLED48C1PSA, HDMI ports support Simplink (HDMI-CEC). When a game console or set-top box is connected:
- The device entry in `tv/getExternalInputList` has a generic `label: "HDMI_1"`.
- The real device name (e.g., "PlayStation 5" or "Apple TV") is located in `subList[0].osdName`.
- The client should inspect `subList` and display `osdName` in the UI instead of the raw port ID.

### 8.3 Screen Off / Energy Saving Mode
The C1 OLED supports an "OLED Screen Off" feature (for listening to Spotify / YouTube Music with the OLED panel completely turned off to prevent burn-in and save power).
- While the screen is off, the WebSocket connection remains `Active` on port `3001`.
- SSAP commands (volume, mute, pause, skip, turn off) succeed normally.
- Any pointer movement or button press will immediately wake the OLED display panel.
