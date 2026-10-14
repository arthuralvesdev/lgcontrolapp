import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/services/wake_on_lan.dart';

void main() {
  group('WakeOnLanService Tests', () {
    const referenceMac = '64:cb:e9:04:bd:44';
    final referenceBytes = [0x64, 0xcb, 0xe9, 0x04, 0xbd, 0x44];

    test('parseMacAddress parses colons, hyphens, and plain hex', () {
      expect(
        WakeOnLanService.parseMacAddress('64:cb:e9:04:bd:44'),
        referenceBytes,
      );
      expect(
        WakeOnLanService.parseMacAddress('64-CB-E9-04-BD-44'),
        referenceBytes,
      );
      expect(
        WakeOnLanService.parseMacAddress('64cbe904bd44'),
        referenceBytes,
      );
      expect(
        WakeOnLanService.parseMacAddress('64cb.e904.bd44'),
        referenceBytes,
      );
    });

    test('parseMacAddress throws FormatException for invalid MAC', () {
      expect(
        () => WakeOnLanService.parseMacAddress('invalid-mac'),
        throwsFormatException,
      );
      expect(
        () => WakeOnLanService.parseMacAddress('12:34:56'),
        throwsFormatException,
      );
      expect(
        () => WakeOnLanService.parseMacAddress(''),
        throwsFormatException,
      );
    });

    test('createMagicPacket produces exactly 102 bytes conforming to spec', () {
      final packet = WakeOnLanService.createMagicPacket(referenceMac);

      expect(packet.length, 102);

      // Verify 6-byte sync header of 0xFF
      for (var i = 0; i < 6; i++) {
        expect(packet[i], 0xFF, reason: 'Sync byte at index $i should be 0xFF');
      }

      // Verify 16 repetitions of target MAC
      var offset = 6;
      for (var r = 0; r < 16; r++) {
        for (var b = 0; b < 6; b++) {
          expect(
            packet[offset++],
            referenceBytes[b],
            reason: 'Mismatch at repetition $r byte $b (offset $offset)',
          );
        }
      }
    });

    test('wake executes without crashing', () async {
      const service = WakeOnLanService();
      // Test broadcast dispatching (using loopback or directed subnet)
      await expectLater(
        service.wake(referenceMac, targetHost: '127.0.0.1', repeatCount: 1),
        completes,
      );
    });
  });
}
