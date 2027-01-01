import 'dart:async';

import '../core/tv_client.dart';
import '../models/discovered_tv.dart';
import '../models/remote_button.dart';
import '../models/tv_app_info.dart';
import '../models/tv_connection_state.dart';
import '../models/tv_external_input.dart';
import '../models/tv_volume.dart';

/// Mock implementation of [TvClient] for offline testing, UI development,
/// and automated verification without a physical LG webOS TV.
class MockTvClient implements TvClient {
  final _stateController = StreamController<TvConnectionState>.broadcast();
  final _volumeController = StreamController<TvVolume>.broadcast();
  final _foregroundAppController = StreamController<String>.broadcast();

  TvConnectionState _currentState = TvConnectionState.disconnected;
  TvVolume _currentVolume = const TvVolume(
    volume: 20,
    isMuted: false,
    maxVolume: 100,
    soundOutput: 'tv_speaker',
  );
  String? _foregroundApp = 'com.webos.app.home';
  DiscoveredTv? _currentDevice;
  String? _clientKey;

  // --- Inspection / Recording lists for assertions in tests ---
  final List<RemoteButton> sentButtons = [];
  final List<String> sentButtonNames = [];
  final List<({int dx, int dy, bool isDown})> sentPointerMoves = [];
  int clickCount = 0;
  final List<({int dx, int dy})> sentScrolls = [];
  final List<String> launchedApps = [];
  final List<String> closedApps = [];
  final List<String> insertedTexts = [];
  int enterKeyCount = 0;
  int deleteCharactersCount = 0;
  bool isPoweredOff = false;
  bool wolTriggered = false;
  final List<String> switchedInputs = [];
  final List<String> rawRequests = [];

  // --- Mock Behavior Configurations ---
  bool simulatePairingPrompt = false;
  Duration simulatedPairingDelay = const Duration(milliseconds: 100);
  bool shouldFailConnect = false;
  String? powerState = 'Active';

  List<TvAppInfo> installedApps = [
    const TvAppInfo(
      id: 'netflix',
      title: 'Netflix',
      icon: 'http://127.0.0.1/icons/netflix.png',
      isFavorite: true,
    ),
    const TvAppInfo(
      id: 'youtube.leanback.v4',
      title: 'YouTube',
      icon: 'http://127.0.0.1/icons/youtube.png',
      isFavorite: true,
    ),
    const TvAppInfo(
      id: 'amazon',
      title: 'Prime Video',
      icon: 'http://127.0.0.1/icons/prime.png',
    ),
    const TvAppInfo(
      id: 'com.disney.disneyplus-prod',
      title: 'Disney+',
      icon: 'http://127.0.0.1/icons/disney.png',
      isFavorite: true,
    ),
    const TvAppInfo(
      id: 'com.webos.app.livetv',
      title: 'Live TV',
      icon: 'http://127.0.0.1/icons/livetv.png',
    ),
    const TvAppInfo(
      id: 'com.webos.app.home',
      title: 'Home Dashboard',
      icon: 'http://127.0.0.1/icons/home.png',
    ),
  ];

  List<TvExternalInput> externalInputs = [
    const TvExternalInput(
      id: 'HDMI_1',
      label: 'HDMI 1',
      port: 1,
      connected: true,
      appId: 'com.webos.app.hdmi1',
      osdName: 'PlayStation 5',
    ),
    const TvExternalInput(
      id: 'HDMI_2',
      label: 'HDMI 2 (eARC)',
      port: 2,
      connected: true,
      appId: 'com.webos.app.hdmi2',
      osdName: 'Soundbar eARC',
    ),
    const TvExternalInput(
      id: 'HDMI_3',
      label: 'HDMI 3',
      port: 3,
      connected: false,
      appId: 'com.webos.app.hdmi3',
    ),
    const TvExternalInput(
      id: 'HDMI_4',
      label: 'HDMI 4',
      port: 4,
      connected: false,
      appId: 'com.webos.app.hdmi4',
    ),
  ];

  @override
  Stream<TvConnectionState> get stateStream => _stateController.stream;

  @override
  TvConnectionState get currentState => _currentState;

  @override
  bool get isConnected => _currentState == TvConnectionState.connected;

  @override
  DiscoveredTv? get currentDevice => _currentDevice;

  @override
  String? get clientKey => _clientKey;

  @override
  Stream<TvVolume> get volumeStream => _volumeController.stream;

  @override
  TvVolume? get currentVolume => _currentVolume;

  @override
  Stream<String> get foregroundAppStream => _foregroundAppController.stream;

  void _setState(TvConnectionState state) {
    _currentState = state;
    if (!_stateController.isClosed) {
      _stateController.add(state);
    }
  }

  void _setVolume(TvVolume volume) {
    _currentVolume = volume;
    if (!_volumeController.isClosed) {
      _volumeController.add(volume);
    }
  }

  void _setForegroundApp(String appId) {
    _foregroundApp = appId;
    if (!_foregroundAppController.isClosed) {
      _foregroundAppController.add(appId);
    }
  }

  @override
  Future<void> connect(
    String host, {
    int? port,
    bool? isSecure,
    String? clientKey,
    String? mac,
    Duration timeout = const Duration(seconds: 90),
  }) async {
    _setState(TvConnectionState.connecting);
    _currentDevice = DiscoveredTv(
      host: host,
      port: port ?? 3001,
      mac: mac ?? '',
      name: 'Mock LG TV ($host)',
    );

    if (simulatedPairingDelay > Duration.zero) {
      await Future.delayed(simulatedPairingDelay);
    }

    if (shouldFailConnect) {
      _setState(TvConnectionState.error);
      throw Exception('Mock connection failed: rejected by user or timeout');
    }

    if (clientKey == null && simulatePairingPrompt) {
      _setState(TvConnectionState.pairingPrompt);
      if (simulatedPairingDelay > Duration.zero) {
        await Future.delayed(simulatedPairingDelay);
      }
    }

    _clientKey = clientKey ?? 'mock_client_key_12345';
    isPoweredOff = false;
    _setState(TvConnectionState.connected);
  }

  @override
  Future<void> disconnect() async {
    _setState(TvConnectionState.disconnected);
  }

  @override
  Future<void> sendButton(RemoteButton button) async {
    sentButtons.add(button);
    sentButtonNames.add(button.webosName);
  }

  @override
  Future<void> sendButtonByName(String buttonName) async {
    sentButtonNames.add(buttonName);
    final btn = RemoteButton.fromWebosName(buttonName);
    if (btn != null) {
      sentButtons.add(btn);
    }
  }

  @override
  Future<void> movePointer(int dx, int dy, {bool isDown = false}) async {
    final clampedDx = dx.clamp(-80, 80);
    final clampedDy = dy.clamp(-80, 80);
    sentPointerMoves.add((dx: clampedDx, dy: clampedDy, isDown: isDown));
  }

  @override
  Future<void> clickPointer() async {
    clickCount++;
  }

  @override
  Future<void> scrollPointer(int dx, int dy) async {
    sentScrolls.add((dx: dx, dy: dy));
  }

  @override
  Future<void> sendHome() async {
    // webOS 6.x Clean Home Navigation pattern:
    // If current foreground app is a 3rd party user app, close it before HOME
    final fg = _foregroundApp;
    if (fg != null &&
        fg.isNotEmpty &&
        !fg.startsWith('com.webos.') &&
        !fg.startsWith('com.lge.')) {
      await closeApp(fg);
    }
    await sendButton(RemoteButton.home);
    _setForegroundApp('com.webos.app.home');
  }

  @override
  Future<void> setVolume(int level) async {
    final clamped = level.clamp(0, 100);
    _setVolume(_currentVolume.copyWith(volume: clamped));
  }

  @override
  Future<void> volumeUp() async {
    setVolume(_currentVolume.volume + 1);
  }

  @override
  Future<void> volumeDown() async {
    setVolume(_currentVolume.volume - 1);
  }

  @override
  Future<void> setMute(bool mute) async {
    _setVolume(_currentVolume.copyWith(isMuted: mute));
  }

  @override
  Future<void> toggleMute() async {
    setMute(!_currentVolume.isMuted);
  }

  @override
  Future<void> play() async => mediaControl('play');

  @override
  Future<void> pause() async => mediaControl('pause');

  @override
  Future<void> stop() async => mediaControl('stop');

  @override
  Future<void> rewind() async => mediaControl('rewind');

  @override
  Future<void> fastForward() async => mediaControl('fastForward');

  @override
  Future<void> mediaControl(String command) async {
    rawRequests.add('media.controls/$command');
  }

  @override
  Future<void> launchApp(String appId, {Map<String, dynamic>? params}) async {
    launchedApps.add(appId);
    _setForegroundApp(appId);
  }

  @override
  Future<void> closeApp(String appId) async {
    closedApps.add(appId);
    if (_foregroundApp == appId) {
      _setForegroundApp('com.webos.app.home');
    }
  }

  @override
  Future<List<TvAppInfo>> listApps() async {
    return List.unmodifiable(installedApps);
  }

  @override
  Future<String?> getForegroundApp() async {
    return _foregroundApp;
  }

  @override
  Future<List<TvExternalInput>> listInputs() async {
    return List.unmodifiable(externalInputs);
  }

  @override
  Future<void> switchInput(String inputId) async {
    switchedInputs.add(inputId);
    final matched = externalInputs.firstWhere(
      (i) => i.id == inputId,
      orElse: () => TvExternalInput(
        id: inputId,
        label: inputId,
        connected: true,
        appId: 'com.webos.app.${inputId.toLowerCase()}',
      ),
    );
    _setForegroundApp(matched.appId);
  }

  @override
  Future<void> insertText(String text, {bool replace = false}) async {
    insertedTexts.add(text);
  }

  @override
  Future<void> sendEnterKey() async {
    enterKeyCount++;
  }

  @override
  Future<void> deleteCharacters(int count) async {
    deleteCharactersCount += count;
  }

  @override
  Future<void> powerOff() async {
    isPoweredOff = true;
    powerState = 'Standby';
    await disconnect();
  }

  @override
  Future<String?> getPowerState() async {
    return powerState;
  }

  @override
  Future<void> wakeOnLan({String? mac, String? host}) async {
    wolTriggered = true;
    isPoweredOff = false;
    powerState = 'Active';
  }

  @override
  Future<Map<String, dynamic>> request(
    String uri, [
    Map<String, dynamic>? payload,
    Duration timeout = const Duration(seconds: 15),
  ]) async {
    rawRequests.add(uri);
    return {'returnValue': true, if (payload != null) ...payload};
  }

  @override
  Stream<Map<String, dynamic>> subscribe(String uri) {
    rawRequests.add('subscribe:$uri');
    return const Stream.empty();
  }

  @override
  Future<void> unsubscribe(String subscriptionId) async {
    rawRequests.add('unsubscribe:$subscriptionId');
  }

  @override
  void dispose() {
    _stateController.close();
    _volumeController.close();
    _foregroundAppController.close();
  }
}
