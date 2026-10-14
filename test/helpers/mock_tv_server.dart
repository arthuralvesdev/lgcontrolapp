import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Self-signed X.509 certificate and RSA private key in PEM format for TLS testing.
const String _testCertPem = '''
-----BEGIN CERTIFICATE-----
MIIDCTCCAfGgAwIBAgIURhUCbDiozfRqp/XKnuxQl6PsxgEwDQYJKoZIhvcNAQEL
BQAwFDESMBAGA1UEAwwJMTI3LjAuMC4xMB4XDTI2MTAxNDIwNTMwOVoXDTI3MTAx
NDIwNTMwOVowFDESMBAGA1UEAwwJMTI3LjAuMC4xMIIBIjANBgkqhkiG9w0BAQEF
AAOCAQ8AMIIBCgKCAQEAtQRZ+JEe6Sp4ciefh6gf67y26EgnPwGLtQGY+NnwY2Yy
oEBAdyOELOvzyrUnPXIOxd0IWkd0UCu/Yi+1uxW49P63y8D+Hu2qA6V0uhOApwVT
ztIib+Gt/H0n86DWVwDHe9ZVyz3A7FMKizSv7SvSw+YTFCgmmcr9gGyhmHT1Lav7
7Vuof1R82bagUvbJrNQyDLb/auF/ILKGRnl919OgZkM9iQkkRITx6vdW+YmFf4Qy
m++3DsTwUAVQ6/MRajFH8zI5etVFaLfJZVg169TRgPTVDn3SORA0ftTxk+YNeoT4
2ZjwSI2Sth086QUXuaxAClD2Ob0rm7HEMaVxoo3ixQIDAQABo1MwUTAdBgNVHQ4E
FgQUZU0XrOJqQHUTa7/VWQPI52zCWrYwHwYDVR0jBBgwFoAUZU0XrOJqQHUTa7/V
WQPI52zCWrYwDwYDVR0TAQH/BAUwAwEB/zANBgkqhkiG9w0BAQsFAAOCAQEAfXQD
+vR2WDj4pr73ukl1zuSean4ak4SCKsLZT3oKONgt2tqjr1+YhEvBoHXliZbRG9X/
1nRe4T+YWy8iDgBBF2EZAUTC4XXBdgRCLK37jXSeMe6BF9mEQJ5jntqAveIZUH0S
/h0T2OnBczcqYjE1jz9HaqBIsnghIl4R5oVGfbBVNFJEODNQWj1EQoQxrmq5yuJL
kBngXn5q2pWxi7BgB6Zs3V9tIe0mGaM4OswHoUD4kZ5qX5SNsj8Ipvt66oSPCUc1
8wN82bXkWnlrx5rV566RzaZTfS1B9uEiRdNQrvVcRYQ1ZCxB53wr1JzU2NM7s9Xb
YVLR1EeFqWckBphKjw==
-----END CERTIFICATE-----
''';

const String _testKeyPem = '''
-----BEGIN PRIVATE KEY-----
MIIEvwIBADANBgkqhkiG9w0BAQEFAASCBKkwggSlAgEAAoIBAQC1BFn4kR7pKnhy
J5+HqB/rvLboSCc/AYu1AZj42fBjZjKgQEB3I4Qs6/PKtSc9cg7F3QhaR3RQK79i
L7W7Fbj0/rfLwP4e7aoDpXS6E4CnBVPO0iJv4a38fSfzoNZXAMd71lXLPcDsUwqL
NK/tK9LD5hMUKCaZyv2AbKGYdPUtq/vtW6h/VHzZtqBS9sms1DIMtv9q4X8gsoZG
eX3X06BmQz2JCSREhPHq91b5iYV/hDKb77cOxPBQBVDr8xFqMUfzMjl61UVot8ll
WDXr1NGA9NUOfdI5EDR+1PGT5g16hPjZmPBIjZK2HTzpBRe5rEAKUPY5vSubscQx
pXGijeLFAgMBAAECggEAKE3PuoiVWVUbfE9WNd45PUPHdfCazGyLrsGsTbw4yej3
XLbxo5VE2LuwjHHJSuUaZPPR6EgAndkfw7zbucwcYnBUfAl8i2ZfdHBijQvKmWWW
Q3aGNGMLWiyDuLsW/kguImSWtaoKSpQyxMv2X9hiFTwlA1ftQFDyIKYPVOK1tHU2
rWPUw+InVzFN4DKm9NUCMyicshqInaim+hgHhQ9iEchm86Hg5l/fE+yT04Z/aSgC
HHsZoJkN1wDefKH/LvYD7oMK1m2DHiR2IR+pt83j9DltVgiFOUStbBerVA+GW5vL
ecqQD7iidR0Z9QM6a62WNUOgbrPTW9LVlTbylA1MAQKBgQDhJF4KsLldImeO9TrZ
KvgWD/EXKy1FORFBuoJGtOyHQhbwugjj2ZI6E1Myp5MQ1Gi2i6gJcNB7zXqm0C47
1OLoc9V6BHtlQ0RcpeSaVwocKP3U0J+hmExAVbKFWbZ7mbjVCiNlNxP+hLg/Gc8T
nFx6w9JHD1JyogksOkYb+AdHowKBgQDN08DycZKBhFmlRQXrUsXPfkSBms4ktVyx
+OU43yHrpaxtcIfAReHHxpg3Z/UALugzAJwP8CdKH3oBuzLxWxwToOyVeLscksql
6bxmZcf5zDioZDiovKlzThkHh7/yzju8IikE/jwRJQ0l6aV28NH7rnZxprFsWYzH
i1zzyfdydwKBgQCqmyJgO3bbqnyLCi2j7zm7ji0Ff4R4ljwLcMfTyLoL7PrxRCgE
cRSryYUcN3vsHumSmtWlAcYaaqTsz4iZckLYHx6/rbHMFGMzScqnYhmZKT7gC49L
ptrxTX9QKaFsnBpB5cLYqhoOnof32RjgJXa22Lj5fBTgJQWKbEZAX300vQKBgQCp
965CxuSrzYZVwwzjSgQNl4Cs4hBPIfE9CoMHlsMlHDeqXB3N+ic7WNUEE/WuxA19
aIh3ZOKdBCc1XMfxpUInN2GHAR7KtrFflwe8K1qa/jjfXXuoY7sue5SRslkhAYs0
jaT/+Y3Svpz/7NR1xuIwCt7GdVfYWI63jW8h5mtPewKBgQCXUeUVi0Pj8EoeT8vw
zqWjy7yQR+n4Sp/7dIVFefsPwumZbK0lPTGmF7mX2ptOtVQGhq8MueqMr++NNmPq
btnnIdKusZOrl2hAl6QrHPlagQisTFa+VOrZpyD6lQfm8hZvs2XHB+q25v/ebI3g
2MOTMR9HClcLrQyXOtzSwcCsJA==
-----END PRIVATE KEY-----
''';

/// In-memory Mock WebOS WebSocket server for testing WebOS TV clients offline.
///
/// Simulates:
/// - Registration with PROMPT response and clientKey token delivery.
/// - Returning pointer socket path and handling button, move, click, and scroll commands.
/// - SSAP endpoints: volume, mute, power, apps, text insertion.
/// - Simulating network failures, timeouts, rejection, and disconnections.
class MockTvServer {
  HttpServer? _server;
  int _port = 0;
  bool _useTls = false;
  final List<WebSocket> _mainSockets = [];
  final List<WebSocket> _pointerSockets = [];

  // Configuration & State
  int volume = 25;
  bool isMuted = false;
  String powerState = 'Active';
  bool isPoweredOff = false;
  String foregroundApp = 'com.webos.app.home';
  String registeredKey = 'mock_client_key_12345';
  String validClientKey = 'valid_stored_key';
  // Behavior Controls
  bool rejectPairing = false;
  bool autoApprovePairing = true;
  Duration promptDelay = const Duration(milliseconds: 50);
  bool simulateTimeout = false;
  Duration? responseDelay;
  bool disconnectOnNextMessage = false;

  // Recorded Interactions
  final List<Map<String, dynamic>> receivedRegistrations = [];
  final List<Map<String, dynamic>> receivedRequests = [];
  final List<String> receivedButtons = [];
  final List<({int dx, int dy, bool down})> receivedPointerMoves = [];
  int clickCount = 0;
  final List<({int dx, int dy})> receivedScrolls = [];
  final List<String> launchedAppIds = [];
  final List<String> closedAppIds = [];
  final List<String> insertedTexts = [];
  int enterKeyCount = 0;
  final List<int> deleteCharCounts = [];
  final List<String> mediaCommands = [];
  final List<String> switchedInputs = [];

  // Active Subscriptions: subId -> WebSocket
  final Map<String, WebSocket> _volumeSubscriptions = {};
  final Map<String, WebSocket> _powerSubscriptions = {};
  final Map<String, WebSocket> _appSubscriptions = {};

  // Pending pairing completers (when autoApprovePairing is false)
  final Map<String, ({WebSocket socket, String id})> _pendingPairings = {};

  int get port => _port;
  String get host => '127.0.0.1';
  bool get isRunning => _server != null;

  String get pointerPath => '/ws/input/mock-pointer-socket';

  String get wsUrl {
    final scheme = _useTls ? 'wss' : 'ws';
    return '$scheme://$host:$port/';
  }

  String get pointerWsUrl {
    final scheme = _useTls ? 'wss' : 'ws';
    return '$scheme://$host:$port$pointerPath';
  }

  /// Starts the mock TV WebSocket server.
  ///
  /// If [useTls] is true, binds a secure HTTPS server using an in-memory self-signed certificate.
  /// If [port] is 0, uses an ephemeral available port.
  Future<void> start({int port = 0, bool useTls = false}) async {
    _useTls = useTls;
    if (useTls) {
      final sec = SecurityContext();
      sec.useCertificateChainBytes(utf8.encode(_testCertPem));
      sec.usePrivateKeyBytes(utf8.encode(_testKeyPem));
      _server = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        port,
        sec,
      );
    } else {
      _server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    }
    _port = _server!.port;
    _server!.listen(_handleHttpRequest);
  }

  /// Stops the mock TV server and closes all active client sockets.
  Future<void> stop() async {
    await simulateDisconnection();
    await _server?.close(force: true);
    _server = null;
  }

  /// Immediately terminates all active client WebSocket connections.
  Future<void> simulateDisconnection({int closeCode = 1000}) async {
    for (final ws in List<WebSocket>.from(_mainSockets)) {
      try {
        await ws.close(closeCode, 'Simulated disconnection');
      } catch (_) {}
    }
    _mainSockets.clear();

    for (final ws in List<WebSocket>.from(_pointerSockets)) {
      try {
        await ws.close(closeCode, 'Simulated pointer disconnection');
      } catch (_) {}
    }
    _pointerSockets.clear();
    _volumeSubscriptions.clear();
    _powerSubscriptions.clear();
    _appSubscriptions.clear();
    _pendingPairings.clear();
  }

  /// Manually approves pairing for a waiting registration.
  void approvePairing({String? id}) {
    if (id != null && _pendingPairings.containsKey(id)) {
      final pending = _pendingPairings.remove(id)!;
      _sendRegisteredResponse(pending.socket, pending.id);
    } else if (_pendingPairings.isNotEmpty) {
      final firstKey = _pendingPairings.keys.first;
      final pending = _pendingPairings.remove(firstKey)!;
      _sendRegisteredResponse(pending.socket, pending.id);
    }
  }

  /// Manually rejects pairing for a waiting registration.
  void rejectPendingPairing({String? id}) {
    if (id != null && _pendingPairings.containsKey(id)) {
      final pending = _pendingPairings.remove(id)!;
      _sendError(
          pending.socket, pending.id, '403 Forbidden: User rejected pairing');
    } else if (_pendingPairings.isNotEmpty) {
      final firstKey = _pendingPairings.keys.first;
      final pending = _pendingPairings.remove(firstKey)!;
      _sendError(
          pending.socket, pending.id, '403 Forbidden: User rejected pairing');
    }
  }

  /// Updates volume and pushes notification to any active subscribers.
  void setVolume(int newVolume, {bool? muted}) {
    volume = newVolume.clamp(0, 100);
    if (muted != null) isMuted = muted;
    _notifyVolumeSubscribers();
  }

  /// Updates mute and pushes notification to any active subscribers.
  void setMute(bool muted) {
    isMuted = muted;
    _notifyVolumeSubscribers();
  }

  /// Updates foreground application and pushes notification to subscribers.
  void setForegroundApp(String appId) {
    foregroundApp = appId;
    _notifyAppSubscribers();
  }

  void _handleHttpRequest(HttpRequest request) async {
    if (WebSocketTransformer.isUpgradeRequest(request)) {
      final path = request.uri.path;
      final socket = await WebSocketTransformer.upgrade(request);

      if (path == pointerPath) {
        _pointerSockets.add(socket);
        socket.listen(
          (message) => _handlePointerMessage(socket, message),
          onDone: () => _pointerSockets.remove(socket),
          onError: (_) => _pointerSockets.remove(socket),
        );
      } else {
        _mainSockets.add(socket);
        socket.listen(
          (message) => _handleMainMessage(socket, message),
          onDone: () {
            _mainSockets.remove(socket);
            _cleanSubscriptionsForSocket(socket);
          },
          onError: (_) {
            _mainSockets.remove(socket);
            _cleanSubscriptionsForSocket(socket);
          },
        );
      }
    } else {
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.text
        ..write('Mock WebOS TV Server')
        ..close();
    }
  }

  void _cleanSubscriptionsForSocket(WebSocket socket) {
    _volumeSubscriptions.removeWhere((_, ws) => ws == socket);
    _powerSubscriptions.removeWhere((_, ws) => ws == socket);
    _appSubscriptions.removeWhere((_, ws) => ws == socket);
  }

  void _handleMainMessage(WebSocket socket, dynamic rawMessage) async {
    if (disconnectOnNextMessage) {
      disconnectOnNextMessage = false;
      await socket.close(1006, 'Forced network drop');
      return;
    }

    if (simulateTimeout) {
      // Intentionally drop / never respond to simulate timeout
      return;
    }

    if (responseDelay != null) {
      await Future.delayed(responseDelay!);
    }

    Map<String, dynamic> jsonMsg;
    try {
      jsonMsg = jsonDecode(rawMessage.toString()) as Map<String, dynamic>;
    } catch (_) {
      return;
    }

    final type = jsonMsg['type'] as String? ?? '';
    final id = jsonMsg['id']?.toString() ?? '';
    final uri = jsonMsg['uri'] as String? ?? '';
    final payload = (jsonMsg['payload'] as Map<String, dynamic>?) ?? {};

    if (type == 'register') {
      _handleRegister(socket, id, payload);
    } else if (type == 'request') {
      receivedRequests.add(jsonMsg);
      _handleSsapRequest(socket, id, uri, payload);
    } else if (type == 'subscribe') {
      _handleSubscribe(socket, id, uri);
    } else if (type == 'unsubscribe') {
      _handleUnsubscribe(id);
    }
  }

  void _handleRegister(
      WebSocket socket, String id, Map<String, dynamic> payload) {
    receivedRegistrations.add(payload);

    if (rejectPairing) {
      _sendError(
        socket,
        id,
        '403 Forbidden: User rejected pairing or invalid client-key',
      );
      return;
    }

    final clientKey = payload['client-key']?.toString();
    if (clientKey != null && clientKey.isNotEmpty) {
      // Reconnection with client-key
      if (clientKey == validClientKey || clientKey == registeredKey) {
        _sendRegisteredResponse(socket, id, clientKey: clientKey);
      } else {
        _sendError(socket, id, '403 Forbidden: Invalid client-key');
      }
      return;
    }

    // First-time pairing flow: send PROMPT response
    _sendJson(socket, {
      'type': 'response',
      'id': id,
      'payload': {'pairingType': 'PROMPT'},
    });

    if (autoApprovePairing) {
      Timer(promptDelay, () {
        if (_mainSockets.contains(socket)) {
          _sendRegisteredResponse(socket, id);
        }
      });
    } else {
      _pendingPairings[id] = (socket: socket, id: id);
    }
  }

  void _sendRegisteredResponse(WebSocket socket, String id,
      {String? clientKey}) {
    _sendJson(socket, {
      'type': 'registered',
      'id': id,
      'payload': {'client-key': clientKey ?? registeredKey},
    });
  }

  void _handleSsapRequest(
    WebSocket socket,
    String id,
    String uri,
    Map<String, dynamic> payload,
  ) {
    switch (uri) {
      // --- Pointer Input Socket ---
      case 'ssap://com.webos.service.networkinput/getPointerInputSocket':
        _sendSuccess(socket, id, {
          'socketPath': pointerWsUrl,
        });
        break;

      // --- Volume & Audio ---
      case 'ssap://audio/getVolume':
        _sendSuccess(socket, id, _buildVolumePayload());
        break;

      case 'ssap://audio/setVolume':
        if (payload.containsKey('volume')) {
          volume = (payload['volume'] as num).toInt().clamp(0, 100);
          _notifyVolumeSubscribers();
        }
        _sendSuccess(socket, id, {});
        break;

      case 'ssap://audio/volumeUp':
        volume = (volume + 1).clamp(0, 100);
        _notifyVolumeSubscribers();
        _sendSuccess(socket, id, {});
        break;

      case 'ssap://audio/volumeDown':
        volume = (volume - 1).clamp(0, 100);
        _notifyVolumeSubscribers();
        _sendSuccess(socket, id, {});
        break;

      case 'ssap://audio/setMute':
        if (payload.containsKey('mute')) {
          isMuted = payload['mute'] == true;
          _notifyVolumeSubscribers();
        }
        _sendSuccess(socket, id, {});
        break;

      // --- System & Power ---
      case 'ssap://system/turnOff':
      case 'ssap://com.webos.service.tvpower/power/turnOff':
        isPoweredOff = true;
        powerState = 'Standby';
        _sendSuccess(socket, id, {});
        _notifyPowerSubscribers();
        break;

      case 'ssap://com.webos.service.tvpower/power/getPowerState':
        _sendSuccess(socket, id, {
          'state': powerState,
          'processing': 'none',
        });
        break;

      // --- Applications ---
      case 'ssap://com.webos.applicationManager/listLaunchPoints':
        _sendSuccess(socket, id, {
          'launchPoints': [
            {'id': 'netflix', 'title': 'Netflix'},
            {'id': 'youtube.leanback.v4', 'title': 'YouTube'},
            {'id': 'amazon', 'title': 'Prime Video'},
            {'id': 'com.webos.app.home', 'title': 'Home'},
          ],
        });
        break;

      case 'ssap://com.webos.applicationManager/getForegroundAppInfo':
        _sendSuccess(socket, id, {
          'appId': foregroundApp,
          'windowId': '',
          'processId': '',
        });
        break;

      case 'ssap://system.launcher/launch':
        final appId = payload['id']?.toString() ?? '';
        launchedAppIds.add(appId);
        foregroundApp = appId;
        _notifyAppSubscribers();
        _sendSuccess(
            socket, id, {'sessionId': 'sess_1', 'processId': 'proc_1'});
        break;

      case 'ssap://system.launcher/close':
        final appId = payload['id']?.toString() ?? '';
        closedAppIds.add(appId);
        _sendSuccess(socket, id, {});
        break;

      // --- Text Input (IME) ---
      case 'ssap://com.webos.service.ime/insertText':
        final text = payload['text']?.toString() ?? '';
        insertedTexts.add(text);
        _sendSuccess(socket, id, {});
        break;

      case 'ssap://com.webos.service.ime/sendEnterKey':
        enterKeyCount++;
        _sendSuccess(socket, id, {});
        break;

      case 'ssap://com.webos.service.ime/deleteCharacters':
        final count = (payload['count'] as num?)?.toInt() ?? 1;
        deleteCharCounts.add(count);
        _sendSuccess(socket, id, {});
        break;

      // --- External Inputs ---
      case 'ssap://tv/getExternalInputList':
        _sendSuccess(socket, id, {
          'devices': [
            {'id': 'HDMI_1', 'label': 'PlayStation 5', 'connected': true},
            {'id': 'HDMI_2', 'label': 'HDMI 2', 'connected': true},
            {'id': 'HDMI_3', 'label': 'HDMI 3', 'connected': false},
          ],
        });
        break;

      case 'ssap://tv/switchInput':
        final inputId = payload['inputId']?.toString() ?? '';
        switchedInputs.add(inputId);
        _sendSuccess(socket, id, {});
        break;

      // --- Media Controls ---
      case 'ssap://media.controls/play':
      case 'ssap://media.controls/pause':
      case 'ssap://media.controls/stop':
      case 'ssap://media.controls/rewind':
      case 'ssap://media.controls/fastForward':
        final cmd = uri.split('/').last;
        mediaCommands.add(cmd);
        _sendSuccess(socket, id, {});
        break;

      default:
        _sendSuccess(socket, id, {});
    }
  }

  void _handleSubscribe(WebSocket socket, String id, String uri) {
    if (uri == 'ssap://audio/getVolume') {
      _volumeSubscriptions[id] = socket;
      _sendSuccess(socket, id, _buildVolumePayload());
    } else if (uri == 'ssap://com.webos.service.tvpower/power/getPowerState') {
      _powerSubscriptions[id] = socket;
      _sendSuccess(socket, id, {'state': powerState});
    } else if (uri ==
        'ssap://com.webos.applicationManager/getForegroundAppInfo') {
      _appSubscriptions[id] = socket;
      _sendSuccess(socket, id, {'appId': foregroundApp});
    } else {
      _sendSuccess(socket, id, {});
    }
  }

  void _handleUnsubscribe(String id) {
    _volumeSubscriptions.remove(id);
    _powerSubscriptions.remove(id);
    _appSubscriptions.remove(id);
  }

  void _notifyVolumeSubscribers() {
    final payload = _buildVolumePayload();
    for (final entry in _volumeSubscriptions.entries) {
      _sendJson(entry.value, {
        'type': 'response',
        'id': entry.key,
        'payload': payload,
      });
    }
  }

  void _notifyPowerSubscribers() {
    for (final entry in _powerSubscriptions.entries) {
      _sendJson(entry.value, {
        'type': 'response',
        'id': entry.key,
        'payload': {'state': powerState},
      });
    }
  }

  void _notifyAppSubscribers() {
    for (final entry in _appSubscriptions.entries) {
      _sendJson(entry.value, {
        'type': 'response',
        'id': entry.key,
        'payload': {'appId': foregroundApp},
      });
    }
  }

  Map<String, dynamic> _buildVolumePayload() => {
        'volume': volume,
        'muted': isMuted,
        'volumeStatus': {
          'volume': volume,
          'muteStatus': isMuted,
          'soundOutput': 'tv_speaker',
          'maxVolume': 100,
        },
      };

  void _handlePointerMessage(WebSocket socket, dynamic rawMessage) {
    final text = rawMessage.toString();
    final blocks = text.split('\n\n');

    for (final block in blocks) {
      if (block.trim().isEmpty) continue;
      final lines = block.split('\n');
      final map = <String, String>{};

      for (final line in lines) {
        final colon = line.indexOf(':');
        if (colon > 0) {
          map[line.substring(0, colon).trim()] =
              line.substring(colon + 1).trim();
        }
      }

      final type = map['type'];
      if (type == 'button') {
        final name = map['name'] ?? '';
        receivedButtons.add(name);
      } else if (type == 'move') {
        final dx = int.tryParse(map['dx'] ?? '0') ?? 0;
        final dy = int.tryParse(map['dy'] ?? '0') ?? 0;
        final down = (map['down'] ?? '0') == '1';
        receivedPointerMoves.add((dx: dx, dy: dy, down: down));
      } else if (type == 'click') {
        clickCount++;
      } else if (type == 'scroll') {
        final dx = int.tryParse(map['dx'] ?? '0') ?? 0;
        final dy = int.tryParse(map['dy'] ?? '0') ?? 0;
        receivedScrolls.add((dx: dx, dy: dy));
      }
    }
  }

  void _sendSuccess(WebSocket socket, String id, Map<String, dynamic> payload) {
    _sendJson(socket, {
      'type': 'response',
      'id': id,
      'payload': {
        'returnValue': true,
        ...payload,
      },
    });
  }

  void _sendError(WebSocket socket, String id, String error) {
    _sendJson(socket, {
      'type': 'error',
      'id': id,
      'error': error,
    });
  }

  void _sendJson(WebSocket socket, Map<String, dynamic> data) {
    try {
      socket.add(jsonEncode(data));
    } catch (_) {}
  }
}
