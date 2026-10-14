/// Represents a discovered or saved TV device.
class TvDevice {
  const TvDevice({
    required this.id,
    required this.name,
    required this.host,
    this.port = 3001,
    this.modelName,
    this.clientKey,
    this.isSaved = false,
    this.lastConnected,
  });

  /// Unique identifier (e.g. UUID, MAC, or host).
  final String id;

  /// User-friendly name (e.g. "LG OLED55C1", "Living Room TV").
  final String name;

  /// IP address or hostname on the local network.
  final String host;

  /// Communication port (default 3001 for wss or 3000 for ws).
  final int port;

  /// Hardware model name if reported.
  final String? modelName;

  /// Authenticated pairing key if already paired.
  final String? clientKey;

  /// Whether this device was explicitly saved to favorites/recents.
  final bool isSaved;

  /// Timestamp of the last successful connection.
  final DateTime? lastConnected;

  TvDevice copyWith({
    String? id,
    String? name,
    String? host,
    int? port,
    String? modelName,
    String? clientKey,
    bool? isSaved,
    DateTime? lastConnected,
  }) {
    return TvDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      host: host ?? this.host,
      port: port ?? this.port,
      modelName: modelName ?? this.modelName,
      clientKey: clientKey ?? this.clientKey,
      isSaved: isSaved ?? this.isSaved,
      lastConnected: lastConnected ?? this.lastConnected,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'host': host,
      'port': port,
      if (modelName != null) 'modelName': modelName,
      if (clientKey != null) 'clientKey': clientKey,
      'isSaved': isSaved,
      if (lastConnected != null)
        'lastConnected': lastConnected!.toIso8601String(),
    };
  }

  factory TvDevice.fromJson(Map<String, dynamic> json) {
    return TvDevice(
      id: json['id'] as String? ?? json['host'] as String,
      name: json['name'] as String? ?? 'LG TV',
      host: json['host'] as String,
      port: (json['port'] as num?)?.toInt() ?? 3001,
      modelName: json['modelName'] as String?,
      clientKey: json['clientKey'] as String?,
      isSaved: json['isSaved'] as bool? ?? false,
      lastConnected: json['lastConnected'] != null
          ? DateTime.tryParse(json['lastConnected'] as String)
          : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TvDevice &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          host == other.host;

  @override
  int get hashCode => id.hashCode ^ host.hashCode;

  @override
  String toString() => 'TvDevice(name: $name, host: $host:$port)';
}
