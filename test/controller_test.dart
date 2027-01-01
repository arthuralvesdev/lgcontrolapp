import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/client/mock_tv_client.dart';
import 'package:lg_remote_control/client/webos_tv_client.dart';
import 'package:lg_remote_control/controllers/tv_remote_controller.dart';
import 'package:lg_remote_control/models/connection_state.dart';
import 'package:lg_remote_control/models/discovered_tv.dart';
import 'package:lg_remote_control/models/tv_device.dart';
import 'package:lg_remote_control/models/tv_key.dart';
import 'package:lg_remote_control/models/tv_volume.dart';
import 'package:lg_remote_control/services/device_storage.dart';
import 'package:lg_remote_control/services/wake_on_lan.dart';
import 'package:lg_remote_control/services/webos_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/mock_tv_server.dart';

class _RecordingWolService extends WakeOnLanService {
  final List<({String mac, String? host})> woken = [];

  @override
  Future<void> wake(
    String macAddress, {
    String? targetHost,
    int port = 9,
    int repeatCount = 3,
    Duration interval = const Duration(milliseconds: 50),
  }) async {
    woken.add((mac: macAddress, host: targetHost));
  }
}

class _FakeWebOsClient extends WebOsClient {
  final List<String> connectedHosts = [];

  @override
  Future<void> connect(
    String host, {
    int? port,
    bool? isSecure,
    String? clientKey,
    String? mac,
    Duration? timeout,
  }) async {
    connectedHosts.add(host);
  }
}

void main() {
  group('DefaultTvRemoteController Unit Tests', () {
    late MockTvClient mockClient;
    late DefaultTvRemoteController controller;

    setUp(() {
      mockClient = MockTvClient();
      controller = DefaultTvRemoteController(client: mockClient);
    });

    tearDown(() {
      controller.dispose();
      mockClient.dispose();
    });

    test('Initial state is disconnected', () {
      expect(
          controller.connectionState, equals(TvConnectionState.disconnected));
      expect(controller.isConnected, isFalse);
      expect(controller.activeDevice, isNull);
      expect(controller.volume, equals(25));
      expect(controller.isMuted, isFalse);
      expect(controller.isPowerOn, isFalse);
    });

    test('Discovery updates discovered devices list', () async {
      final discoveryFuture =
          controller.startDiscovery(timeout: const Duration(milliseconds: 50));
      await Future<void>.delayed(const Duration(milliseconds: 450));

      expect(controller.discoveredDevices.length, greaterThanOrEqualTo(2));
      expect(controller.discoveredDevices.first.name, contains('LG'));

      await discoveryFuture;
    });

    test('Connect sets active device and connects', () async {
      const device = TvDevice(
        id: 'tv-test',
        name: 'Test LG TV',
        host: '192.168.1.55',
        port: 3001,
      );

      await controller.connect(device);
      expect(controller.activeDevice, equals(device));
      expect(controller.isConnected, isTrue);
      expect(controller.connectionState, equals(TvConnectionState.connected));
    });

    test('Volume operations clamp between 0 and 100', () async {
      await controller.setVolume(150);
      expect(controller.volume, equals(100));

      await controller.setVolume(-20);
      expect(controller.volume, equals(0));

      await controller.volumeUp();
      expect(controller.volume, equals(1));

      await controller.volumeDown();
      expect(controller.volume, equals(0));
    });

    test('Mute toggle flips isMuted state and sends key', () async {
      expect(controller.isMuted, isFalse);
      await controller.toggleMute();
      expect(controller.isMuted, isTrue);
      expect(mockClient.sentKeys, contains(TvKey.mute));

      await controller.toggleMute();
      expect(controller.isMuted, isFalse);
    });

    test('Directional navigation sends correct TV keys', () async {
      await controller.sendDirection(TvDirection.up);
      await controller.sendDirection(TvDirection.down);
      await controller.sendDirection(TvDirection.left);
      await controller.sendDirection(TvDirection.right);

      expect(
          mockClient.sentKeys,
          containsAll([
            TvKey.up,
            TvKey.down,
            TvKey.left,
            TvKey.right,
          ]));
    });

    test('Save and forget device updates saved list', () async {
      const device = TvDevice(
        id: 'fav-tv-1',
        name: 'Living Room TV',
        host: '192.168.1.10',
      );

      await controller.saveDevice(device);
      expect(controller.savedDevices.any((d) => d.id == 'fav-tv-1'), isTrue);

      await controller.forgetDevice('fav-tv-1');
      expect(controller.savedDevices.any((d) => d.id == 'fav-tv-1'), isFalse);
    });

    test(
        'Power toggle calls turnOn when disconnected and powerOff when connected without sending TvKey.power',
        () async {
      expect(controller.isPowerOn, isFalse);
      expect(controller.isConnected, isFalse);

      // When disconnected/off, power() calls turnOn() without trailing TvKey.power
      await controller.power();
      expect(controller.isPowerOn, isTrue);
      expect(controller.isConnected, isTrue);
      expect(mockClient.isPowerOn, isTrue);
      expect(mockClient.sentKeys, isNot(contains(TvKey.power)));

      // When connected/on, power() calls powerOff() without trailing TvKey.power
      await controller.power();
      expect(controller.isPowerOn, isFalse);
      expect(controller.isConnected, isFalse);
      expect(mockClient.isPowerOn, isFalse);
      expect(mockClient.sentKeys, isNot(contains(TvKey.power)));
    });

    test('PowerOff sets power state to false and disconnects', () async {
      const device = TvDevice(
        id: 'tv-test-2',
        name: 'Bedroom TV',
        host: '192.168.1.66',
      );
      await controller.connect(device);
      expect(controller.isConnected, isTrue);

      await controller.powerOff();
      expect(controller.isPowerOn, isFalse);
      expect(controller.isConnected, isFalse);
      expect(
          controller.connectionState, equals(TvConnectionState.disconnected));
    });

    test('WebOsTvClient.turnOn prefers activeDevice over loadLastDevice',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = DeviceStorage(prefs: prefs);

      // Save two devices; the second becomes lastDevice in storage
      await storage.saveDevice(const DiscoveredTv(
        host: '192.168.1.50',
        mac: 'AA:BB:CC:DD:EE:01',
        name: 'Active TV',
      ));
      await storage.saveDevice(const DiscoveredTv(
        host: '192.168.1.99',
        mac: 'AA:BB:CC:DD:EE:02',
        name: 'Other Last TV',
      ));

      final fakeRaw = _FakeWebOsClient();
      final wol = _RecordingWolService();
      final tvClient = WebOsTvClient(
        webOsClient: fakeRaw,
        storage: storage,
        wolService: wol,
      );

      // Target Active TV explicitly
      await tvClient.connect(const TvDevice(
        id: 'active-tv',
        name: 'Active TV',
        host: '192.168.1.50',
      ));
      fakeRaw.connectedHosts.clear();

      // turnOn should wake & reconnect to Active TV (192.168.1.50), not Other Last TV (192.168.1.99)
      await tvClient.turnOn();
      expect(wol.woken.length, equals(1));
      expect(wol.woken.first.mac, equals('AA:BB:CC:DD:EE:01'));
      expect(wol.woken.first.host, equals('192.168.1.50'));
      expect(fakeRaw.connectedHosts, equals(['192.168.1.50']));

      tvClient.dispose();
    });

    test('Live volumeStream updates sync controller volume and mute state',
        () async {
      var notifyCount = 0;
      controller.addListener(() => notifyCount++);

      mockClient.emitVolume(const TvVolume(volume: 42, isMuted: true));
      await Future<void>.delayed(Duration.zero);

      expect(controller.volume, equals(42));
      expect(controller.isMuted, isTrue);
      expect(notifyCount, greaterThan(0));

      mockClient.emitVolume(const TvVolume(volume: 15, isMuted: false));
      await Future<void>.delayed(Duration.zero);

      expect(controller.volume, equals(15));
      expect(controller.isMuted, isFalse);
    });

    test(
        'WebOsTvClient bridges WebOsClient.volumeStream to DefaultTvRemoteController live',
        () async {
      HttpOverrides.global = null;
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = DeviceStorage(prefs: prefs);

      final server = MockTvServer();
      await server.start(useTls: false);
      addTearDown(server.stop);

      final rawClient = WebOsClient(
        storage: storage,
        port: server.port,
        isSecure: false,
        autoReconnect: false,
      );
      final tvClient = WebOsTvClient(
        webOsClient: rawClient,
        storage: storage,
      );
      final liveController = DefaultTvRemoteController(
        client: tvClient,
        preferences: prefs,
      );
      addTearDown(() {
        liveController.dispose();
        tvClient.dispose();
      });

      await liveController.connect(TvDevice(
        id: 'live-vol-tv',
        name: 'Live Vol TV',
        host: '127.0.0.1',
        port: server.port,
      ));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Push volume update from TV side
      server.setVolume(67, muted: true);
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(liveController.volume, equals(67));
      expect(liveController.isMuted, isTrue);
    });
  });
}
