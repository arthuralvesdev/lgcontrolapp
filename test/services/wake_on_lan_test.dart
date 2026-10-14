import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/services/wake_on_lan.dart';

void main() {
  group('WakeOnLanService MAC Address Parsing Tests', () {
    test('Parses standard colon-separated MAC address', () {
      final bytes = WakeOnLanService.parseMacAddress('64:cb:e9:04:bd:44');
      expect(bytes, equals([0x64, 0xcb, 0xe9, 0x04, 0xbd, 0x44]));
    });

    test('Parses hyphen-separated uppercase MAC address', () {
      final bytes = WakeOnLanService.parseMacAddress('64-CB-E9-04-BD-44');
      expect(bytes, equals([0x64, 0xcb, 0xe9, 0x04, 0xbd, 0x44]));
    });

    test('Parses continuous hex string MAC address without delimiters', () {
      final bytes = WakeOnLanService.parseMacAddress('64cbe904bd44');
      expect(bytes, equals([0x64, 0xcb, 0xe9, 0x04, 0xbd, 0x44]));
    });

    test('Throws FormatException on invalid length or malformed characters',
        () {
      expect(
        () => WakeOnLanService.parseMacAddress('64:cb:e9:04:bd'),
        throwsFormatException,
      );
      expect(
        () => WakeOnLanService.parseMacAddress('64:cb:e9:04:bd:44:aa'),
        throwsFormatException,
      );
      expect(
        () => WakeOnLanService.parseMacAddress('ZZ:ZZ:ZZ:ZZ:ZZ:ZZ'),
        throwsFormatException,
      );
    });
  });

  group('WakeOnLanService Magic Packet Byte Generation Tests', () {
    test('createMagicPacket produces exactly 102 bytes', () {
      final packet = WakeOnLanService.createMagicPacket('64:cb:e9:04:bd:44');
      expect(packet.length, equals(102));
      expect(packet, isA<Uint8List>());
    });

    test('Magic packet begins with 6 synchronization bytes of 0xFF', () {
      final packet = WakeOnLanService.createMagicPacket('64:cb:e9:04:bd:44');
      for (var i = 0; i < 6; i++) {
        expect(packet[i], equals(0xFF), reason: 'Byte $i must be 0xFF');
      }
    });

    test('Magic packet contains exactly 16 repetitions of target MAC address',
        () {
      const macStr = '64:cb:e9:04:bd:44';
      final macBytes = WakeOnLanService.parseMacAddress(macStr);
      final packet = WakeOnLanService.createMagicPacket(macStr);

      for (var repetition = 0; repetition < 16; repetition++) {
        final offset = 6 + (repetition * 6);
        for (var byteIdx = 0; byteIdx < 6; byteIdx++) {
          expect(
            packet[offset + byteIdx],
            equals(macBytes[byteIdx]),
            reason: 'Mismatch at repetition $repetition, byte $byteIdx',
          );
        }
      }
    });

    test(
        'Matches exact byte-for-byte hex specification from docs/protocol_webos.md',
        () {
      final packet = WakeOnLanService.createMagicPacket('64:cb:e9:04:bd:44');

      // Sync stream: 6x 0xFF
      expect(
          packet.sublist(0, 6), equals([0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF]));

      // 1st repetition
      expect(
          packet.sublist(6, 12), equals([0x64, 0xcb, 0xe9, 0x04, 0xbd, 0x44]));

      // 16th (last) repetition: offset 6 + (15 * 6) = 96 to 102
      expect(packet.sublist(96, 102),
          equals([0x64, 0xcb, 0xe9, 0x04, 0xbd, 0x44]));
    });

    test('wake executes without unhandled exceptions over loopback', () async {
      const service = WakeOnLanService();
      await expectLater(
        service.wake(
          '64:cb:e9:04:bd:44',
          targetHost: '127.0.0.1',
          repeatCount: 1,
        ),
        completes,
      );
    });
  });
}
