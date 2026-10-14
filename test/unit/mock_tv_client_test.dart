import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/models/remote_button.dart';
import 'package:lg_remote_control/models/tv_connection_state.dart';
import 'package:lg_remote_control/services/mock_tv_client.dart';

void main() {
  group('MockTvClient Tests', () {
    late MockTvClient client;

    setUp(() {
      client = MockTvClient();
    });

    tearDown(() {
      client.dispose();
    });

    test('connection lifecycle transitions correctly', () async {
      expect(client.currentState, TvConnectionState.disconnected);

      final states = <TvConnectionState>[];
      final sub = client.stateStream.listen(states.add);

      await client.connect('192.168.1.19');
      expect(client.currentState, TvConnectionState.connected);
      expect(client.isConnected, isTrue);
      expect(client.clientKey, isNotNull);

      await client.disconnect();
      expect(client.currentState, TvConnectionState.disconnected);
      expect(client.isConnected, isFalse);

      await pumpEventQueue();
      await sub.cancel();
      expect(
        states,
        containsAllInOrder([
          TvConnectionState.connecting,
          TvConnectionState.connected,
          TvConnectionState.disconnected,
        ]),
      );
    });

    test('pairing prompt simulation', () async {
      client.simulatePairingPrompt = true;
      final states = <TvConnectionState>[];
      final sub = client.stateStream.listen(states.add);

      await client.connect('192.168.1.19');
      await pumpEventQueue();
      await sub.cancel();

      expect(
        states,
        containsAllInOrder([
          TvConnectionState.connecting,
          TvConnectionState.pairingPrompt,
          TvConnectionState.connected,
        ]),
      );
    });

    test('button commands and names are recorded', () async {
      await client.connect('192.168.1.19');

      await client.sendButton(RemoteButton.up);
      await client.sendButton(RemoteButton.enter);
      await client.sendButtonByName('BACK');

      expect(client.sentButtons,
          [RemoteButton.up, RemoteButton.enter, RemoteButton.back]);
      expect(client.sentButtonNames, ['UP', 'ENTER', 'BACK']);
    });

    test('pointer moves are clamped to [-80, 80]', () async {
      await client.connect('192.168.1.19');

      await client.movePointer(150, -200, isDown: true);
      await client.movePointer(30, -40);

      expect(client.sentPointerMoves.length, 2);
      expect(client.sentPointerMoves[0], (dx: 80, dy: -80, isDown: true));
      expect(client.sentPointerMoves[1], (dx: 30, dy: -40, isDown: false));

      await client.clickPointer();
      expect(client.clickCount, 1);

      await client.scrollPointer(0, 15);
      expect(client.sentScrolls, [(dx: 0, dy: 15)]);
    });

    test('Clean Home Navigation closes 3rd party user apps before sending HOME',
        () async {
      await client.connect('192.168.1.19');

      // Launch Netflix (a 3rd party user app)
      await client.launchApp('netflix');
      expect(await client.getForegroundApp(), 'netflix');

      // Send HOME
      await client.sendHome();

      // Verify Netflix was closed and HOME button was sent
      expect(client.closedApps, contains('netflix'));
      expect(client.sentButtons, contains(RemoteButton.home));
      expect(await client.getForegroundApp(), 'com.webos.app.home');
    });

    test('Clean Home Navigation does NOT close system apps or HDMI inputs',
        () async {
      await client.connect('192.168.1.19');

      // Switch to HDMI 1 (com.webos.app.hdmi1)
      await client.switchInput('HDMI_1');
      expect(await client.getForegroundApp(), 'com.webos.app.hdmi1');

      // Send HOME
      await client.sendHome();

      // System HDMI app must NOT have been closed
      expect(client.closedApps, isEmpty);
      expect(client.sentButtons, contains(RemoteButton.home));
    });

    test('audio volume controls and streams', () async {
      await client.connect('192.168.1.19');

      await client.setVolume(35);
      expect(client.currentVolume?.volume, 35);

      await client.volumeUp();
      expect(client.currentVolume?.volume, 36);

      await client.volumeDown();
      expect(client.currentVolume?.volume, 35);

      await client.setMute(true);
      expect(client.currentVolume?.isMuted, isTrue);

      await client.toggleMute();
      expect(client.currentVolume?.isMuted, isFalse);
    });

    test('text input and virtual keyboard operations', () async {
      await client.connect('192.168.1.19');

      await client.insertText('Cyberpunk 2077');
      expect(client.insertedTexts, ['Cyberpunk 2077']);

      await client.sendEnterKey();
      expect(client.enterKeyCount, 1);

      await client.deleteCharacters(3);
      expect(client.deleteCharactersCount, 3);
    });

    test('powerOff puts TV into standby and disconnects', () async {
      await client.connect('192.168.1.19');

      await client.powerOff();
      expect(client.isPoweredOff, isTrue);
      expect(await client.getPowerState(), 'Standby');
      expect(client.isConnected, isFalse);

      await client.wakeOnLan(mac: '64:cb:e9:04:bd:44');
      expect(client.wolTriggered, isTrue);
      expect(client.isPoweredOff, isFalse);
      expect(await client.getPowerState(), 'Active');
    });
  });
}
