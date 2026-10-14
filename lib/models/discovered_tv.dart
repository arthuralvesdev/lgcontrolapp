/// Represents an LG webOS TV discovered on the local network or configured manually.
class DiscoveredTv {
  /// The IP address or hostname of the TV.
  final String host;

  /// The secure WebSocket port (webOS 6.x defaults to 3001).
  final int port;

  /// The friendly display name of the TV (e.g. "ArthurTV", "Living Room TV").
  final String name;

  /// The hardware/marketing model name (e.g. "OLED48C1PSA", "LG webOS TV").
  final String model;

  /// The IEEE 802 MAC address of the TV, used for Wake-on-LAN.
  final String mac;

  /// Unique Device Name / UUID from SSDP discovery.
  final String? uuid;

  /// The HTTP URL to the UPnP `device.xml` description file.
  final String? location;

  /// Timestamp when the TV was discovered or last verified.
  final DateTime? lastSeen;

  const DiscoveredTv({
    required this.host,
    this.port = 3001,
    this.name = 'LG TV',
    this.model = 'OLED48C1PSA',
    this.mac = '',
    this.uuid,
    this.location,
    this.lastSeen,
  });

  /// The full WebSocket endpoint URL for webOS 6.x.
  String get wsUrl => 'wss://$host:$port/';

  DiscoveredTv copyWith({
    String? host,
    int? port,
    String? name,
    String? model,
    String? mac,
    String? uuid,
    String? location,
    DateTime? lastSeen,
  }) {
    return DiscoveredTv(
      host: host ?? this.host,
      port: port ?? this.port,
      name: name ?? this.name,
      model: model ?? this.model,
      mac: mac ?? this.mac,
      uuid: uuid ?? this.uuid,
      location: location ?? this.location,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }

  Map<String, dynamic> toJson() => {
        'host': host,
        'port': port,
        'name': name,
        'model': model,
        'mac': mac,
        if (uuid != null) 'uuid': uuid,
        if (location != null) 'location': location,
        if (lastSeen != null) 'lastSeen': lastSeen!.toIso8601String(),
      };

  factory DiscoveredTv.fromJson(Map<String, dynamic> json) => DiscoveredTv(
        host: json['host'] as String? ?? '',
        port: json['port'] as int? ?? 3001,
        name: json['name'] as String? ?? 'LG TV',
        model: json['model'] as String? ?? 'OLED48C1PSA',
        mac: json['mac'] as String? ?? '',
        uuid: json['uuid'] as String?,
        location: json['location'] as String?,
        lastSeen: json['lastSeen'] != null
            ? DateTime.tryParse(json['lastSeen'] as String)
            : null,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DiscoveredTv &&
          runtimeType == other.runtimeType &&
          host == other.host &&
          (mac.isEmpty ||
              other.mac.isEmpty ||
              mac.toLowerCase() == other.mac.toLowerCase());

  @override
  int get hashCode => host.hashCode;

  @override
  String toString() =>
      'DiscoveredTv(name: $name, host: $host, port: $port, model: $model, mac: $mac)';
}
