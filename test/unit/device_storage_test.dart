import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/models/discovered_tv.dart';
import 'package:lg_remote_control/services/device_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('DeviceStorage Tests', () {
    late DeviceStorage storage;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      storage = DeviceStorage();
    });

    test('saveDevice and loadLastDevice persist TV configuration', () async {
      const tv = DiscoveredTv(
        host: '192.168.1.19',
        mac: '64:cb:e9:04:bd:44',
        name: 'ArthurTV',
        model: 'OLED48C1PSA',
      );

      await storage.saveDevice(
        tv,
        clientKey: 'test_client_key_123',
        certFingerprint: 'abcd1234sha256',
      );

      final loaded = await storage.loadLastDevice();
      expect(loaded, isNotNull);
      expect(loaded!.host, '192.168.1.19');
      expect(loaded.mac, '64:cb:e9:04:bd:44');
      expect(loaded.name, 'ArthurTV');
      expect(loaded.model, 'OLED48C1PSA');

      // Verify client key and cert pin
      final key = await storage.loadClientKey('192.168.1.19');
      expect(key, 'test_client_key_123');

      final pin = await storage.loadCertFingerprint('192.168.1.19');
      expect(pin, 'abcd1234sha256');
    });

    test('client key lifecycle: save, load, delete', () async {
      const host = '192.168.1.50';
      expect(await storage.loadClientKey(host), isNull);

      await storage.saveClientKey(host, 'key_abc');
      expect(await storage.loadClientKey(host), 'key_abc');

      await storage.deleteClientKey(host);
      expect(await storage.loadClientKey(host), isNull);
    });

    test('certificate pin lifecycle: save, load, delete', () async {
      const host = '192.168.1.60';
      expect(await storage.loadCertFingerprint(host), isNull);

      await storage.saveCertFingerprint(host, 'fingerprint_xyz');
      expect(await storage.loadCertFingerprint(host), 'fingerprint_xyz');

      await storage.deleteCertFingerprint(host);
      expect(await storage.loadCertFingerprint(host), isNull);
    });

    test('favorites management and toggle', () async {
      expect(await storage.loadFavorites(), isEmpty);

      await storage.saveFavorites(['netflix', 'youtube.leanback.v4']);
      expect(
        await storage.loadFavorites(),
        containsAll(['netflix', 'youtube.leanback.v4']),
      );

      // Toggle off netflix
      final isFavAfterRemove = await storage.toggleFavorite('netflix');
      expect(isFavAfterRemove, isFalse);
      expect((await storage.loadFavorites()).contains('netflix'), isFalse);

      // Toggle on amazon
      final isFavAfterAdd = await storage.toggleFavorite('amazon');
      expect(isFavAfterAdd, isTrue);
      expect((await storage.loadFavorites()).contains('amazon'), isTrue);
    });
  });
}
