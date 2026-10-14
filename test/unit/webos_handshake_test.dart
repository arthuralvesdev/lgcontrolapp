import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/models/remote_button.dart';
import 'package:lg_remote_control/models/tv_connection_state.dart';
import 'package:lg_remote_control/services/webos_client.dart';

void main() {
  group('WebOsClient Real Socket Handshake Tests', () {
    late HttpServer server;
    late HttpServer pointerServer;
    late int serverPort;
    late int pointerPort;
    final receivedMainMessages = <String>[];
    final receivedPointerMessages = <String>[];

    setUp(() async {
      // 1. Main SSAP mock server
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      serverPort = server.port;

      // 2. Secondary Pointer Socket mock server
      pointerServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      pointerPort = pointerServer.port;

      server.transform(WebSocketTransformer()).listen((WebSocket clientWs) {
        clientWs.listen((message) {
          if (message is String) {
            receivedMainMessages.add(message);
            final map = json.decode(message) as Map<String, dynamic>;
            final id = map['id'];
            final type = map['type'];

            if (type == 'register') {
              // Simulate webOS prompt event followed by registered event
              clientWs.add(
                json.encode({
                  'type': 'response',
                  'id': id,
                  'payload': {'pairingType': 'PROMPT'},
                }),
              );

              Timer(const Duration(milliseconds: 50), () {
                clientWs.add(
                  json.encode({
                    'type': 'registered',
                    'id': id,
                    'payload': {'client-key': 'mock_registered_key_999'},
                  }),
                );
              });
            } else if (map['uri'] ==
                'ssap://com.webos.service.networkinput/getPointerInputSocket') {
              clientWs.add(
                json.encode({
                  'type': 'response',
                  'id': id,
                  'payload': {
                    'returnValue': true,
                    'socketPath':
                        'ws://127.0.0.1:$pointerPort/ws/input/test-uuid',
                  },
                }),
              );
            } else if (map['uri'] == 'ssap://audio/setVolume') {
              clientWs.add(
                json.encode({
                  'type': 'response',
                  'id': id,
                  'payload': {'returnValue': true},
                }),
              );
            }
          }
        });
      });

      pointerServer.transform(WebSocketTransformer()).listen((
        WebSocket ptrWs,
      ) {
        ptrWs.listen((message) {
          if (message is String) {
            receivedPointerMessages.add(message);
          }
        });
      });
    });

    tearDown(() async {
      await server.close(force: true);
      await pointerServer.close(force: true);
    });

    test('full handshake, pointer socket acquisition, and button dispatch',
        () async {
      // Allow unencrypted ws for loopback test server
      final client = WebOsClient(
        port: serverPort,
        isSecure: false,
        customHttpClient: HttpClient()
          ..badCertificateCallback = ((_, __, ___) => true),
      );

      final stateList = <TvConnectionState>[];
      final stateSub = client.stateStream.listen(stateList.add);

      // Connect to mock server
      await client.connect(
        '127.0.0.1',
        timeout: const Duration(seconds: 5),
      );

      expect(client.isConnected, isTrue);
      expect(client.currentState, TvConnectionState.connected);
      expect(client.clientKey, 'mock_registered_key_999');

      // Verify state sequence included pairingPrompt
      expect(
        stateList,
        containsAllInOrder([
          TvConnectionState.connecting,
          TvConnectionState.pairingPrompt,
          TvConnectionState.connected,
        ]),
      );

      // Send volume request over main socket
      await client.setVolume(25);

      // Give time for pointer socket acquisition
      await Future.delayed(const Duration(milliseconds: 150));

      // Send button command over pointer socket
      await client.sendButton(RemoteButton.up);
      await client.sendButton(RemoteButton.enter);
      await client.clickPointer();

      await Future.delayed(const Duration(milliseconds: 100));

      // Check messages received by pointer server
      expect(
        receivedPointerMessages,
        containsAll([
          'type:button\nname:UP\n\n',
          'type:button\nname:ENTER\n\n',
          'type:click\n\n',
        ]),
      );

      // Disconnect cleanly
      await client.disconnect();
      expect(client.isConnected, isFalse);
      expect(client.currentState, TvConnectionState.disconnected);

      await stateSub.cancel();
      client.dispose();
    });
  });
}
