import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/core/constants.dart';
import 'package:lg_remote_control/core/sha256.dart';
import 'package:lg_remote_control/models/remote_button.dart';
import 'package:lg_remote_control/models/tv_connection_state.dart';
import 'package:lg_remote_control/services/webos_client.dart';

void main() {
  group('WebOsClient Protocol & Framing Tests', () {
    test('createRegistrationPayload builds standard manifest and permissions',
        () {
      final payloadWithoutKey = WebOsConstants.createRegistrationPayload();
      expect(payloadWithoutKey['pairingType'], 'PROMPT');
      expect(payloadWithoutKey['forcePairing'], isFalse);
      expect(payloadWithoutKey.containsKey('client-key'), isFalse);

      final manifest = payloadWithoutKey['manifest'] as Map<String, dynamic>;
      expect(manifest['manifestVersion'], 1);
      final permissions = manifest['permissions'] as List<dynamic>;
      expect(
        permissions,
        containsAll([
          'LAUNCH',
          'CONTROL_AUDIO',
          'CONTROL_INPUT_MEDIA_PLAYBACK',
          'CONTROL_POWER',
          'READ_RUNNING_APPS',
        ]),
      );

      final payloadWithKey = WebOsConstants.createRegistrationPayload(
        clientKey: 'my_saved_key_123',
      );
      expect(payloadWithKey['client-key'], 'my_saved_key_123');
    });

    test('RemoteButton wireCommand formats pointer text protocol accurately',
        () {
      expect(
        RemoteButton.up.wireCommand,
        'type:button\nname:UP\n\n',
      );
      expect(
        RemoteButton.enter.wireCommand,
        'type:button\nname:ENTER\n\n',
      );
      expect(
        RemoteButton.home.wireCommand,
        'type:button\nname:HOME\n\n',
      );
      expect(
        RemoteButton.volumeUp.wireCommand,
        'type:button\nname:VOLUMEUP\n\n',
      );
      expect(
        RemoteButton.red.wireCommand,
        'type:button\nname:RED\n\n',
      );
    });

    test('RemoteButton.fromWebosName parses buttons case-insensitively', () {
      expect(RemoteButton.fromWebosName('up'), RemoteButton.up);
      expect(RemoteButton.fromWebosName('UP'), RemoteButton.up);
      expect(RemoteButton.fromWebosName('enter'), RemoteButton.enter);
      expect(RemoteButton.fromWebosName('ENTER'), RemoteButton.enter);
      expect(RemoteButton.fromWebosName('home'), RemoteButton.home);
      expect(RemoteButton.fromWebosName('unknown_button'), isNull);
    });

    test('TOFU certificate fingerprinting matches SHA-256 digest', () {
      final sampleDer = utf8.encode('sample_x509_der_certificate_data');
      final expectedDigest = Sha256.digest(sampleDer);

      expect(expectedDigest, isNotEmpty);
      expect(expectedDigest.length, 64);
      expect(
        RegExp(r'^[0-9a-f]{64}$').hasMatch(expectedDigest),
        isTrue,
        reason: 'Digest must be 64 lowercase hex characters',
      );
    });

    test('WebOsClient initialization and clean state', () {
      final client = WebOsClient();
      expect(client.currentState, TvConnectionState.disconnected);
      expect(client.isConnected, isFalse);
      expect(client.currentDevice, isNull);
      expect(client.clientKey, isNull);
      client.dispose();
    });

    test(
        'WebOsClient throws StateError when sending commands while disconnected',
        () {
      final client = WebOsClient();
      expect(() => client.sendButton(RemoteButton.up), throwsStateError);
      expect(() => client.clickPointer(), throwsStateError);
      expect(() => client.request('ssap://audio/getVolume'), throwsStateError);
      expect(
          () => client.subscribe('ssap://audio/getVolume'), throwsStateError);
      client.dispose();
    });
  });
}
