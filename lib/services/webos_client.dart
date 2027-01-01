import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../core/constants.dart';
import '../core/sha256.dart';
import '../core/tv_client.dart';
import '../models/discovered_tv.dart';
import '../models/remote_button.dart';
import '../models/tv_app_info.dart';
import '../models/tv_connection_state.dart';
import '../models/tv_external_input.dart';
import '../models/tv_volume.dart';
import 'device_storage.dart';
import 'ssdp_discovery.dart';
import 'wake_on_lan.dart';

/// Production-grade LG webOS 6.x TV client implementing the complete SSAP protocol,
/// pointer input socket transport, TOFU TLS certificate verification, and auto-reconnection.
class WebOsClient implements TvClient {
  final DeviceStorage? _storage;
  final WakeOnLanService _wolService;
  final HttpClient? _customHttpClient;
  final Duration _defaultTimeout;
  final Duration _pairingTimeout;
  final bool _autoReconnect;

  // Stream Controllers
  final _stateController = StreamController<TvConnectionState>.broadcast();
  final _volumeController = StreamController<TvVolume>.broadcast();
  final _foregroundAppController = StreamController<String>.broadcast();

  // Active Connection State
  TvConnectionState _currentState = TvConnectionState.disconnected;
  String? _host;
  int _port;
  bool _isSecure;
  String? _mac;
  String? _clientKey;
  String? _storedCertFingerprint;
  String? _pendingCertFingerprint;
  DiscoveredTv? _currentDevice;
  TvVolume? _currentVolume;
  String? _foregroundApp;

  // Sockets & HTTP Client
  HttpClient? _ownedHttpClient;
  WebSocket? _mainSocket;
  WebSocket? _pointerSocket;
  Future<void>? _pointerAcquireFuture;

  // Request & Subscription Tracking
  int _seqId = 0;
  final Map<String, Completer<Map<String, dynamic>>> _pendingRequests = {};
  final Map<String, StreamController<Map<String, dynamic>>> _subscriptions = {};
  Completer<void>? _pairingCompleter;

  // Timers & Reconnection
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;
  bool _isManualDisconnect = false;
  bool _suppressConnectionLoss = false;

  // Command Debouncing
  DateTime _lastButtonTime = DateTime.fromMillisecondsSinceEpoch(0);
  String? _lastButtonName;
  static const Duration _buttonDebounceInterval = Duration(milliseconds: 40);

  WebOsClient({
    DeviceStorage? storage,
    WakeOnLanService? wolService,
    HttpClient? customHttpClient,
    int port = WebOsConstants.defaultWssPort,
    bool isSecure = true,
    Duration defaultTimeout = WebOsConstants.defaultRequestTimeout,
    Duration pairingTimeout = WebOsConstants.pairingTimeout,
    bool autoReconnect = true,
  })  : _storage = storage,
        _wolService = wolService ?? const WakeOnLanService(),
        _customHttpClient = customHttpClient,
        _port = port,
        _isSecure = isSecure,
        _defaultTimeout = defaultTimeout,
        _pairingTimeout = pairingTimeout,
        _autoReconnect = autoReconnect;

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
    if (_currentState != state) {
      _currentState = state;
      if (!_stateController.isClosed) {
        _stateController.add(state);
      }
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

  /// Returns the shared HttpClient configured with Trust-On-First-Use (TOFU)
  /// certificate validation, creating one if needed.
  HttpClient _getOrCreateHttpClient() {
    if (_customHttpClient != null) return _customHttpClient;
    if (_ownedHttpClient != null) return _ownedHttpClient!;

    final client = HttpClient();
    client.badCertificateCallback =
        (X509Certificate cert, String host, int port) {
      // 1. Host Boundary Enforcement: Local RFC 1918 / Loopback only
      if (!SsdpDiscoveryService.isPrivateIPv4(host) &&
          host != 'localhost' &&
          host != '127.0.0.1') {
        return false;
      }

      // 2. Compute SHA-256 fingerprint of DER leaf certificate
      final fingerprint = Sha256.digest(cert.der);

      // 3. TOFU verification against stored fingerprint
      final stored = _storedCertFingerprint;
      if (stored != null && stored.isNotEmpty) {
        if (fingerprint.toLowerCase() != stored.toLowerCase()) {
          // Security Alert: Certificate changed or device spoofed
          return false;
        }
        return true;
      }

      // First time connection: record fingerprint until user completes pairing
      _pendingCertFingerprint = fingerprint;
      return true;
    };

    _ownedHttpClient = client;
    return client;
  }

  @override
  Future<void> connect(
    String host, {
    int? port,
    bool? isSecure,
    String? clientKey,
    String? mac,
    Duration? timeout,
  }) async {
    _isManualDisconnect = false;
    _suppressConnectionLoss = false;
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();

    _host = host;
    if (port != null) {
      _port = port;
    }
    if (isSecure != null) {
      _isSecure = isSecure;
    } else if (port == WebOsConstants.defaultWsPort) {
      _isSecure = false;
    } else if (port == WebOsConstants.defaultWssPort) {
      _isSecure = true;
    }
    _mac = mac ?? _mac;
    _clientKey = clientKey ?? _clientKey;

    // Load stored credentials if available
    final storage = _storage;
    if (storage != null) {
      _clientKey ??= await storage.loadClientKey(host);
      _storedCertFingerprint ??= await storage.loadCertFingerprint(host);
    }

    _currentDevice = DiscoveredTv(
      host: host,
      port: _port,
      mac: _mac ?? '',
      name: 'LG TV ($host)',
    );

    _setState(TvConnectionState.connecting);

    try {
      final scheme = _isSecure ? 'wss' : 'ws';
      final wsUrl = '$scheme://$host:$_port/';
      final socket = await WebSocket.connect(
        wsUrl,
        customClient: _getOrCreateHttpClient(),
      ).timeout(const Duration(seconds: 15));

      _mainSocket = socket;

      // Listen for incoming SSAP messages
      socket.listen(
        _onMainSocketMessage,
        onError: _onMainSocketError,
        onDone: _onMainSocketDone,
      );

      // Initiate registration handshake
      _pairingCompleter = Completer<void>();

      final regPayload = WebOsConstants.createRegistrationPayload(
        clientKey: _clientKey,
      );

      final regEnvelope = {
        'type': 'register',
        'id': 'register_0',
        'payload': regPayload,
      };

      socket.add(json.encode(regEnvelope));

      final effectiveTimeout = timeout ?? _pairingTimeout;
      await _pairingCompleter!.future.timeout(effectiveTimeout);
    } catch (e) {
      _suppressConnectionLoss = true;
      _setState(TvConnectionState.error);
      await _cleanupSockets();
      rethrow;
    }
  }

  void _onMainSocketMessage(dynamic raw) {
    if (raw is! String) return;

    try {
      final map = json.decode(raw) as Map<String, dynamic>;
      final type = map['type'] as String?;
      final id = map['id']?.toString();
      final payload = map['payload'] as Map<String, dynamic>? ?? {};

      // 1. Registration flow
      if (id == 'register_0') {
        if (type == 'response' && payload['pairingType'] == 'PROMPT') {
          // TV displaying on-screen prompt
          _setState(TvConnectionState.pairingPrompt);
          return;
        }

        if (type == 'registered') {
          final returnedKey = payload['client-key'] as String?;
          if (returnedKey != null && returnedKey.isNotEmpty) {
            _clientKey = returnedKey;
          }

          // Commit credentials to storage on successful pairing
          final storage = _storage;
          final host = _host;
          if (storage != null && host != null) {
            if (_clientKey != null) {
              storage.saveClientKey(host, _clientKey!);
            }
            if (_pendingCertFingerprint != null) {
              _storedCertFingerprint = _pendingCertFingerprint;
              storage.saveCertFingerprint(host, _pendingCertFingerprint!);
            }
            if (_currentDevice != null) {
              storage.saveDevice(_currentDevice!, clientKey: _clientKey);
            }
          }

          _reconnectAttempts = 0;
          _setState(TvConnectionState.connected);

          if (_pairingCompleter != null && !_pairingCompleter!.isCompleted) {
            _pairingCompleter!.complete();
          }

          // Post-connection setup
          _startHeartbeat();
          _acquirePointerSocket();
          _subscribeVolume();
          _subscribeForegroundApp();
          return;
        }

        if (type == 'error') {
          final errorMsg = map['error'] as String? ?? 'Pairing rejected';
          _clientKey = null;
          final storage = _storage;
          final host = _host;
          if (storage != null && host != null) {
            storage.deleteClientKey(host);
          }
          if (_pairingCompleter != null && !_pairingCompleter!.isCompleted) {
            _pairingCompleter!.completeError(Exception(errorMsg));
          }
          _setState(TvConnectionState.error);
          return;
        }
      }

      // 2. SSAP Request/Response resolution
      if (id != null && _pendingRequests.containsKey(id)) {
        final completer = _pendingRequests.remove(id);
        if (type == 'error') {
          completer?.completeError(
            Exception(map['error'] ?? 'SSAP request error'),
          );
        } else {
          completer?.complete(payload);
        }
        return;
      }

      // 3. Subscription push notifications
      if (id != null && _subscriptions.containsKey(id)) {
        final subController = _subscriptions[id];
        if (subController != null && !subController.isClosed) {
          subController.add(payload);
        }

        // Intercept built-in state streams
        if (payload.containsKey('volume') ||
            payload.containsKey('volumeStatus')) {
          _setVolume(TvVolume.fromJson(payload));
        }
        if (payload.containsKey('appId')) {
          _setForegroundApp(payload['appId'] as String);
        }
      }
    } catch (_) {
      // Ignore malformed message frames
    }
  }

  void _onMainSocketError(dynamic error) {
    if (_isManualDisconnect || _suppressConnectionLoss) return;
    if (_pairingCompleter != null && !_pairingCompleter!.isCompleted) {
      _pairingCompleter!.completeError(
        error is Object ? error : Exception('Connection error'),
      );
      return;
    }
    _handleConnectionLoss();
  }

  void _onMainSocketDone() {
    if (_isManualDisconnect || _suppressConnectionLoss) return;
    if (_pairingCompleter != null && !_pairingCompleter!.isCompleted) {
      _pairingCompleter!.completeError(
        Exception('Connection closed during handshake'),
      );
      return;
    }
    _handleConnectionLoss();
  }

  void _handleConnectionLoss() {
    _cleanupSockets();
    _setState(TvConnectionState.connecting);

    if (_autoReconnect && !_isManualDisconnect && _host != null) {
      final delaySeconds = (1 << _reconnectAttempts).clamp(1, 16);
      _reconnectAttempts++;
      _reconnectTimer?.cancel();
      _reconnectTimer = Timer(Duration(seconds: delaySeconds), () async {
        if (!_isManualDisconnect && _host != null) {
          try {
            await connect(
              _host!,
              port: _port,
              isSecure: _isSecure,
              clientKey: _clientKey,
              mac: _mac,
            );
          } catch (_) {
            // Keep retrying on failure
          }
        }
      });
    } else {
      _setState(TvConnectionState.disconnected);
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(WebOsConstants.heartbeatInterval, (_) {
      if (_mainSocket != null && isConnected) {
        try {
          _mainSocket!.pingInterval = const Duration(seconds: 10);
        } catch (_) {}
      }
    });
  }

  Future<void> _cleanupSockets() async {
    _heartbeatTimer?.cancel();
    _pointerAcquireFuture = null;
    _pointerSocket?.close();
    _pointerSocket = null;
    _mainSocket?.close();
    _mainSocket = null;
    _ownedHttpClient?.close(force: true);
    _ownedHttpClient = null;

    // Close and clear any active SSAP subscriptions
    for (final controller in _subscriptions.values) {
      if (!controller.isClosed) {
        controller.close();
      }
    }
    _subscriptions.clear();

    // Fail any in-flight requests
    for (final completer in _pendingRequests.values) {
      if (!completer.isCompleted) {
        completer.completeError(Exception('Connection terminated'));
      }
    }
    _pendingRequests.clear();
  }

  @override
  Future<void> disconnect() async {
    _isManualDisconnect = true;
    _reconnectTimer?.cancel();
    if (_pairingCompleter != null && !_pairingCompleter!.isCompleted) {
      _pairingCompleter!.completeError(Exception('Disconnected by user'));
    }
    await _cleanupSockets();
    _setState(TvConnectionState.disconnected);
  }

  // --- Pointer Input Socket Management ---

  Future<void> _acquirePointerSocket() {
    if (_pointerSocket != null || !isConnected) {
      return Future<void>.value();
    }
    if (_pointerAcquireFuture != null) {
      return _pointerAcquireFuture!;
    }

    final future = _doAcquirePointerSocket();
    _pointerAcquireFuture = future;
    return future;
  }

  Future<void> _doAcquirePointerSocket() async {
    try {
      final res = await request(WebOsConstants.uriGetPointerInputSocket);
      final socketPath = res['socketPath'] as String?;
      if (socketPath != null && socketPath.isNotEmpty && isConnected) {
        final socket = await WebSocket.connect(
          socketPath,
          customClient: _getOrCreateHttpClient(),
        ).timeout(const Duration(seconds: 10));

        if (!isConnected) {
          await socket.close();
          return;
        }

        _pointerSocket = socket;
        socket.listen(
          (event) {},
          onError: (_) => _onPointerSocketClosed(),
          onDone: () => _onPointerSocketClosed(),
        );
      }
    } catch (_) {
      // Pointer acquisition will be retried on next user command
    } finally {
      _pointerAcquireFuture = null;
    }
  }

  void _onPointerSocketClosed() {
    _pointerSocket = null;
  }

  Future<void> _sendPointerCommand(String command) async {
    if (!isConnected) {
      throw StateError('Cannot send pointer command: not connected to TV.');
    }

    if (_pointerSocket == null) {
      await _acquirePointerSocket();
    }

    if (_pointerSocket != null) {
      _pointerSocket!.add(command);
    } else {
      throw StateError('Pointer input socket unavailable.');
    }
  }

  // --- Button & Remote Navigation ---

  @override
  Future<void> sendButton(RemoteButton button) async {
    await sendButtonByName(button.webosName);
  }

  @override
  Future<void> sendButtonByName(String buttonName) async {
    // Debounce duplicate button presses within 40ms to avoid double activation
    final now = DateTime.now();
    if (_lastButtonName == buttonName &&
        now.difference(_lastButtonTime) < _buttonDebounceInterval) {
      return;
    }
    _lastButtonTime = now;
    _lastButtonName = buttonName;

    final wire = 'type:button\nname:$buttonName\n\n';
    await _sendPointerCommand(wire);
  }

  @override
  Future<void> movePointer(int dx, int dy, {bool isDown = false}) async {
    // Motion bounds clamped to [-80, 80] per protocol specification
    final clampedDx = dx.clamp(-80, 80);
    final clampedDy = dy.clamp(-80, 80);
    final downFlag = isDown ? 1 : 0;
    final wire = 'type:move\ndx:$clampedDx\ndy:$clampedDy\ndown:$downFlag\n\n';
    await _sendPointerCommand(wire);
  }

  @override
  Future<void> clickPointer() async {
    await _sendPointerCommand('type:click\n\n');
  }

  @override
  Future<void> scrollPointer(int dx, int dy) async {
    final wire = 'type:scroll\ndx:$dx\ndy:$dy\n\n';
    await _sendPointerCommand(wire);
  }

  @override
  Future<void> sendHome() async {
    // webOS 6.x Clean Home Navigation pattern:
    // If the active foreground app is an installed 3rd-party user app (Netflix, YouTube),
    // close it first to prevent background audio stuttering and resource leaks.
    try {
      final fg = await getForegroundApp();
      if (fg != null &&
          fg.isNotEmpty &&
          !fg.startsWith('com.webos.') &&
          !fg.startsWith('com.lge.')) {
        await closeApp(fg);
      }
    } catch (_) {
      // Proceed to HOME even if foreground check fails
    }

    await sendButton(RemoteButton.home);
  }

  // --- Audio Management ---

  void _subscribeVolume() {
    try {
      subscribe(WebOsConstants.uriGetVolume).listen(
        (data) {
          _setVolume(TvVolume.fromJson(data));
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  @override
  Future<void> setVolume(int level) async {
    final clamped = level.clamp(0, 100);
    await request(WebOsConstants.uriSetVolume, {'volume': clamped});
    _setVolume((_currentVolume ?? const TvVolume()).copyWith(volume: clamped));
  }

  @override
  Future<void> volumeUp() async {
    await request(WebOsConstants.uriVolumeUp);
  }

  @override
  Future<void> volumeDown() async {
    await request(WebOsConstants.uriVolumeDown);
  }

  @override
  Future<void> setMute(bool mute) async {
    await request(WebOsConstants.uriSetMute, {'mute': mute});
    _setVolume((_currentVolume ?? const TvVolume()).copyWith(isMuted: mute));
  }

  @override
  Future<void> toggleMute() async {
    final currentMute = _currentVolume?.isMuted ?? false;
    await setMute(!currentMute);
  }

  // --- Media Controls ---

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
    final uri = 'ssap://media.controls/$command';
    await request(uri);
  }

  // --- Application & Launcher Management ---

  void _subscribeForegroundApp() {
    try {
      subscribe(WebOsConstants.uriGetForegroundAppInfo).listen(
        (data) {
          final appId = data['appId'] as String?;
          if (appId != null && appId.isNotEmpty) {
            _setForegroundApp(appId);
          }
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  @override
  Future<void> launchApp(String appId, {Map<String, dynamic>? params}) async {
    await request(
      WebOsConstants.uriLaunchApp,
      {'id': appId, if (params != null) 'params': params},
    );
    _setForegroundApp(appId);
  }

  @override
  Future<void> closeApp(String appId) async {
    await request(WebOsConstants.uriCloseApp, {'id': appId});
  }

  @override
  Future<List<TvAppInfo>> listApps() async {
    final res = await request(WebOsConstants.uriListLaunchPoints);
    final rawList = res['launchPoints'] as List<dynamic>? ?? [];
    final favorites = await _storage?.loadFavorites() ?? [];

    return rawList.map((item) {
      final map = item as Map<String, dynamic>;
      final id = map['id'] as String? ?? '';
      return TvAppInfo(
        id: id,
        title: map['title'] as String? ?? '',
        icon: map['icon'] as String?,
        bgImage: map['bgImage'] as String?,
        params: map['params'] as Map<String, dynamic>?,
        isFavorite: favorites.contains(id),
      );
    }).toList();
  }

  @override
  Future<String?> getForegroundApp() async {
    final res = await request(WebOsConstants.uriGetForegroundAppInfo);
    return res['appId'] as String? ?? _foregroundApp;
  }

  // --- External Inputs & HDMI ---

  @override
  Future<List<TvExternalInput>> listInputs() async {
    final res = await request(WebOsConstants.uriGetExternalInputList);
    final rawDevices = res['devices'] as List<dynamic>? ?? [];

    return rawDevices.map((d) {
      return TvExternalInput.fromJson(d as Map<String, dynamic>);
    }).toList();
  }

  @override
  Future<void> switchInput(String inputId) async {
    await request(WebOsConstants.uriSwitchInput, {'inputId': inputId});
  }

  // --- Text Input (IME / Virtual Keyboard) ---

  @override
  Future<void> insertText(String text, {bool replace = false}) async {
    await request(
      WebOsConstants.uriImeInsertText,
      {'text': text, 'replace': replace ? 1 : 0},
    );
  }

  @override
  Future<void> sendEnterKey() async {
    await request(WebOsConstants.uriImeSendEnterKey);
  }

  @override
  Future<void> deleteCharacters(int count) async {
    await request(WebOsConstants.uriImeDeleteCharacters, {'count': count});
  }

  // --- Power & Wake-on-LAN ---

  @override
  Future<void> powerOff() async {
    try {
      await request(WebOsConstants.uriTurnOff);
    } catch (_) {
      await request(WebOsConstants.uriTurnOffFallback);
    }
    await disconnect();
  }

  @override
  Future<String?> getPowerState() async {
    final res = await request(WebOsConstants.uriGetPowerState);
    return res['state'] as String?;
  }

  @override
  Future<void> wakeOnLan({String? mac, String? host}) async {
    final targetMac = mac ?? _mac ?? _currentDevice?.mac;
    if (targetMac == null || targetMac.isEmpty) {
      throw ArgumentError(
        'MAC address required for Wake-on-LAN: provide mac parameter or pair TV with MAC.',
      );
    }
    await _wolService.wake(targetMac, targetHost: host ?? _host);
  }

  // --- Low-Level SSAP Messaging ---

  @override
  Future<Map<String, dynamic>> request(
    String uri, [
    Map<String, dynamic>? payload,
    Duration? timeout,
  ]) async {
    if (_mainSocket == null || !isConnected) {
      throw StateError(
          'Cannot send SSAP request "$uri": TV client is not connected.');
    }

    final id = 'req_${++_seqId}';
    final completer = Completer<Map<String, dynamic>>();
    _pendingRequests[id] = completer;

    final envelope = {
      'type': 'request',
      'id': id,
      'uri': uri,
      if (payload != null) 'payload': payload,
    };

    _mainSocket!.add(json.encode(envelope));

    final effectiveTimeout = timeout ?? _defaultTimeout;
    return completer.future.timeout(
      effectiveTimeout,
      onTimeout: () {
        _pendingRequests.remove(id);
        throw TimeoutException(
            'SSAP request timed out after $effectiveTimeout: $uri');
      },
    );
  }

  @override
  Stream<Map<String, dynamic>> subscribe(String uri) {
    if (_mainSocket == null || !isConnected) {
      throw StateError(
          'Cannot subscribe to "$uri": TV client is not connected.');
    }

    final id = 'sub_${++_seqId}';
    final controller = StreamController<Map<String, dynamic>>.broadcast();
    _subscriptions[id] = controller;

    final envelope = {
      'type': 'subscribe',
      'id': id,
      'uri': uri,
    };

    _mainSocket!.add(json.encode(envelope));

    return controller.stream;
  }

  @override
  Future<void> unsubscribe(String subscriptionId) async {
    final controller = _subscriptions.remove(subscriptionId);
    controller?.close();

    if (_mainSocket != null && isConnected) {
      final envelope = {
        'type': 'unsubscribe',
        'id': subscriptionId,
      };
      _mainSocket!.add(json.encode(envelope));
    }
  }

  @override
  void dispose() {
    disconnect();
    _stateController.close();
    _volumeController.close();
    _foregroundAppController.close();
  }
}
