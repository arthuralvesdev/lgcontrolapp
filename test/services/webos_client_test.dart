import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/client/webos_tv_client.dart';
import 'package:lg_remote_control/models/remote_button.dart';
import 'package:lg_remote_control/models/tv_connection_state.dart';
import 'package:lg_remote_control/models/tv_device.dart';
import 'package:lg_remote_control/services/device_storage.dart';
import 'package:lg_remote_control/services/webos_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/mock_tv_server.dart';

void main() {
  HttpOverrides.global = null;

  late MockTvServer server;

  setUp(() async {
    server = MockTvServer();
  });

  tearDown(() async {
    await server.stop();
  });

  group('WebOsClient Pairing & Reconnection Flow Tests', () {
    test(
        'Initial pairing flow: prompts user and receives registered clientKey token',
        () async {
      await server.start();

      final client = WebOsClient(
        port: server.port,
        isSecure: false,
        autoReconnect: false,
        defaultTimeout: const Duration(seconds: 3),
      );

      final states = <TvConnectionState>[];
      final sub = client.stateStream.listen(states.add);

      expect(client.currentState, equals(TvConnectionState.disconnected));

      await client.connect('127.0.0.1');

      // Verify connected state
      expect(client.isConnected, isTrue);
      expect(client.currentState, equals(TvConnectionState.connected));
      expect(client.clientKey, equals(server.registeredKey));

      // Verify state sequence: connecting -> pairingPrompt -> connected
      expect(states, contains(TvConnectionState.connecting));
      expect(states, contains(TvConnectionState.pairingPrompt));
      expect(states.last, equals(TvConnectionState.connected));

      // Verify registration envelope sent to server
      expect(server.receivedRegistrations, isNotEmpty);
      expect(
          server.receivedRegistrations.first['pairingType'], equals('PROMPT'));

      await sub.cancel();
      await client.disconnect();
      client.dispose();
    });

    test(
        'Reconnection flow: reconnects instantly with stored clientKey without prompt',
        () async {
      server.validClientKey = 'pre_shared_secret_key_999';
      await server.start();

      final client = WebOsClient(
        port: server.port,
        isSecure: false,
        autoReconnect: false,
        defaultTimeout: const Duration(seconds: 3),
      );

      final states = <TvConnectionState>[];
      final sub = client.stateStream.listen(states.add);

      await client.connect('127.0.0.1', clientKey: 'pre_shared_secret_key_999');

      expect(client.isConnected, isTrue);
      expect(client.clientKey, equals('pre_shared_secret_key_999'));

      // Connecting directly to connected (no pairingPrompt emitted)
      expect(states, isNot(contains(TvConnectionState.pairingPrompt)));
      expect(states.last, equals(TvConnectionState.connected));

      await sub.cancel();
      await client.disconnect();
      client.dispose();
    });

    test(
        'Pairing rejection: server rejects pairing and client handles error gracefully',
        () async {
      server.rejectPairing = true;
      await server.start();

      final client = WebOsClient(
        port: server.port,
        isSecure: false,
        autoReconnect: false,
        defaultTimeout: const Duration(seconds: 2),
      );

      expect(
        () async => await client.connect('127.0.0.1'),
        throwsA(isA<Exception>()),
      );

      expect(client.isConnected, isFalse);
      expect(client.currentState, isNot(equals(TvConnectionState.connected)));

      client.dispose();
    });
  });

  group('WebOsClient Command Debouncing & Suppression Tests', () {
    test('Rapid duplicate button presses are debounced', () async {
      await server.start();

      final client = WebOsClient(
        port: server.port,
        isSecure: false,
        autoReconnect: false,
      );

      await client.connect('127.0.0.1');
      expect(client.isConnected, isTrue);
      // Allow background pointer socket acquisition to complete
      await Future.delayed(const Duration(milliseconds: 100));
      // Send 5 rapid UP presses within < 5ms
      client.sendButton(RemoteButton.up);
      client.sendButton(RemoteButton.up);
      client.sendButton(RemoteButton.up);
      client.sendButton(RemoteButton.up);
      client.sendButton(RemoteButton.up);

      // Give event loop time to deliver frames to the mock server
      await Future.delayed(const Duration(milliseconds: 100));

      // Due to debouncing of rapid duplicate presses within 40ms, only the first was sent
      expect(server.receivedButtons.length, lessThan(5));
      expect(server.receivedButtons.first, equals('UP'));

      // Different buttons in sequence are NOT suppressed by duplicate check
      await Future.delayed(const Duration(milliseconds: 50));
      await client.sendButton(RemoteButton.down);
      await client.sendButton(RemoteButton.left);

      await Future.delayed(const Duration(milliseconds: 50));
      expect(server.receivedButtons, contains('DOWN'));
      expect(server.receivedButtons, contains('LEFT'));

      await client.disconnect();
      client.dispose();
    });
  });

  group('WebOsClient D-Pad Navigation & Volume Controls Tests', () {
    test(
        'D-Pad navigation and pointer controls interact with server pointer socket',
        () async {
      await server.start();

      final client = WebOsClient(
        port: server.port,
        isSecure: false,
        autoReconnect: false,
      );

      await client.connect('127.0.0.1');
      // Allow background pointer socket acquisition to complete
      await Future.delayed(const Duration(milliseconds: 100));
      // Test all D-Pad directional buttons
      await client.sendButton(RemoteButton.up);
      await Future.delayed(const Duration(milliseconds: 50));
      await client.sendButton(RemoteButton.down);
      await Future.delayed(const Duration(milliseconds: 50));
      await client.sendButton(RemoteButton.left);
      await Future.delayed(const Duration(milliseconds: 50));
      await client.sendButton(RemoteButton.right);
      await Future.delayed(const Duration(milliseconds: 50));
      await client.sendButton(RemoteButton.enter);
      await Future.delayed(const Duration(milliseconds: 50));
      await client.sendButton(RemoteButton.back);
      await Future.delayed(const Duration(milliseconds: 50));
      await client.sendButtonByName('MENU');

      await Future.delayed(const Duration(milliseconds: 80));

      expect(server.receivedButtons, contains('UP'));
      expect(server.receivedButtons, contains('DOWN'));
      expect(server.receivedButtons, contains('LEFT'));
      expect(server.receivedButtons, contains('RIGHT'));
      expect(server.receivedButtons, contains('ENTER'));
      expect(server.receivedButtons, contains('BACK'));
      expect(server.receivedButtons, contains('MENU'));

      // Test relative pointer moves
      await client.movePointer(15, -25, isDown: true);
      await Future.delayed(const Duration(milliseconds: 50));
      expect(server.receivedPointerMoves, isNotEmpty);
      expect(server.receivedPointerMoves.last.dx, equals(15));
      expect(server.receivedPointerMoves.last.dy, equals(-25));
      expect(server.receivedPointerMoves.last.down, isTrue);

      // Test pointer click and scroll
      await client.clickPointer();
      await client.scrollPointer(0, 3);
      await Future.delayed(const Duration(milliseconds: 50));
      expect(server.clickCount, greaterThan(0));
      expect(server.receivedScrolls, isNotEmpty);

      await client.disconnect();
      client.dispose();
    });

    test('Audio volume, mute, and media controls execute SSAP endpoints',
        () async {
      await server.start();

      final client = WebOsClient(
        port: server.port,
        isSecure: false,
        autoReconnect: false,
      );

      await client.connect('127.0.0.1');

      // Set volume
      await client.setVolume(55);
      await Future.delayed(const Duration(milliseconds: 40));
      expect(server.volume, equals(55));

      // Step volume up and down
      await client.volumeUp();
      await Future.delayed(const Duration(milliseconds: 40));
      expect(server.volume, equals(56));

      await client.volumeDown();
      await Future.delayed(const Duration(milliseconds: 40));
      expect(server.volume, equals(55));

      // Mute controls
      await client.setMute(true);
      await Future.delayed(const Duration(milliseconds: 40));
      expect(server.isMuted, isTrue);

      await client.toggleMute();
      await Future.delayed(const Duration(milliseconds: 40));
      expect(server.isMuted, isFalse);

      // Media controls
      await client.play();
      await client.pause();
      await client.stop();
      await Future.delayed(const Duration(milliseconds: 40));
      expect(server.mediaCommands, contains('play'));
      expect(server.mediaCommands, contains('pause'));
      expect(server.mediaCommands, contains('stop'));

      await client.disconnect();
      client.dispose();
    });

    test(
        'Text insertion and virtual keyboard operations execute SSAP endpoints',
        () async {
      await server.start();

      final client = WebOsClient(
        port: server.port,
        isSecure: false,
        autoReconnect: false,
      );

      await client.connect('127.0.0.1');

      await client.insertText('Flutter WebOS Remote');
      await client.sendEnterKey();
      await client.deleteCharacters(2);

      await Future.delayed(const Duration(milliseconds: 40));
      expect(server.insertedTexts, contains('Flutter WebOS Remote'));
      expect(server.enterKeyCount, equals(1));
      expect(server.deleteCharCounts, contains(2));

      await client.disconnect();
      client.dispose();
    });

    test('Application launch, listing, and clean home navigation', () async {
      await server.start();

      final client = WebOsClient(
        port: server.port,
        isSecure: false,
        autoReconnect: false,
      );

      await client.connect('127.0.0.1');

      // List apps
      final apps = await client.listApps();
      expect(apps, isNotEmpty);
      expect(apps.any((a) => a.id == 'netflix'), isTrue);

      // Launch app
      await client.launchApp('netflix');
      await Future.delayed(const Duration(milliseconds: 40));
      expect(server.launchedAppIds, contains('netflix'));
      expect(server.foregroundApp, equals('netflix'));

      // Send home: should execute clean home navigation by closing running app
      await client.sendHome();
      await Future.delayed(const Duration(milliseconds: 60));
      expect(server.closedAppIds, contains('netflix'));
      expect(server.receivedButtons, contains('HOME'));

      await client.disconnect();
      client.dispose();
    });
  });

  group('WebOsClient Timeout & Network Disconnection Handling Tests', () {
    test('Network timeout on SSAP request triggers TimeoutException cleanly',
        () async {
      server.simulateTimeout = true;
      await server.start();

      final client = WebOsClient(
        port: server.port,
        isSecure: false,
        autoReconnect: false,
      );

      // Connection timeout when server does not respond
      expect(
        () async => await client
            .connect('127.0.0.1')
            .timeout(const Duration(milliseconds: 200)),
        throwsA(isA<TimeoutException>()),
      );

      client.dispose();
    });

    test('Abrupt server disconnection transitions client state to disconnected',
        () async {
      await server.start();

      final client = WebOsClient(
        port: server.port,
        isSecure: false,
        autoReconnect: false,
      );

      await client.connect('127.0.0.1');
      expect(client.isConnected, isTrue);

      final stateChanges = <TvConnectionState>[];
      final sub = client.stateStream.listen(stateChanges.add);

      // Simulate abrupt disconnection from TV side
      await server.simulateDisconnection();

      await Future.delayed(const Duration(milliseconds: 100));

      expect(client.isConnected, isFalse);
      expect(client.currentState, equals(TvConnectionState.disconnected));
      expect(stateChanges, contains(TvConnectionState.disconnected));

      await sub.cancel();
      client.dispose();
    });

    test('Power off puts TV into standby and disconnects client', () async {
      await server.start();

      final client = WebOsClient(
        port: server.port,
        isSecure: false,
        autoReconnect: false,
      );

      await client.connect('127.0.0.1');
      expect(client.isConnected, isTrue);

      await client.powerOff();
      await Future.delayed(const Duration(milliseconds: 50));

      expect(server.isPoweredOff, isTrue);
      expect(client.isConnected, isFalse);

      client.dispose();
    });
  });

  group('WebOsClient TLS WSS Self-Signed TOFU Tests', () {
    test(
        'Connects over secure WebSocket (WSS) with self-signed certificate on localhost',
        () async {
      await server.start(useTls: true);

      final client = WebOsClient(
        port: server.port,
        isSecure: true,
        autoReconnect: false,
        defaultTimeout: const Duration(seconds: 3),
      );

      await client.connect('127.0.0.1');

      expect(client.isConnected, isTrue);
      expect(client.clientKey, equals(server.registeredKey));

      await client.disconnect();
      client.dispose();
    });
  });

  group('Custom Port & WebOsTvClient Port Forwarding Tests', () {
    test(
        'WebOsClient.connect honors custom port and isSecure override over default constructor port',
        () async {
      await server.start(useTls: false);

      // Default constructor uses port 3001 and isSecure: true
      final client = WebOsClient(
        autoReconnect: false,
        defaultTimeout: const Duration(seconds: 3),
      );

      await client.connect(
        '127.0.0.1',
        port: server.port,
        isSecure: false,
      );

      expect(client.isConnected, isTrue);
      expect(client.currentDevice?.port, equals(server.port));

      await client.disconnect();
      client.dispose();
    });

    test('WebOsTvClient.connect forwards device.port to WebOsClient', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = DeviceStorage(prefs: prefs);

      await server.start(useTls: false);

      // Construct WebOsClient with default port 3001 (different from server.port)
      final rawClient = WebOsClient(
        storage: storage,
        isSecure: false,
        autoReconnect: false,
        defaultTimeout: const Duration(seconds: 3),
      );
      final tvClient = WebOsTvClient(
        webOsClient: rawClient,
        storage: storage,
      );

      await tvClient.connect(
        TvDevice(
          id: 'custom-port-tv',
          name: 'Custom Port TV',
          host: '127.0.0.1',
          port: server.port,
        ),
      );

      expect(rawClient.isConnected, isTrue);
      expect(rawClient.currentDevice?.port, equals(server.port));

      await tvClient.disconnect();
      tvClient.dispose();
    });
  });

  group('Pairing Error State & Stale ClientKey Recovery Tests', () {
    test(
        'Pairing rejection keeps state as error without triggering auto-reconnect loop',
        () async {
      server.rejectPairing = true;
      await server.start(useTls: false);

      final client = WebOsClient(
        port: server.port,
        isSecure: false,
        autoReconnect: true,
        defaultTimeout: const Duration(seconds: 2),
      );

      final states = <TvConnectionState>[];
      final sub = client.stateStream.listen(states.add);

      await expectLater(
        client.connect('127.0.0.1'),
        throwsA(isA<Exception>()),
      );

      // Wait longer than initial socket close & reconnect backoff window
      await Future.delayed(const Duration(milliseconds: 1200));

      expect(client.currentState, equals(TvConnectionState.error));
      expect(states.last, equals(TvConnectionState.error));
      expect(server.receivedRegistrations.length, equals(1));

      await sub.cancel();
      client.dispose();
    });

    test(
        '403 registration error clears stale clientKey from memory and storage so retry pairs cleanly',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = DeviceStorage(prefs: prefs);
      await storage.saveClientKey('127.0.0.1', 'revoked_stale_key');

      await server.start(useTls: false);

      final client = WebOsClient(
        storage: storage,
        port: server.port,
        isSecure: false,
        autoReconnect: false,
        defaultTimeout: const Duration(seconds: 3),
      );

      // First attempt uses stale key and gets 403 Forbidden
      await expectLater(
        client.connect('127.0.0.1'),
        throwsA(isA<Exception>()),
      );

      // Give async storage deletion a tick to complete
      await Future.delayed(const Duration(milliseconds: 50));

      expect(client.currentState, equals(TvConnectionState.error));
      expect(client.clientKey, isNull);
      expect(await storage.loadClientKey('127.0.0.1'), isNull);

      // Subsequent connect should succeed with fresh pairing prompt
      await client.connect('127.0.0.1');
      expect(client.isConnected, isTrue);
      expect(client.clientKey, equals(server.registeredKey));
      expect(
          await storage.loadClientKey('127.0.0.1'), equals(server.registeredKey));

      await client.disconnect();
      client.dispose();
    });
  });

  group('Pointer Socket Race & Resource Cleanup Tests', () {
    test(
        'Immediate concurrent sendButton calls after connect await shared pointer acquisition without StateError',
        () async {
      server.responseDelay = const Duration(milliseconds: 60);
      await server.start(useTls: false);

      final client = WebOsClient(
        port: server.port,
        isSecure: false,
        autoReconnect: false,
        defaultTimeout: const Duration(seconds: 3),
      );

      await client.connect('127.0.0.1');

      // Immediately dispatch buttons without sleeping while background pointer acquisition is in flight
      await Future.wait([
        client.sendButton(RemoteButton.up),
        client.sendButton(RemoteButton.down),
      ]);

      await Future.delayed(const Duration(milliseconds: 50));

      expect(server.receivedButtons, containsAll(['UP', 'DOWN']));
      final pointerRequests = server.receivedRequests.where((r) =>
          r['uri'] ==
          'ssap://com.webos.service.networkinput/getPointerInputSocket');
      expect(pointerRequests.length, equals(1));

      await client.disconnect();
      client.dispose();
    });

    test('Disconnect closes active SSAP subscription streams cleanly',
        () async {
      await server.start(useTls: false);

      final client = WebOsClient(
        port: server.port,
        isSecure: false,
        autoReconnect: false,
      );

      await client.connect('127.0.0.1');

      final subDone = Completer<void>();
      final subscription = client
          .subscribe('ssap://audio/getVolume')
          .listen((_) {}, onDone: () {
        if (!subDone.isCompleted) subDone.complete();
      });

      await client.disconnect();

      await expectLater(
        subDone.future.timeout(const Duration(seconds: 1)),
        completes,
      );

      await subscription.cancel();
      client.dispose();
    });
  });
}
