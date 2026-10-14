import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/models/discovered_tv.dart';
import 'package:lg_remote_control/models/remote_button.dart';
import 'package:lg_remote_control/models/tv_app_info.dart';
import 'package:lg_remote_control/models/tv_connection_state.dart';
import 'package:lg_remote_control/models/tv_external_input.dart';
import 'package:lg_remote_control/models/tv_volume.dart';

void main() {
  group('Domain Data Model Tests', () {
    test('DiscoveredTv serialization, copyWith, and equality', () {
      const tv1 = DiscoveredTv(
        host: '192.168.1.19',
        mac: '64:cb:e9:04:bd:44',
        name: 'ArthurTV',
        model: 'OLED48C1PSA',
      );

      final jsonMap = tv1.toJson();
      expect(jsonMap['host'], equals('192.168.1.19'));
      expect(jsonMap['mac'], equals('64:cb:e9:04:bd:44'));
      expect(jsonMap['name'], equals('ArthurTV'));

      final tv2 = DiscoveredTv.fromJson(jsonMap);
      expect(tv1, equals(tv2));
      expect(tv1.hashCode, equals(tv2.hashCode));

      final tvUpdated = tv1.copyWith(name: 'Renamed TV');
      expect(tvUpdated.name, equals('Renamed TV'));
      expect(tvUpdated.host, equals('192.168.1.19'));
    });

    test('TvVolume serialization and equality', () {
      const vol = TvVolume(
        volume: 75,
        isMuted: false,
        maxVolume: 100,
        soundOutput: 'tv_speaker',
      );

      expect(vol.volume, equals(75));
      expect(vol.isMuted, isFalse);
      expect(vol.maxVolume, equals(100));
      expect(vol.soundOutput, equals('tv_speaker'));

      final jsonMap = vol.toJson();
      final fromJson = TvVolume.fromJson(jsonMap);
      expect(vol, equals(fromJson));
      expect(vol.hashCode, equals(fromJson.hashCode));
    });

    test('TvAppInfo equality and copyWith', () {
      const app = TvAppInfo(
        id: 'netflix',
        title: 'Netflix',
        icon: 'http://icon.png',
        isFavorite: true,
      );

      expect(app.id, equals('netflix'));
      expect(app.isFavorite, isTrue);

      final copy = app.copyWith(isFavorite: false);
      expect(copy.isFavorite, isFalse);
      expect(copy.id, equals('netflix'));
    });

    test('TvExternalInput displayName and properties', () {
      const inputWithOsd = TvExternalInput(
        id: 'HDMI_1',
        label: 'HDMI 1',
        appId: 'com.webos.app.hdmi1',
        connected: true,
        osdName: 'PlayStation 5',
      );
      expect(inputWithOsd.displayName, equals('PlayStation 5'));

      const inputWithoutOsd = TvExternalInput(
        id: 'HDMI_2',
        label: 'HDMI 2',
        appId: 'com.webos.app.hdmi2',
        connected: false,
      );
      expect(inputWithoutOsd.displayName, equals('HDMI 2'));
    });

    test('RemoteButton enum codes and WebOS pointer protocol mapping', () {
      expect(RemoteButton.up.webosName, equals('UP'));
      expect(RemoteButton.down.webosName, equals('DOWN'));
      expect(RemoteButton.left.webosName, equals('LEFT'));
      expect(RemoteButton.right.webosName, equals('RIGHT'));
      expect(RemoteButton.enter.webosName, equals('ENTER'));
      expect(RemoteButton.home.webosName, equals('HOME'));
      expect(RemoteButton.back.webosName, equals('BACK'));
      expect(RemoteButton.volumeUp.webosName, equals('VOLUMEUP'));
      expect(RemoteButton.volumeDown.webosName, equals('VOLUMEDOWN'));
      expect(RemoteButton.mute.webosName, equals('MUTE'));
    });

    test('TvConnectionState extension properties', () {
      expect(TvConnectionState.connected.isConnected, isTrue);
      expect(TvConnectionState.connecting.isConnected, isFalse);
      expect(TvConnectionState.connecting.isConnecting, isTrue);
      expect(TvConnectionState.pairingPrompt.isPairingPrompt, isTrue);
    });
  });
}
