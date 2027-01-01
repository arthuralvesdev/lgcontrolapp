import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../client/tv_client.dart';
import '../models/connection_state.dart';
import '../models/tv_device.dart';
import '../models/tv_key.dart';
import '../models/tv_volume.dart';

/// Abstract reactive controller interface decoupling Flutter UI from network protocol logic.
abstract class TvRemoteController extends ChangeNotifier {
  /// Current connection lifecycle state.
  TvConnectionState get connectionState;

  /// Error message when [connectionState] is [TvConnectionState.error].
  String? get errorMessage;

  /// The currently targeted or connected TV device.
  TvDevice? get activeDevice;

  /// List of TVs discovered during network scan.
  List<TvDevice> get discoveredDevices;

  /// List of saved/favorite TV devices persisted locally.
  List<TvDevice> get savedDevices;

  /// Whether a network discovery scan is currently active.
  bool get isDiscovering;

  /// Whether remote is currently connected and ready.
  bool get isConnected => connectionState == TvConnectionState.connected;

  /// Whether TV is currently prompting the user on screen.
  bool get isPairingPromptNeeded =>
      connectionState == TvConnectionState.pairingPromptNeeded;

  /// Current audio volume level (0 - 100).
  int get volume;

  /// Whether audio is muted.
  bool get isMuted;

  /// App-perceived TV power status.
  bool get isPowerOn;

  // Connection management
  Future<void> startDiscovery({Duration timeout = const Duration(seconds: 5)});
  Future<void> stopDiscovery();
  Future<void> connect(TvDevice device);
  Future<void> connectToIp(String host, {int port = 3001, String? name});
  Future<void> disconnect();

  // Saved devices persistence
  Future<void> saveDevice(TvDevice device);
  Future<void> forgetDevice(String deviceId);

  // Remote key operations
  Future<void> sendKey(TvKey key);
  Future<void> sendDirection(TvDirection direction);
  Future<void> select();
  Future<void> back();
  Future<void> home();
  Future<void> menu();
  Future<void> exit();
  Future<void> info();
  Future<void> power();
  Future<void> turnOn();
  Future<void> powerOff();

  // Volume & Audio
  Future<void> volumeUp();
  Future<void> volumeDown();
  Future<void> setVolume(int volume);
  Future<void> toggleMute();

  // Media
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> rewind();
  Future<void> fastForward();

  // Text entry
  Future<void> sendText(String text);

  // Error recovery
  void clearError();
}

/// Concrete default reactive implementation of [TvRemoteController]
/// backed by an injectable [TvClient] and local [SharedPreferences].
class DefaultTvRemoteController extends TvRemoteController {
  DefaultTvRemoteController({
    required TvClient client,
    SharedPreferences? preferences,
  })  : _client = client,
        _preferences = preferences {
    _init();
  }

  final TvClient _client;
  SharedPreferences? _preferences;

  StreamSubscription<TvConnectionState>? _stateSub;
  StreamSubscription<List<TvDevice>>? _devicesSub;
  StreamSubscription<TvVolume>? _volumeSub;

  TvConnectionState _connectionState = TvConnectionState.disconnected;
  String? _errorMessage;
  TvDevice? _activeDevice;
  List<TvDevice> _discoveredDevices = [];
  List<TvDevice> _savedDevices = [];
  int _volume = 25;
  bool _isMuted = false;
  bool _isPowerOn = false;
  bool _disposed = false;

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  static const String _savedDevicesKey = 'saved_tv_devices';

  void _init() {
    _connectionState = _client.currentState;
    _isPowerOn = _connectionState == TvConnectionState.connected;
    _stateSub = _client.connectionStateStream.listen((state) {
      _connectionState = state;
      if (state == TvConnectionState.connected) {
        _isPowerOn = true;
        if (_activeDevice != null) {
          _saveRecentDevice(_activeDevice!);
        }
      } else if (state == TvConnectionState.disconnected) {
        _isPowerOn = false;
      }
      notifyListeners();
    }, onError: (Object err) {
      _connectionState = TvConnectionState.error;
      _errorMessage = err.toString();
      notifyListeners();
    });

    _devicesSub = _client.discoveredDevicesStream.listen((devices) {
      _discoveredDevices = devices;
      notifyListeners();
    });

    _volumeSub = _client.volumeStream.listen((tvVolume) {
      final clampedVolume = tvVolume.volume.clamp(0, 100);
      if (_volume != clampedVolume || _isMuted != tvVolume.isMuted) {
        _volume = clampedVolume;
        _isMuted = tvVolume.isMuted;
        notifyListeners();
      }
    });

    _loadSavedDevices();
  }

  Future<void> _loadSavedDevices() async {
    try {
      _preferences ??= await SharedPreferences.getInstance();
      final jsonList = _preferences?.getStringList(_savedDevicesKey) ?? [];
      _savedDevices = jsonList
          .map((item) =>
              TvDevice.fromJson(json.decode(item) as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (_) {
      // Graceful fallback if storage fails
    }
  }

  Future<void> _persistSavedDevices() async {
    try {
      _preferences ??= await SharedPreferences.getInstance();
      final list = _savedDevices.map((d) => json.encode(d.toJson())).toList();
      await _preferences?.setStringList(_savedDevicesKey, list);
    } catch (_) {}
  }

  Future<void> _saveRecentDevice(TvDevice device) async {
    final updated = device.copyWith(
      lastConnected: DateTime.now(),
      isSaved: true,
    );
    final index = _savedDevices.indexWhere((d) => d.id == updated.id);
    if (index >= 0) {
      _savedDevices[index] = updated;
    } else {
      _savedDevices.insert(0, updated);
    }
    await _persistSavedDevices();
    notifyListeners();
  }

  @override
  TvConnectionState get connectionState => _connectionState;

  @override
  String? get errorMessage => _errorMessage;

  @override
  TvDevice? get activeDevice => _activeDevice;

  @override
  List<TvDevice> get discoveredDevices => List.unmodifiable(_discoveredDevices);

  @override
  List<TvDevice> get savedDevices => List.unmodifiable(_savedDevices);

  @override
  bool get isDiscovering => _connectionState == TvConnectionState.discovering;

  @override
  int get volume => _volume;

  @override
  bool get isMuted => _isMuted;

  @override
  bool get isPowerOn => _isPowerOn;

  @override
  Future<void> startDiscovery(
      {Duration timeout = const Duration(seconds: 5)}) async {
    _errorMessage = null;
    try {
      await _client.startDiscovery(timeout: timeout);
    } catch (e) {
      _errorMessage = 'Discovery failed: $e';
      _connectionState = TvConnectionState.error;
      notifyListeners();
    }
  }

  @override
  Future<void> stopDiscovery() async {
    try {
      await _client.stopDiscovery();
    } catch (_) {}
  }

  @override
  Future<void> connect(TvDevice device) async {
    _activeDevice = device;
    _errorMessage = null;
    notifyListeners();
    try {
      await _client.connect(device);
      _connectionState = _client.currentState;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Connection failed: $e';
      _connectionState = TvConnectionState.error;
      notifyListeners();
    }
  }

  @override
  Future<void> connectToIp(String host, {int port = 3001, String? name}) async {
    final trimmedHost = host.trim();
    if (trimmedHost.isEmpty) {
      _errorMessage = 'Please enter a valid IP address';
      _connectionState = TvConnectionState.error;
      notifyListeners();
      return;
    }

    final device = TvDevice(
      id: 'manual-$trimmedHost',
      name: name?.trim().isNotEmpty == true
          ? name!.trim()
          : 'LG TV ($trimmedHost)',
      host: trimmedHost,
      port: port,
      isSaved: true,
    );
    await connect(device);
  }

  @override
  Future<void> disconnect() async {
    try {
      await _client.disconnect();
    } finally {
      _connectionState = TvConnectionState.disconnected;
      _isPowerOn = false;
      _activeDevice = null;
      notifyListeners();
    }
  }

  @override
  Future<void> saveDevice(TvDevice device) async {
    final index = _savedDevices.indexWhere((d) => d.id == device.id);
    if (index >= 0) {
      _savedDevices[index] = device.copyWith(isSaved: true);
    } else {
      _savedDevices.add(device.copyWith(isSaved: true));
    }
    await _persistSavedDevices();
    notifyListeners();
  }

  @override
  Future<void> forgetDevice(String deviceId) async {
    _savedDevices.removeWhere((d) => d.id == deviceId);
    await _persistSavedDevices();
    notifyListeners();
  }

  @override
  Future<void> sendKey(TvKey key) async {
    try {
      await _client.sendKey(key);
    } catch (e) {
      _handleCommandError('Failed to send ${key.name}: $e');
    }
  }

  @override
  Future<void> sendDirection(TvDirection direction) async {
    try {
      await _client.sendDirection(direction);
    } catch (e) {
      _handleCommandError('Failed to navigate: $e');
    }
  }

  @override
  Future<void> select() => sendKey(TvKey.enter);

  @override
  Future<void> back() => sendKey(TvKey.back);

  @override
  Future<void> home() => sendKey(TvKey.home);

  @override
  Future<void> menu() => sendKey(TvKey.menu);

  @override
  Future<void> exit() => sendKey(TvKey.exit);

  @override
  Future<void> info() => sendKey(TvKey.info);

  @override
  Future<void> turnOn() async {
    try {
      _connectionState = TvConnectionState.connecting;
      notifyListeners();
      await _client.turnOn();
      _isPowerOn = true;
      notifyListeners();
    } catch (e) {
      _handleCommandError('Failed to turn on TV via Wake-on-LAN: $e');
    }
  }

  @override
  Future<void> power() async {
    if (_isPowerOn && isConnected) {
      await powerOff();
    } else {
      await turnOn();
    }
  }

  @override
  Future<void> powerOff() async {
    try {
      await _client.powerOff();
      _isPowerOn = false;
      _connectionState = TvConnectionState.disconnected;
      notifyListeners();
    } catch (e) {
      _handleCommandError('Failed to turn off TV: $e');
    }
  }

  @override
  Future<void> volumeUp() async {
    if (_volume < 100) {
      _volume++;
      _isMuted = false;
      notifyListeners();
    }
    await sendKey(TvKey.volumeUp);
  }

  @override
  Future<void> volumeDown() async {
    if (_volume > 0) {
      _volume--;
      notifyListeners();
    }
    await sendKey(TvKey.volumeDown);
  }

  @override
  Future<void> setVolume(int volume) async {
    _volume = volume.clamp(0, 100);
    _isMuted = false;
    notifyListeners();
    try {
      await _client.setVolume(_volume);
    } catch (e) {
      _handleCommandError('Failed to set volume: $e');
    }
  }

  @override
  Future<void> toggleMute() async {
    _isMuted = !_isMuted;
    notifyListeners();
    await sendKey(TvKey.mute);
  }

  @override
  Future<void> play() => sendKey(TvKey.play);

  @override
  Future<void> pause() => sendKey(TvKey.pause);

  @override
  Future<void> stop() => sendKey(TvKey.stop);

  @override
  Future<void> rewind() => sendKey(TvKey.rewind);

  @override
  Future<void> fastForward() => sendKey(TvKey.fastForward);

  @override
  Future<void> sendText(String text) async {
    try {
      await _client.sendText(text);
    } catch (e) {
      _handleCommandError('Failed to send text: $e');
    }
  }

  @override
  void clearError() {
    _errorMessage = null;
    if (_connectionState == TvConnectionState.error) {
      _connectionState = TvConnectionState.disconnected;
    }
    notifyListeners();
  }

  void _handleCommandError(String error) {
    _errorMessage = error;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stateSub?.cancel();
    _devicesSub?.cancel();
    _volumeSub?.cancel();
    super.dispose();
  }
}
