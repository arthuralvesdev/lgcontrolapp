import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/client/mock_tv_client.dart';
import 'package:lg_remote_control/controllers/tv_remote_controller.dart';
import 'package:lg_remote_control/models/connection_state.dart';
import 'package:lg_remote_control/models/tv_device.dart';
import 'package:lg_remote_control/models/tv_key.dart';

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
      expect(controller.isPowerOn, isTrue);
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

    test('Power toggle toggles local power state and sends key', () async {
      final initialPower = controller.isPowerOn;
      await controller.power();
      expect(controller.isPowerOn, equals(!initialPower));
      expect(mockClient.sentKeys, contains(TvKey.power));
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
  });
}
