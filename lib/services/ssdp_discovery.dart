import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../core/constants.dart';
import '../models/discovered_tv.dart';

/// Simple Service Discovery Protocol (SSDP) service for discovering LG webOS TVs
/// on the local area network using UPnP M-SEARCH over UDP multicast.
class SsdpDiscoveryService {
  final HttpClient _httpClient;

  SsdpDiscoveryService({HttpClient? httpClient})
      : _httpClient = httpClient ?? HttpClient() {
    _httpClient.connectionTimeout = const Duration(seconds: 3);
  }

  /// Checks if an IPv4 address belongs to a private network (RFC 1918 / Link-Local / Loopback).
  static bool isPrivateIPv4(String host) {
    final parsed = InternetAddress.tryParse(host);
    if (parsed == null || parsed.type != InternetAddressType.IPv4) {
      return false;
    }

    final raw = parsed.rawAddress;
    final b0 = raw[0];
    final b1 = raw[1];

    // 127.0.0.0/8 (Loopback for local testing)
    if (b0 == 127) return true;
    // 10.0.0.0/8
    if (b0 == 10) return true;
    // 172.16.0.0/12
    if (b0 == 172 && (b1 >= 16 && b1 <= 31)) return true;
    // 192.168.0.0/16
    if (b0 == 192 && b1 == 168) return true;
    // 169.254.0.0/16 (Link-Local)
    if (b0 == 169 && b1 == 254) return true;

    return false;
  }

  /// Builds the standard SSDP M-SEARCH plain-text datagram payload.
  static String buildMSearchPacket({
    String searchTarget = WebOsConstants.ssdpSearchTarget,
    int mx = 2,
  }) {
    return 'M-SEARCH * HTTP/1.1\r\n'
        'HOST: ${WebOsConstants.ssdpMulticastAddress}:${WebOsConstants.ssdpPort}\r\n'
        'MAN: "ssdp:discover"\r\n'
        'MX: $mx\r\n'
        'ST: $searchTarget\r\n'
        '\r\n';
  }

  /// Parses raw HTTP/1.1 SSDP response lines into a case-insensitive header map.
  static Map<String, String> parseSsdpResponse(String responseText) {
    final headers = <String, String>{};
    final lines = responseText.split(RegExp(r'\r?\n'));

    for (final line in lines) {
      final colonIndex = line.indexOf(':');
      if (colonIndex > 0) {
        final key = line.substring(0, colonIndex).trim().toUpperCase();
        final value = line.substring(colonIndex + 1).trim();
        headers[key] = value;
      }
    }

    return headers;
  }

  /// Parses device metadata from UPnP `device.xml` content.
  static Map<String, String> parseDeviceXml(String xmlContent) {
    final result = <String, String>{};

    String? extractTag(String tag) {
      final reg =
          RegExp('<$tag>(.*?)</$tag>', caseSensitive: false, dotAll: true);
      final match = reg.firstMatch(xmlContent);
      return match?.group(1)?.trim();
    }

    final friendlyName = extractTag('friendlyName');
    final modelName = extractTag('modelName');
    final modelNumber = extractTag('modelNumber');
    final manufacturer = extractTag('manufacturer');
    final udn = extractTag('UDN');
    final serialNumber = extractTag('serialNumber');

    if (friendlyName != null) result['friendlyName'] = friendlyName;
    if (modelName != null) result['modelName'] = modelName;
    if (modelNumber != null) result['modelNumber'] = modelNumber;
    if (manufacturer != null) result['manufacturer'] = manufacturer;
    if (udn != null) result['udn'] = udn;
    if (serialNumber != null) result['serialNumber'] = serialNumber;

    return result;
  }

  /// Broadcasts an SSDP M-SEARCH packet and streams discovered TV devices.
  ///
  /// [timeout]: How long to listen for responses (default 4 seconds).
  /// [searchTarget]: UPnP search target ST header.
  Stream<DiscoveredTv> discover({
    Duration timeout = const Duration(seconds: 4),
    String searchTarget = WebOsConstants.ssdpSearchTarget,
  }) {
    late final StreamController<DiscoveredTv> controller;
    RawDatagramSocket? socket;
    Timer? timeoutTimer;
    final seenHosts = <String>{};

    controller = StreamController<DiscoveredTv>(
      onListen: () async {
        try {
          socket = await RawDatagramSocket.bind(
            InternetAddress.anyIPv4,
            0,
            reuseAddress: true,
            reusePort: true,
          );
          socket!.broadcastEnabled = true;

          try {
            socket!.joinMulticast(
              InternetAddress(WebOsConstants.ssdpMulticastAddress),
            );
          } catch (_) {
            // Multicast join might fail on some network interfaces; broadcast still functions.
          }

          // Send M-SEARCH packet
          final mSearch = buildMSearchPacket(searchTarget: searchTarget);
          final bytes = utf8.encode(mSearch);
          final multicastGroup =
              InternetAddress(WebOsConstants.ssdpMulticastAddress);

          socket!.send(bytes, multicastGroup, WebOsConstants.ssdpPort);

          // Handle incoming responses
          socket!.listen((event) async {
            if (event == RawSocketEvent.read) {
              final datagram = socket?.receive();
              if (datagram == null) return;

              final senderIp = datagram.address.address;
              if (seenHosts.contains(senderIp)) return;

              final message = utf8.decode(datagram.data, allowMalformed: true);
              final headers = parseSsdpResponse(message);

              final location = headers['LOCATION'];
              final st = headers['ST'];
              final usn = headers['USN'];

              // Validate search target
              if (st != null &&
                  !st.contains('webos-second-screen') &&
                  !st.contains('lge-com') &&
                  !st.contains('ssdp:all')) {
                return;
              }

              seenHosts.add(senderIp);

              // Inspect device.xml if location header is present
              DiscoveredTv tv = DiscoveredTv(
                host: senderIp,
                port: WebOsConstants.defaultWssPort,
                name: 'LG TV ($senderIp)',
                model: 'OLED48C1PSA',
                uuid: usn,
                location: location,
                lastSeen: DateTime.now(),
              );

              if (location != null && location.isNotEmpty) {
                try {
                  final uri = Uri.parse(location);
                  // Security Invariant: location host must be local RFC 1918
                  if (isPrivateIPv4(uri.host)) {
                    final req = await _httpClient.getUrl(uri);
                    req.followRedirects = false; // Prevent SSDP reflection
                    req.maxRedirects = 0;
                    final resp = await req.close().timeout(
                          const Duration(seconds: 3),
                        );

                    if (resp.statusCode == 200) {
                      final xml = await resp.transform(utf8.decoder).join();
                      final meta = parseDeviceXml(xml);
                      tv = tv.copyWith(
                        name: meta['friendlyName'] ?? tv.name,
                        model: meta['modelName'] ??
                            meta['modelNumber'] ??
                            tv.model,
                        uuid: meta['udn'] ?? tv.uuid,
                      );
                    }
                  }
                } catch (_) {
                  // Fall back to default DiscoveredTv if XML inspection fails
                }
              }

              if (!controller.isClosed) {
                controller.add(tv);
              }
            }
          });

          // Terminate discovery after timeout
          timeoutTimer = Timer(timeout, () {
            if (!controller.isClosed) {
              controller.close();
            }
          });
        } catch (e, st) {
          if (!controller.isClosed) {
            controller.addError(e, st);
            controller.close();
          }
        }
      },
      onCancel: () {
        timeoutTimer?.cancel();
        socket?.close();
      },
    );

    return controller.stream;
  }

  /// Convenience method to collect all discovered TVs within [timeout].
  Future<List<DiscoveredTv>> discoverOnce({
    Duration timeout = const Duration(seconds: 4),
    String searchTarget = WebOsConstants.ssdpSearchTarget,
  }) async {
    final list = <DiscoveredTv>[];
    await for (final tv
        in discover(timeout: timeout, searchTarget: searchTarget)) {
      list.add(tv);
    }
    return list;
  }

  /// Closes the underlying HTTP client.
  void dispose() {
    _httpClient.close();
  }
}
