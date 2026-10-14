import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/core/sha256.dart';
import 'package:lg_remote_control/services/device_storage.dart';
import 'package:lg_remote_control/services/ssdp_discovery.dart';
import 'package:lg_remote_control/services/webos_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/mock_tv_server.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  group('Codebase Static Security Audit Tests', () {
    test('Verify no hardcoded credentials or passwords in lib/ source files',
        () {
      final libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue);

      final dartFiles = libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));

      final suspiciousPatterns = [
        RegExp(r'password\s*[:=]\s*["\x27][^"\x27]{4,}["\x27]',
            caseSensitive: false),
        RegExp(r'api_?key\s*[:=]\s*["\x27][a-zA-Z0-9_\-]{16,}["\x27]',
            caseSensitive: false),
        RegExp(r'client_?secret\s*[:=]\s*["\x27][^"\x27]{8,}["\x27]',
            caseSensitive: false),
        RegExp(r'bearer\s+[a-zA-Z0-9_\-\.]{20,}', caseSensitive: false),
      ];

      for (final file in dartFiles) {
        final content = file.readAsStringSync();
        for (final pattern in suspiciousPatterns) {
          final matches = pattern.allMatches(content);
          expect(
            matches.isEmpty,
            isTrue,
            reason: 'Found suspicious hardcoded secret in ${file.path}: '
                '${matches.map((m) => m.group(0)).toList()}',
          );
        }
      }
    });

    test(
        'Verify core connectivity services do not hardcode default production TV IPs',
        () {
      final coreFiles = [
        File('lib/services/webos_client.dart'),
        File('lib/core/tv_client.dart'),
        File('lib/services/device_storage.dart'),
      ];

      final defaultIpPattern = RegExp(r'''['"]192\.168\.\d+\.\d+['"]''');

      for (final file in coreFiles) {
        if (!file.existsSync()) continue;
        final content = file.readAsStringSync();
        final matches = defaultIpPattern.allMatches(content);
        expect(
          matches.isEmpty,
          isTrue,
          reason:
              'Hardcoded IP found in production connectivity service ${file.path}: '
              '${matches.map((m) => m.group(0)).toList()}',
        );
      }
    });

    test(
        'Verify client tokens and cert pins are loaded from storage, not hardcoded constants',
        () {
      final clientFile = File('lib/services/webos_client.dart');
      final content = clientFile.readAsStringSync();

      // Ensure storage lookup calls exist
      expect(content, contains('storage.loadClientKey'));
      expect(content, contains('storage.loadCertFingerprint'));

      // Ensure no hardcoded client keys in webos_client.dart
      expect(
        content
            .contains(RegExp(r'_clientKey\s*=\s*["\x27][a-f0-9]{16,}["\x27]')),
        isFalse,
      );
    });
  });

  group('TLS Transport Security & TOFU Certificate Pinning Policy Tests', () {
    late MockTvServer server;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      server = MockTvServer();
    });

    tearDown(() async {
      await server.stop();
    });

    test('RFC 1918 Private IPv4 Boundary Policy strictly enforced', () {
      // Loopback
      expect(SsdpDiscoveryService.isPrivateIPv4('127.0.0.1'), isTrue);

      // Class A: 10.0.0.0/8
      expect(SsdpDiscoveryService.isPrivateIPv4('10.0.0.1'), isTrue);
      expect(SsdpDiscoveryService.isPrivateIPv4('10.255.255.255'), isTrue);

      // Class B: 172.16.0.0/12
      expect(SsdpDiscoveryService.isPrivateIPv4('172.16.0.1'), isTrue);
      expect(SsdpDiscoveryService.isPrivateIPv4('172.31.255.254'), isTrue);
      expect(SsdpDiscoveryService.isPrivateIPv4('172.15.255.255'), isFalse);
      expect(SsdpDiscoveryService.isPrivateIPv4('172.32.0.1'), isFalse);

      // Class C: 192.168.0.0/16
      expect(SsdpDiscoveryService.isPrivateIPv4('192.168.1.19'), isTrue);
      expect(SsdpDiscoveryService.isPrivateIPv4('192.168.254.254'), isTrue);
      expect(SsdpDiscoveryService.isPrivateIPv4('192.167.1.1'), isFalse);
      expect(SsdpDiscoveryService.isPrivateIPv4('192.169.1.1'), isFalse);

      // Link-Local: 169.254.0.0/16
      expect(SsdpDiscoveryService.isPrivateIPv4('169.254.1.1'), isTrue);

      // Public Internet WAN: MUST be rejected
      expect(SsdpDiscoveryService.isPrivateIPv4('8.8.8.8'), isFalse);
      expect(SsdpDiscoveryService.isPrivateIPv4('1.1.1.1'), isFalse);
      expect(SsdpDiscoveryService.isPrivateIPv4('203.0.113.1'), isFalse);
    });

    test(
        'TOFU Policy: Connects securely on first-use and pins leaf certificate digest',
        () async {
      await server.start(useTls: true);

      final storage = DeviceStorage();
      final client = WebOsClient(
        port: server.port,
        isSecure: true,
        storage: storage,
        autoReconnect: false,
        defaultTimeout: const Duration(seconds: 3),
      );

      expect(await storage.loadCertFingerprint('127.0.0.1'), isNull);

      await client.connect('127.0.0.1');
      expect(client.isConnected, isTrue);

      // After successful connection and pairing, fingerprint must be committed to storage
      final pinnedDigest = await storage.loadCertFingerprint('127.0.0.1');
      expect(pinnedDigest, isNotNull);
      expect(pinnedDigest!.length, equals(64)); // SHA-256 hex string

      await client.disconnect();
      client.dispose();
    });

    test(
        'TOFU Policy: Matching pinned certificate digest succeeds reconnection',
        () async {
      await server.start(useTls: true);

      final storage = DeviceStorage();

      // First run: establish pin
      final client1 = WebOsClient(
        port: server.port,
        isSecure: true,
        storage: storage,
        autoReconnect: false,
        defaultTimeout: const Duration(seconds: 3),
      );
      await client1.connect('127.0.0.1');
      expect(client1.isConnected, isTrue);
      final pinned = await storage.loadCertFingerprint('127.0.0.1');
      expect(pinned, isNotNull);
      await client1.disconnect();
      client1.dispose();

      // Second run: reconnect with matching pin
      final client2 = WebOsClient(
        port: server.port,
        isSecure: true,
        storage: storage,
        autoReconnect: false,
        defaultTimeout: const Duration(seconds: 3),
      );
      await client2.connect('127.0.0.1');
      expect(client2.isConnected, isTrue);

      await client2.disconnect();
      client2.dispose();
    });

    test(
        'TOFU Policy: Mismatched certificate fingerprint immediately aborts TLS connection (Spoofing Protection)',
        () async {
      await server.start(useTls: true);

      final storage = DeviceStorage();

      // Store a rogue/tampered certificate fingerprint
      const tamperedFingerprint =
          '0000111122223333444455556666777788889999aaaabbbbccccddddeeeeffff';
      await storage.saveCertFingerprint('127.0.0.1', tamperedFingerprint);

      final client = WebOsClient(
        port: server.port,
        isSecure: true,
        storage: storage,
        autoReconnect: false,
        defaultTimeout: const Duration(seconds: 2),
      );

      // Attempting to connect with a mismatched fingerprint must abort the TLS handshake
      expect(
        () async => await client.connect('127.0.0.1'),
        throwsA(isA<Exception>()),
      );

      expect(client.isConnected, isFalse);
      client.dispose();
    });

    test('SHA-256 implementation adheres to NIST test vectors', () {
      // Empty string
      expect(
        Sha256.digest(const []),
        equals(
            'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'),
      );

      // 'abc'
      expect(
        Sha256.digest('abc'.codeUnits),
        equals(
            'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'),
      );
    });
  });
}
