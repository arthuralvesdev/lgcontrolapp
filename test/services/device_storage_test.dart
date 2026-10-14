import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/models/discovered_tv.dart';
import 'package:lg_remote_control/services/device_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DeviceStorage storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = DeviceStorage();
  });

  group('DeviceStorage Device Metadata Persistence Tests', () {
    test(
        'saveDevice and loadLastDevice correctly persist and retrieve TV configuration',
        () async {
      const tv = DiscoveredTv(
        host: '192.168.1.19',
        mac: '64:cb:e9:04:bd:44',
        name: 'ArthurTV',
        model: 'OLED48C1PSA',
      );

      expect(await storage.loadLastDevice(), isNull);

      await storage.saveDevice(
        tv,
        clientKey: 'secret_client_key_123',
        certFingerprint: 'sha256_cert_fingerprint_abc',
      );

      final loaded = await storage.loadLastDevice();
      expect(loaded, isNotNull);
      expect(loaded!.host, equals('192.168.1.19'));
      expect(loaded.mac, equals('64:cb:e9:04:bd:44'));
      expect(loaded.name, equals('ArthurTV'));
      expect(loaded.model, equals('OLED48C1PSA'));

      // Also verify clientKey and certFingerprint were persisted
      final key = await storage.loadClientKey('192.168.1.19');
      expect(key, equals('secret_client_key_123'));

      final certPin = await storage.loadCertFingerprint('192.168.1.19');
      expect(certPin, equals('sha256_cert_fingerprint_abc'));
    });

    test('loadAllDevices returns all unique saved devices', () async {
      const tv1 = DiscoveredTv(
        host: '192.168.1.19',
        name: 'Living Room OLED',
        mac: '64:cb:e9:04:bd:44',
      );
      const tv2 = DiscoveredTv(
        host: '192.168.1.25',
        name: 'Bedroom TV',
        mac: '11:22:33:44:55:66',
      );

      await storage.saveDevice(tv1);
      await storage.saveDevice(tv2);

      final all = await storage.loadAllDevices();
      expect(all.length, equals(2));
      expect(all.any((d) => d.host == '192.168.1.19'), isTrue);
      expect(all.any((d) => d.host == '192.168.1.25'), isTrue);
    });
  });

  group('DeviceStorage Client Key & Certificate Pinning Tests', () {
    test('saveClientKey, loadClientKey, and deleteClientKey lifecycle',
        () async {
      const host = '192.168.1.19';
      expect(await storage.loadClientKey(host), isNull);

      await storage.saveClientKey(host, 'token_xyz_789');
      expect(await storage.loadClientKey(host), equals('token_xyz_789'));

      await storage.deleteClientKey(host);
      expect(await storage.loadClientKey(host), isNull);
    });

    test(
        'saveCertFingerprint, loadCertFingerprint, and deleteCertFingerprint lifecycle',
        () async {
      const host = '192.168.1.19';
      expect(await storage.loadCertFingerprint(host), isNull);

      await storage.saveCertFingerprint(host,
          'E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855');
      expect(
        await storage.loadCertFingerprint(host),
        equals(
            'E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855'),
      );

      await storage.deleteCertFingerprint(host);
      expect(await storage.loadCertFingerprint(host), isNull);
    });
  });

  group('DeviceStorage Favorites & Clear Tests', () {
    test('saveFavorites and toggleFavorite manage pinned apps', () async {
      expect(await storage.loadFavorites(), isEmpty);

      await storage.saveFavorites(['netflix', 'youtube']);
      expect(await storage.loadFavorites(), equals(['netflix', 'youtube']));

      // Toggle off netflix
      final isNowFav1 = await storage.toggleFavorite('netflix');
      expect(isNowFav1, isFalse);
      expect(await storage.loadFavorites(), equals(['youtube']));

      // Toggle on amazon
      final isNowFav2 = await storage.toggleFavorite('amazon');
      expect(isNowFav2, isTrue);
      expect(await storage.loadFavorites(), contains('amazon'));
      expect(await storage.loadFavorites(), contains('youtube'));
    });

    test('clearAll wipes all stored data', () async {
      await storage.saveClientKey('192.168.1.19', 'key');
      await storage.saveFavorites(['netflix']);

      await storage.clearAll();

      expect(await storage.loadClientKey('192.168.1.19'), isNull);
      expect(await storage.loadFavorites(), isEmpty);
      expect(await storage.loadLastDevice(), isNull);
    });
  });
}
