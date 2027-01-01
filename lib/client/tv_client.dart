import 'dart:async';
import '../models/connection_state.dart';
import '../models/tv_device.dart';
import '../models/tv_key.dart';
import '../models/tv_volume.dart';

/// Abstract client interface for communication with an LG webOS TV.
/// Decouples the UI and Controllers from concrete network/WebSocket implementation.
abstract class TvClient {
  /// Stream emitting connection state changes.
  Stream<TvConnectionState> get connectionStateStream;

  /// Current connection state.
  TvConnectionState get currentState;

  /// Stream of discovered devices during discovery sessions.
  Stream<List<TvDevice>> get discoveredDevicesStream;

  /// Current list of discovered devices.
  List<TvDevice> get discoveredDevices;

  /// Stream emitting live TV volume and mute status updates.
  Stream<TvVolume> get volumeStream;

  /// Connect to the given [device].
  Future<void> connect(TvDevice device);

  /// Disconnect from the current device.
  Future<void> disconnect();

  /// Start scanning the local network for compatible TVs.
  Future<void> startDiscovery({Duration timeout = const Duration(seconds: 5)});

  /// Stop the active network discovery scan.
  Future<void> stopDiscovery();

  /// Send a button key command.
  Future<void> sendKey(TvKey key);

  /// Send directional navigation command.
  Future<void> sendDirection(TvDirection direction) async {
    switch (direction) {
      case TvDirection.up:
        return sendKey(TvKey.up);
      case TvDirection.down:
        return sendKey(TvKey.down);
      case TvDirection.left:
        return sendKey(TvKey.left);
      case TvDirection.right:
        return sendKey(TvKey.right);
    }
  }

  /// Adjust absolute volume (0 - 100).
  Future<void> setVolume(int volume);

  /// Change mute status.
  Future<void> setMute(bool mute);

  /// Send text string to TV input field.
  Future<void> sendText(String text);

  /// Sends a Wake-on-LAN magic packet to wake/power on the TV from standby.
  Future<void> turnOn();

  /// Turn off or put TV into standby mode.
  Future<void> powerOff();
  /// Clean up client resources.
  void dispose();
}
