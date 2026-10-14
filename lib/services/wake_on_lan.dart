import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../core/constants.dart';

/// Service responsible for constructing and broadcasting Wake-on-LAN (WoL)
/// magic packets over UDP to wake the LG webOS TV from network standby.
class WakeOnLanService {
  const WakeOnLanService();

  /// Parses a MAC address in any common format (e.g. `64:cb:e9:04:bd:44`,
  /// `64-CB-E9-04-BD-44`, `64cbe904bd44`) into a list of 6 byte integers.
  ///
  /// Throws [FormatException] if the MAC address is malformed.
  static List<int> parseMacAddress(String macAddress) {
    final cleanMac = macAddress.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
    if (cleanMac.length != 12) {
      throw FormatException(
        'Invalid MAC address "$macAddress": must contain 12 hexadecimal characters.',
      );
    }

    final bytes = <int>[];
    for (var i = 0; i < 12; i += 2) {
      bytes.add(int.parse(cleanMac.substring(i, i + 2), radix: 16));
    }
    return bytes;
  }

  /// Constructs a standard 102-byte Wake-on-LAN magic packet:
  /// - 6 bytes of 0xFF (synchronization stream)
  /// - 16 successive repetitions of the target 6-byte MAC address
  ///
  /// Formula: 6 + (16 * 6) = 102 bytes.
  static Uint8List createMagicPacket(String macAddress) {
    final macBytes = parseMacAddress(macAddress);
    final packet = Uint8List(102);

    // 1. Sync header: 6 bytes of 0xFF
    for (var i = 0; i < 6; i++) {
      packet[i] = 0xFF;
    }

    // 2. Target MAC repeated 16 times
    var offset = 6;
    for (var r = 0; r < 16; r++) {
      for (var b = 0; b < 6; b++) {
        packet[offset++] = macBytes[b];
      }
    }

    return packet;
  }

  /// Broadcasts a Wake-on-LAN magic packet to wake the TV.
  ///
  /// [macAddress]: IEEE 802 MAC address of the target TV.
  /// [targetHost]: Optional directed IP address or subnet broadcast (e.g. `192.168.1.19` or `192.168.1.255`).
  /// [port]: UDP port (defaults to 9).
  /// [repeatCount]: Number of burst packets sent (defaults to 3, spaced 100ms apart).
  Future<void> wake(
    String macAddress, {
    String? targetHost,
    int port = WebOsConstants.wolPort,
    int repeatCount = 3,
    Duration interval = const Duration(milliseconds: 100),
  }) async {
    final packet = createMagicPacket(macAddress);
    RawDatagramSocket? socket;

    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket.broadcastEnabled = true;

      // Broadcast destination addresses:
      final destinations = <InternetAddress>[
        InternetAddress('255.255.255.255'),
      ];

      // Add directed host/subnet if provided
      if (targetHost != null && targetHost.isNotEmpty) {
        try {
          final resolved = InternetAddress.tryParse(targetHost);
          if (resolved != null && !destinations.contains(resolved)) {
            destinations.add(resolved);
          }
        } catch (_) {}
      }

      // Transmit burst packets spaced by interval
      for (var i = 0; i < repeatCount; i++) {
        for (final dest in destinations) {
          socket.send(packet, dest, port);
          // Also optionally send on port 7 for legacy routers
          if (port == 9) {
            socket.send(packet, dest, 7);
          }
        }
        if (i < repeatCount - 1) {
          await Future.delayed(interval);
        }
      }
    } finally {
      socket?.close();
    }
  }
}
