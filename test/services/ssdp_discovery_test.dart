import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/core/constants.dart';
import 'package:lg_remote_control/services/ssdp_discovery.dart';

void main() {
  group('SsdpDiscoveryService M-SEARCH Packet Construction Tests', () {
    test('buildMSearchPacket generates RFC-compliant SSDP datagram', () {
      final packet = SsdpDiscoveryService.buildMSearchPacket(mx: 2);

      expect(packet, startsWith('M-SEARCH * HTTP/1.1\r\n'));
      expect(packet, contains('HOST: 239.255.255.250:1900\r\n'));
      expect(packet, contains('MAN: "ssdp:discover"\r\n'));
      expect(packet, contains('MX: 2\r\n'));
      expect(
        packet,
        contains('ST: ${WebOsConstants.ssdpSearchTarget}\r\n'),
      );
      expect(packet, endsWith('\r\n\r\n'));
    });

    test('buildMSearchPacket supports custom search targets and timeout', () {
      final packet = SsdpDiscoveryService.buildMSearchPacket(
        searchTarget: 'ssdp:all',
        mx: 5,
      );

      expect(packet, contains('ST: ssdp:all\r\n'));
      expect(packet, contains('MX: 5\r\n'));
    });
  });

  group('SsdpDiscoveryService Response Header Parsing Tests', () {
    test('parseSsdpResponse extracts standard HTTP headers into lowercase map',
        () {
      const sampleResponse = 'HTTP/1.1 200 OK\r\n'
          'CACHE-CONTROL: max-age=1800\r\n'
          'DATE: Wed, 14 Oct 2026 12:00:00 GMT\r\n'
          'EXT:\r\n'
          'LOCATION: http://192.168.1.19:1537/roap/api/device.xml\r\n'
          'SERVER: Linux/3.10.0 UPnP/1.0 DLNADOC/1.50\r\n'
          'ST: urn:lge-com:service:webos-second-screen:1\r\n'
          'USN: uuid:12345678-abcd-ef01-2345-6789abcdef01::urn:lge-com:service:webos-second-screen:1\r\n'
          '\r\n';

      final headers = SsdpDiscoveryService.parseSsdpResponse(sampleResponse);

      expect(headers['LOCATION'],
          equals('http://192.168.1.19:1537/roap/api/device.xml'));
      expect(
          headers['ST'], equals('urn:lge-com:service:webos-second-screen:1'));
      expect(headers['CACHE-CONTROL'], equals('max-age=1800'));
      expect(headers['SERVER'], contains('Linux/3.10.0'));
      expect(headers['USN'], contains('uuid:12345678-abcd-ef01'));
    });

    test('parseSsdpResponse handles Unix LF newlines and empty values', () {
      const lfResponse = 'HTTP/1.1 200 OK\n'
          'Location: http://10.0.0.50:8080/device.xml\n'
          'ST: urn:schemas-upnp-org:device:MediaRenderer:1\n'
          'EXT:\n';

      final headers = SsdpDiscoveryService.parseSsdpResponse(lfResponse);

      expect(headers['LOCATION'], equals('http://10.0.0.50:8080/device.xml'));
      expect(
          headers['ST'], equals('urn:schemas-upnp-org:device:MediaRenderer:1'));
      expect(headers['EXT'], equals(''));
    });
  });

  group('SsdpDiscoveryService Device XML Parsing Tests', () {
    test(
        'parseDeviceXml extracts friendlyName, modelName, and UDN from LG device.xml',
        () {
      const sampleXml = '''<?xml version="1.0" encoding="UTF-8"?>
<root xmlns="urn:schemas-upnp-org:device-1-0">
  <specVersion>
    <major>1</major>
    <minor>0</minor>
  </specVersion>
  <device>
    <deviceType>urn:schemas-upnp-org:device:MediaRenderer:1</deviceType>
    <friendlyName>[LG] webOS TV OLED48C1PSA</friendlyName>
    <manufacturer>LG Electronics</manufacturer>
    <modelName>OLED48C1PSA</modelName>
    <modelNumber>48C1</modelNumber>
    <UDN>uuid:390fd7a7-f8bd-f982-5563-6e3f9c99b697</UDN>
  </device>
</root>''';
      final info = SsdpDiscoveryService.parseDeviceXml(sampleXml);

      expect(info['friendlyName'], equals('[LG] webOS TV OLED48C1PSA'));
      expect(info['modelName'], equals('OLED48C1PSA'));
      expect(info['modelNumber'], equals('48C1'));
      expect(info['manufacturer'], equals('LG Electronics'));
      expect(info['udn'], equals('uuid:390fd7a7-f8bd-f982-5563-6e3f9c99b697'));
    });

    test('parseDeviceXml falls back gracefully when XML tags are missing', () {
      const minimalXml =
          '<root><device><friendlyName>Living Room TV</friendlyName></device></root>';
      final info = SsdpDiscoveryService.parseDeviceXml(minimalXml);

      expect(info['friendlyName'], equals('Living Room TV'));
      expect(info['modelName'], isNull);
    });
  });

  group('SsdpDiscoveryService Security IPv4 Boundary Checks', () {
    test('isPrivateIPv4 accepts loopback and RFC 1918 private subnets', () {
      // Loopback
      expect(SsdpDiscoveryService.isPrivateIPv4('127.0.0.1'), isTrue);
      expect(SsdpDiscoveryService.isPrivateIPv4('127.255.255.254'), isTrue);

      // Class A: 10.0.0.0/8
      expect(SsdpDiscoveryService.isPrivateIPv4('10.0.0.1'), isTrue);
      expect(SsdpDiscoveryService.isPrivateIPv4('10.254.1.99'), isTrue);

      // Class B: 172.16.0.0/12
      expect(SsdpDiscoveryService.isPrivateIPv4('172.16.0.1'), isTrue);
      expect(SsdpDiscoveryService.isPrivateIPv4('172.31.255.254'), isTrue);

      // Class C: 192.168.0.0/16
      expect(SsdpDiscoveryService.isPrivateIPv4('192.168.1.19'), isTrue);
      expect(SsdpDiscoveryService.isPrivateIPv4('192.168.0.1'), isTrue);

      // Link-Local: 169.254.0.0/16
      expect(SsdpDiscoveryService.isPrivateIPv4('169.254.10.20'), isTrue);
    });

    test('isPrivateIPv4 rejects public WAN IP addresses', () {
      // Public DNS / WAN addresses
      expect(SsdpDiscoveryService.isPrivateIPv4('8.8.8.8'), isFalse);
      expect(SsdpDiscoveryService.isPrivateIPv4('1.1.1.1'), isFalse);
      expect(SsdpDiscoveryService.isPrivateIPv4('172.32.0.1'),
          isFalse); // outside 172.16 - 172.31
      expect(SsdpDiscoveryService.isPrivateIPv4('192.169.1.1'),
          isFalse); // outside 192.168
      expect(SsdpDiscoveryService.isPrivateIPv4('203.0.113.195'), isFalse);
      expect(SsdpDiscoveryService.isPrivateIPv4('not_an_ip'), isFalse);
      expect(SsdpDiscoveryService.isPrivateIPv4(''), isFalse);
    });
  });
}
