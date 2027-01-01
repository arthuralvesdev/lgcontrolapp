import 'dart:async';
import '../models/connection_state.dart';
import '../models/tv_device.dart';
import '../models/tv_key.dart';
import '../models/tv_volume.dart';
import 'tv_client.dart';

/// In-memory mock implementation of [TvClient] for UI testing, previews,
/// and decoupled development without physical TV or network hardware.
class MockTvClient implements TvClient {
  MockTvClient({
    TvConnectionState initialState = TvConnectionState.disconnected,
    bool simulatePairing = false,
    Duration asyncDelay = Duration.zero,
  })  : _currentState = initialState,
        _simulatePairing = simulatePairing,
        _asyncDelay = asyncDelay;

  final bool _simulatePairing;
  final Duration _asyncDelay;
  TvConnectionState _currentState;
  final _stateController = StreamController<TvConnectionState>.broadcast();
  final _devicesController = StreamController<List<TvDevice>>.broadcast();
  final _volumeController = StreamController<TvVolume>.broadcast();

  List<TvDevice> _discovered = [];
  final List<TvKey> sentKeys = [];
  final List<String> sentTexts = [];
  int volume = 20;
  bool isMuted = false;
  bool isPowerOn = false;
  TvDevice? currentDevice;

  @override
  Stream<TvConnectionState> get connectionStateStream =>
      _stateController.stream;

  @override
  TvConnectionState get currentState => _currentState;

  @override
  Stream<List<TvDevice>> get discoveredDevicesStream =>
      _devicesController.stream;

  @override
  List<TvDevice> get discoveredDevices => List.unmodifiable(_discovered);

  @override
  Stream<TvVolume> get volumeStream => _volumeController.stream;

  void emitVolume(TvVolume tvVolume) {
    volume = tvVolume.volume.clamp(0, 100);
    isMuted = tvVolume.isMuted;
    if (!_volumeController.isClosed) {
      _volumeController.add(tvVolume);
    }
  }

  void setMockState(TvConnectionState state) {
    _currentState = state;
    _stateController.add(state);
  }

  @override
  Future<void> connect(TvDevice device) async {
    currentDevice = device;
    setMockState(TvConnectionState.connecting);

    if (_asyncDelay > Duration.zero) {
      await Future<void>.delayed(_asyncDelay);
    }

    if (_simulatePairing && device.clientKey == null) {
      setMockState(TvConnectionState.pairingPromptNeeded);
      if (_asyncDelay > Duration.zero) {
        await Future<void>.delayed(_asyncDelay);
      }
    }

    setMockState(TvConnectionState.connected);
  }

  @override
  Future<void> disconnect() async {
    currentDevice = null;
    setMockState(TvConnectionState.disconnected);
  }

  @override
  Future<void> startDiscovery(
      {Duration timeout = const Duration(seconds: 3)}) async {
    setMockState(TvConnectionState.discovering);
    _discovered = [];
    _devicesController.add(_discovered);

    if (_asyncDelay > Duration.zero) {
      await Future<void>.delayed(_asyncDelay);
    }

    _discovered = [
      const TvDevice(
        id: 'tv-lg-oled-55c1',
        name: 'LG OLED55C1 (Living Room)',
        host: '192.168.1.120',
        port: 3001,
        modelName: 'OLED55C1PUB',
      ),
      const TvDevice(
        id: 'tv-lg-nano-bedroom',
        name: 'LG NanoCell 43" (Bedroom)',
        host: '192.168.1.145',
        port: 3001,
        modelName: '43NANO75UPA',
      ),
    ];
    _devicesController.add(_discovered);
  }

  @override
  Future<void> stopDiscovery() async {
    if (_currentState == TvConnectionState.discovering) {
      setMockState(TvConnectionState.disconnected);
    }
  }

  @override
  Future<void> sendKey(TvKey key) async {
    sentKeys.add(key);
    if (key == TvKey.volumeUp) {
      if (volume < 100) volume++;
      isMuted = false;
    } else if (key == TvKey.volumeDown) {
      if (volume > 0) volume--;
    } else if (key == TvKey.mute) {
      isMuted = !isMuted;
    }
  }

  @override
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

  @override
  Future<void> setVolume(int volume) async {
    this.volume = volume.clamp(0, 100);
    isMuted = false;
  }

  @override
  Future<void> setMute(bool mute) async {
    isMuted = mute;
  }

  @override
  Future<void> sendText(String text) async {
    sentTexts.add(text);
  }

  @override
  Future<void> turnOn() async {
    isPowerOn = true;
    setMockState(TvConnectionState.connected);
  }

  @override
  Future<void> powerOff() async {
    isPowerOn = false;
    setMockState(TvConnectionState.disconnected);
  }

  @override
  void dispose() {
    _stateController.close();
    _devicesController.close();
    _volumeController.close();
  }
}
