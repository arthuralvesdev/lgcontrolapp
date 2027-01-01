import 'dart:async';

import '../models/discovered_tv.dart';
import '../models/remote_button.dart';
import '../models/tv_app_info.dart';
import '../models/tv_connection_state.dart';
import '../models/tv_external_input.dart';
import '../models/tv_volume.dart';

/// Abstract client interface for communication with an LG webOS Smart TV.
///
/// Encapsulates all network operations including TLS WebSocket connectivity,
/// SSAP messaging, pointer input streaming, SSDP discovery, and Wake-on-LAN.
abstract class TvClient {
  // --- Connection State & Device Info ---

  /// Broadcast stream of connection lifecycle changes.
  Stream<TvConnectionState> get stateStream;

  /// Current connection state.
  TvConnectionState get currentState;

  /// True if currently authenticated and ready to execute commands.
  bool get isConnected;

  /// The currently connected or targeting TV device metadata.
  DiscoveredTv? get currentDevice;

  /// The active client authentication key persisted for this TV.
  String? get clientKey;

  /// Connects and authenticates with the TV.
  ///
  /// If [clientKey] is omitted or invalid, initiates the first-time pairing
  /// handshake, which prompts the user on the TV screen.
  Future<void> connect(
    String host, {
    int? port,
    bool? isSecure,
    String? clientKey,
    String? mac,
    Duration timeout = const Duration(seconds: 90),
  });

  /// Gracefully tears down the main SSAP connection and secondary pointer socket.
  Future<void> disconnect();

  // --- Remote Navigation & Pointer Controls ---

  /// Emulates pressing a physical Magic Remote button via the pointer input socket.
  /// Format: `type:button\nname:<BUTTON>\n\n`.
  Future<void> sendButton(RemoteButton button);

  /// Emulates pressing a button by its string name (e.g. "UP", "ENTER", "HOME").
  Future<void> sendButtonByName(String buttonName);

  /// Moves the on-screen Magic Remote cursor by relative offsets [dx] and [dy].
  ///
  /// Deltas are clamped to `[-80, 80]`. Set [isDown] to true when dragging.
  Future<void> movePointer(int dx, int dy, {bool isDown = false});

  /// Emulates clicking the Magic Remote center wheel / OK button.
  Future<void> clickPointer();

  /// Emulates spinning the Magic Remote center scroll wheel.
  Future<void> scrollPointer(int dx, int dy);

  /// Executes the webOS 6.x Clean Home Navigation pattern:
  /// Closes any running third-party foreground application before sending HOME,
  /// preventing audio stuttering and background leaks.
  Future<void> sendHome();

  // --- Volume & Audio Controls ---

  /// Broadcast stream of real-time volume and mute changes from the TV.
  Stream<TvVolume> get volumeStream;

  /// Latest cached volume state.
  TvVolume? get currentVolume;

  /// Sets master volume to an absolute integer level between 0 and 100.
  Future<void> setVolume(int level);

  /// Increments volume by 1 step.
  Future<void> volumeUp();

  /// Decrements volume by 1 step.
  Future<void> volumeDown();

  /// Mutes or unmutes the audio output.
  Future<void> setMute(bool mute);

  /// Toggles the current mute state.
  Future<void> toggleMute();

  // --- Media Controls ---

  /// Resumes playback in active media player.
  Future<void> play();

  /// Pauses playback in active media player.
  Future<void> pause();

  /// Stops playback in active media player.
  Future<void> stop();

  /// Rewinds playback.
  Future<void> rewind();

  /// Fast-forwards playback.
  Future<void> fastForward();

  /// Sends a generic media control command ('play', 'pause', 'stop', 'rewind', 'fastForward').
  Future<void> mediaControl(String command);

  // --- Application & Launch Management ---

  /// Launches an application by package ID (e.g. "netflix", "youtube.leanback.v4").
  Future<void> launchApp(String appId, {Map<String, dynamic>? params});

  /// Closes a running application by package ID.
  Future<void> closeApp(String appId);

  /// Retrieves the list of all installed launch points / apps on the TV.
  Future<List<TvAppInfo>> listApps();

  /// Retrieves the package ID of the current foreground application.
  Future<String?> getForegroundApp();

  /// Broadcast stream of foreground application package ID changes.
  Stream<String> get foregroundAppStream;

  // --- External Inputs & HDMI ---

  /// Retrieves all external hardware inputs (HDMI 1-4) with CEC / Simplink names.
  Future<List<TvExternalInput>> listInputs();

  /// Switches active video input to the specified input port ID (e.g. "HDMI_1").
  Future<void> switchInput(String inputId);

  // --- Text Input (IME / Virtual Keyboard) ---

  /// Inserts text into an active text input field on the TV.
  /// If [replace] is true, replaces existing text; otherwise appends.
  Future<void> insertText(String text, {bool replace = false});

  /// Simulates pressing the Enter / Done key on the virtual keyboard.
  Future<void> sendEnterKey();

  /// Deletes [count] characters backward (backspace) in active text field.
  Future<void> deleteCharacters(int count);

  // --- Power & Wake-on-LAN ---

  /// Sends power off command to put the TV into standby mode.
  Future<void> powerOff();

  /// Queries the current power state of the TV ('Active', 'Standby', 'Screen Off').
  Future<String?> getPowerState();

  /// Broadcasts a Wake-on-LAN magic packet to wake the TV from standby.
  Future<void> wakeOnLan({String? mac, String? host});

  // --- Low-Level SSAP Messaging ---

  /// Issues a raw SSAP request and returns the decoded payload.
  Future<Map<String, dynamic>> request(
    String uri, [
    Map<String, dynamic>? payload,
    Duration timeout = const Duration(seconds: 15),
  ]);

  /// Subscribes to an SSAP push notification stream.
  Stream<Map<String, dynamic>> subscribe(String uri);

  /// Cancels an active subscription.
  Future<void> unsubscribe(String subscriptionId);

  /// Releases all internal resources and closes streams.
  void dispose();
}
