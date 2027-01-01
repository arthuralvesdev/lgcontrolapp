import 'dart:async';

import '../core/constants.dart';
import '../models/connection_state.dart';
import '../models/discovered_tv.dart';
import '../models/remote_button.dart';
import '../models/tv_connection_state.dart' as core_state;
import '../models/tv_device.dart';
import '../models/tv_key.dart';
import '../models/tv_volume.dart';
import '../services/device_storage.dart';
import '../services/ssdp_discovery.dart';
import '../services/wake_on_lan.dart';
import '../services/webos_client.dart';
import 'tv_client.dart';

/// Real network client implementing [TvClient] using the LG webOS protocol.
///
/// Bridges the UI controllers with [WebOsClient], [SsdpDiscoveryService],
/// [DeviceStorage], and [WakeOnLanService].
class WebOsTvClient implements TvClient {
  WebOsTvClient({
    WebOsClient? webOsClient,
    SsdpDiscoveryService? discoveryService,
    DeviceStorage? storage,
    WakeOnLanService? wolService,
  })  : _storage = storage ?? DeviceStorage(),
        _discoveryService = discoveryService ?? SsdpDiscoveryService(),
        _wolService = wolService ?? const WakeOnLanService() {
    _webOsClient = webOsClient ?? WebOsClient(storage: _storage);
    _initListeners();
  }

  late final WebOsClient _webOsClient;
  final SsdpDiscoveryService _discoveryService;
  final DeviceStorage _storage;
  final WakeOnLanService _wolService;

  final _connectionStateController =
      StreamController<TvConnectionState>.broadcast();
  final _discoveredDevicesController =
      StreamController<List<TvDevice>>.broadcast();
  StreamSubscription<DiscoveredTv>? _discoverySub;
  TvConnectionState _currentState = TvConnectionState.disconnected;
  TvDevice? _activeDevice;
  final List<TvDevice> _discoveredDevices = [];
  StreamSubscription<core_state.TvConnectionState>? _webosStateSub;

  void _initListeners() {
    _webosStateSub = _webOsClient.stateStream.listen((webosState) {
      final mappedState = _mapCoreState(webosState);
      if (_currentState != mappedState) {
        _currentState = mappedState;
        if (!_connectionStateController.isClosed) {
          _connectionStateController.add(_currentState);
        }
      }
    });
  }

  TvConnectionState _mapCoreState(core_state.TvConnectionState state) {
    switch (state) {
      case core_state.TvConnectionState.disconnected:
        return TvConnectionState.disconnected;
      case core_state.TvConnectionState.connecting:
        return TvConnectionState.connecting;
      case core_state.TvConnectionState.pairingPrompt:
        return TvConnectionState.pairingPromptNeeded;
      case core_state.TvConnectionState.connected:
        return TvConnectionState.connected;
      case core_state.TvConnectionState.error:
        return TvConnectionState.error;
    }
  }

  RemoteButton? _mapTvKeyToRemoteButton(TvKey key) {
    switch (key) {
      case TvKey.up:
        return RemoteButton.up;
      case TvKey.down:
        return RemoteButton.down;
      case TvKey.left:
        return RemoteButton.left;
      case TvKey.right:
        return RemoteButton.right;
      case TvKey.enter:
        return RemoteButton.enter;
      case TvKey.back:
        return RemoteButton.back;
      case TvKey.home:
        return RemoteButton.home;
      case TvKey.menu:
        return RemoteButton.menu;
      case TvKey.exit:
        return RemoteButton.exit;
      case TvKey.info:
        return RemoteButton.info;
      case TvKey.power:
      case TvKey.powerOff:
        return RemoteButton.power;
      case TvKey.volumeUp:
        return RemoteButton.volumeUp;
      case TvKey.volumeDown:
        return RemoteButton.volumeDown;
      case TvKey.mute:
        return RemoteButton.mute;
      case TvKey.channelUp:
        return RemoteButton.channelUp;
      case TvKey.channelDown:
        return RemoteButton.channelDown;
      case TvKey.play:
        return RemoteButton.play;
      case TvKey.pause:
        return RemoteButton.pause;
      case TvKey.stop:
        return RemoteButton.stop;
      case TvKey.rewind:
        return RemoteButton.rewind;
      case TvKey.fastForward:
        return RemoteButton.fastForward;
      case TvKey.num0:
        return RemoteButton.num0;
      case TvKey.num1:
        return RemoteButton.num1;
      case TvKey.num2:
        return RemoteButton.num2;
      case TvKey.num3:
        return RemoteButton.num3;
      case TvKey.num4:
        return RemoteButton.num4;
      case TvKey.num5:
        return RemoteButton.num5;
      case TvKey.num6:
        return RemoteButton.num6;
      case TvKey.num7:
        return RemoteButton.num7;
      case TvKey.num8:
        return RemoteButton.num8;
      case TvKey.num9:
        return RemoteButton.num9;
      case TvKey.red:
        return RemoteButton.red;
      case TvKey.green:
        return RemoteButton.green;
      case TvKey.yellow:
        return RemoteButton.yellow;
      case TvKey.blue:
        return RemoteButton.blue;
      case TvKey.aspectRatio:
        return RemoteButton.aspect;
      case TvKey.caption:
        return RemoteButton.cc;
      case TvKey.input:
        return null;
    }
  }

  @override
  Stream<TvConnectionState> get connectionStateStream =>
      _connectionStateController.stream;

  @override
  TvConnectionState get currentState => _currentState;

  @override
  Stream<List<TvDevice>> get discoveredDevicesStream =>
      _discoveredDevicesController.stream;

  @override
  List<TvDevice> get discoveredDevices => List.unmodifiable(_discoveredDevices);

  @override
  Stream<TvVolume> get volumeStream => _webOsClient.volumeStream;

  /// The most recently targeted TV device for connection.
  TvDevice? get activeDevice => _activeDevice;

  @override
  Future<void> connect(TvDevice device) async {
    _activeDevice = device;
    final clientKey =
        device.clientKey ?? await _storage.loadClientKey(device.host);
    final bool? isSecure =
        device.port == WebOsConstants.defaultWsPort ? false : null;
    await _webOsClient.connect(
      device.host,
      port: device.port,
      isSecure: isSecure,
      clientKey: clientKey,
    );
  }

  @override
  Future<void> disconnect() async {
    await _webOsClient.disconnect();
  }

  @override
  Future<void> startDiscovery({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    _discoveredDevices.clear();
    if (!_discoveredDevicesController.isClosed) {
      _discoveredDevicesController.add(List.unmodifiable(_discoveredDevices));
    }

    _currentState = TvConnectionState.discovering;
    if (!_connectionStateController.isClosed) {
      _connectionStateController.add(_currentState);
    }

    await _discoverySub?.cancel();
    _discoverySub = _discoveryService.discover(timeout: timeout).listen(
      (tv) {
        final device = TvDevice(
          id: tv.uuid ?? tv.host,
          name: tv.name,
          host: tv.host,
          modelName: tv.model,
        );

        final existingIndex =
            _discoveredDevices.indexWhere((d) => d.host == device.host);
        if (existingIndex >= 0) {
          _discoveredDevices[existingIndex] = device;
        } else {
          _discoveredDevices.add(device);
        }

        if (!_discoveredDevicesController.isClosed) {
          _discoveredDevicesController
              .add(List.unmodifiable(_discoveredDevices));
        }
      },
      onDone: () {
        if (_currentState == TvConnectionState.discovering) {
          _currentState = _webOsClient.isConnected
              ? TvConnectionState.connected
              : TvConnectionState.disconnected;
          if (!_connectionStateController.isClosed) {
            _connectionStateController.add(_currentState);
          }
        }
      },
      onError: (_) {
        if (_currentState == TvConnectionState.discovering) {
          _currentState = TvConnectionState.disconnected;
          if (!_connectionStateController.isClosed) {
            _connectionStateController.add(_currentState);
          }
        }
      },
    );
  }

  @override
  Future<void> stopDiscovery() async {
    await _discoverySub?.cancel();
    _discoverySub = null;
    if (_currentState == TvConnectionState.discovering) {
      _currentState = _webOsClient.isConnected
          ? TvConnectionState.connected
          : TvConnectionState.disconnected;
      if (!_connectionStateController.isClosed) {
        _connectionStateController.add(_currentState);
      }
    }
  }

  @override
  Future<void> sendKey(TvKey key) async {
    if (key == TvKey.home) {
      await _webOsClient.sendHome();
      return;
    }
    if (key == TvKey.power || key == TvKey.powerOff) {
      await _webOsClient.powerOff();
      return;
    }
    if (key == TvKey.volumeUp) {
      await _webOsClient.volumeUp();
      return;
    }
    if (key == TvKey.volumeDown) {
      await _webOsClient.volumeDown();
      return;
    }
    if (key == TvKey.mute) {
      await _webOsClient.toggleMute();
      return;
    }

    final button = _mapTvKeyToRemoteButton(key);
    if (button != null) {
      await _webOsClient.sendButton(button);
    }
  }

  @override
  Future<void> sendDirection(TvDirection direction) async {
    switch (direction) {
      case TvDirection.up:
        return _webOsClient.sendButton(RemoteButton.up);
      case TvDirection.down:
        return _webOsClient.sendButton(RemoteButton.down);
      case TvDirection.left:
        return _webOsClient.sendButton(RemoteButton.left);
      case TvDirection.right:
        return _webOsClient.sendButton(RemoteButton.right);
    }
  }

  @override
  Future<void> setVolume(int volume) async {
    await _webOsClient.setVolume(volume);
  }

  @override
  Future<void> setMute(bool mute) async {
    await _webOsClient.setMute(mute);
  }

  @override
  Future<void> sendText(String text) async {
    await _webOsClient.insertText(text);
  }

  @override
  Future<void> turnOn() async {
    final active = _activeDevice;
    if (active != null) {
      final storedDevices = await _storage.loadAllDevices();
      DiscoveredTv? matched;
      for (final d in storedDevices) {
        if (d.host == active.host) {
          matched = d;
          break;
        }
      }
      final targetMac = matched?.mac ?? _webOsClient.currentDevice?.mac;
      if (targetMac != null && targetMac.isNotEmpty) {
        await _wolService.wake(targetMac, targetHost: active.host);
      }
      await connect(active);
      return;
    }

    final lastDevice = await _storage.loadLastDevice();
    final targetMac = lastDevice?.mac;
    if (targetMac != null && targetMac.isNotEmpty) {
      await _wolService.wake(targetMac, targetHost: lastDevice?.host);
    }
    if (lastDevice != null) {
      final device = TvDevice(
        id: lastDevice.uuid ?? lastDevice.host,
        name: lastDevice.name,
        host: lastDevice.host,
        port: lastDevice.port,
        modelName: lastDevice.model,
      );
      await connect(device);
    }
  }

  @override
  Future<void> powerOff() async {
    await _webOsClient.powerOff();
  }

  /// Wakes the TV from standby via Wake-on-LAN magic packet.
  Future<void> wakeOnLan({String? mac, String? host}) async {
    final targetMac = mac ?? _webOsClient.currentDevice?.mac;
    if (targetMac != null && targetMac.isNotEmpty) {
      await _wolService.wake(targetMac, targetHost: host);
    }
  }

  @override
  void dispose() {
    _webosStateSub?.cancel();
    _discoverySub?.cancel();
    _connectionStateController.close();
    _discoveredDevicesController.close();
    _webOsClient.dispose();
  }
}
