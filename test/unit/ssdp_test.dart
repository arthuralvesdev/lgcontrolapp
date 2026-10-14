import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/core/constants.dart';
import 'package:lg_remote_control/services/ssdp_discovery.dart';

void main() {
  group('SsdpDiscoveryService Tests', () {
    test('buildMSearchPacket builds correct UPnP datagram', () {
      final packet = SsdpDiscoveryService.buildMSearchPacket(
        searchTarget: WebOsConstants.ssdpSearchTarget,
        mx: 2,
      );

      expect(packet, contains('M-SEARCH * HTTP/1.1\r\n'));
      expect(packet, contains('HOST: 239.255.255.250:1900\r\n'));
      expect(packet, contains('MAN: "ssdp:discover"\r\n'));
      expect(packet, contains('MX: 2\r\n'));
      expect(
        packet,
        contains('ST: urn:lge-com:service:webos-second-screen:1\r\n'),
      );
      expect(packet.endsWith('\r\n\r\n'), isTrue);
    });

    test('parseSsdpResponse extracts HTTP headers correctly', () {
      const rawResponse =
          'HTTP/1.1 200 OK\r\n'
          'CACHE-CONTROL: max-age=1800\r\n'
          'EXT:\r\n'
          'LOCATION: http://192.168.1.19:1537/roap/api/device.xml\r\n'
          'SERVER: Linux/3.10.0 UPnP/1.0 DLNADOC/1.50\r\n'
          'ST: urn:lge-com:service:webos-second-screen:1\r\n'
          'USN: uuid:12345678-abcd-ef01-2345-6789abcdef01::urn:lge-com:service:webos-second-screen:1\r\n'
          '\r\n';

      final headers = SsdpDiscoveryService.parseSsdpResponse(rawResponse);

      expect(
        headers['LOCATION'],
        'http://192.168.1.19:1537/roap/api/device.xml',
      );
      expect(headers['ST'], 'urn:lge-com:service:webos-second-screen:1');
      expect(headers['CACHE-CONTROL'], 'max-age=1800');
      expect(
        headers['USN'],
        'uuid:12345678-abcd-ef01-2345-6789abcdef01::urn:lge-com:service:webos-second-screen:1',
      );
    });

    test('parseDeviceXml parses LG TV metadata XML', () {
      const sampleXml = '''
<?xml version="1.0" encoding="utf-8"?>
<root xmlns="urn:schemas-upnp-org:device-1-0">
  <specVersion>
    <major>1</major>
    <minor>0</minor>
  </specVersion>
  <device>
    <deviceType>urn:schemas-upnp-org:device:Basic:1</deviceType>
    <friendlyName>ArthurTV</friendlyName>
    <manufacturer>LG Electronics</manufacturer>
    <manufacturerURL>http://www.lge.com</manufacturerURL>
    <modelDescription>LG webOS TV</modelDescription>
    <modelName>OLED48C1PSA</modelName>
    <modelNumber>webOS</modelNumber>
    <serialNumber>105NDBGD4892</serialNumber>
    <UDN>uuid:12345678-abcd-ef01-2345-6789abcdef01</UDN>
  </device>
</root>
''';

      final meta = SsdpDiscoveryService.parseDeviceXml(sampleXml);

      expect(meta['friendlyName'], 'ArthurTV');
      expect(meta['modelName'], 'OLED48C1PSA');
      expect(meta['modelNumber'], 'webOS');
      expect(meta['manufacturer'], 'LG Electronics');
      expect(meta['serialNumber'], '105NDBGD4892');
      expect(meta['udn'], 'uuid:12345678-abcd-ef01-2345-6789abcdef01');
    });

    test('isPrivateIPv4 validates RFC 1918 and loopback addresses', () {
      // Valid RFC 1918 & Loopback
      expect(SsdpDiscoveryService.isPrivateIPv4('192.168.1.19'), isTrue);
      expect(SsdpDiscoveryService.isPrivateIPv4('10.0.0.1'), isTrue);
      expect(SsdpDiscoveryService.isPrivateIPv4('172.16.0.5'), isTrue);
      expect(SsdpDiscoveryService.isPrivateIPv4('172.31.255.255'), isTrue);
      expect(SsdpDiscoveryService.isPrivateIPv4('127.0.0.1'), isTrue);
      expect(SsdpDiscoveryService.isPrivateIPv4('169.254.1.1'), isTrue);

      // Invalid / Public IPs
      expect(SsdpDiscoveryService.isPrivateIPv4('8.8.8.8'), isFalse);
      expect(SsdpDiscoveryService.isPrivateIPv4('1.1.1.1'), isFalse);
      expect(SsdpDiscoveryService.isPrivateIPv4('172.32.0.1'), isFalse);
      expect(SsdpDiscoveryService.isPrivateIPv4('not-an-ip'), isFalse);
    });
  });
}
