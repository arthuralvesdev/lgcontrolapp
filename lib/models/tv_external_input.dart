/// Represents an external hardware input (e.g. HDMI 1-4) on the LG webOS TV.
class TvExternalInput {
  /// Input port identifier (e.g. "HDMI_1", "HDMI_2").
  final String id;

  /// Default port label (e.g. "HDMI 1", "HDMI 2 (eARC)").
  final String label;

  /// Hardware port index (1-based).
  final int? port;

  /// Whether an active video signal/cable is connected to the port.
  final bool connected;

  /// Associated system application ID (e.g. "com.webos.app.hdmi1").
  final String appId;

  /// Icon URL.
  final String? icon;

  /// Resolved CEC / Simplink device name (e.g. "PlayStation 5", "Apple TV").
  final String? osdName;

  const TvExternalInput({
    required this.id,
    required this.label,
    this.port,
    required this.connected,
    required this.appId,
    this.icon,
    this.osdName,
  });

  /// User-friendly display name, preferring the CEC/Simplink name if present.
  String get displayName =>
      (osdName != null && osdName!.trim().isNotEmpty) ? osdName!.trim() : label;

  TvExternalInput copyWith({
    String? id,
    String? label,
    int? port,
    bool? connected,
    String? appId,
    String? icon,
    String? osdName,
  }) {
    return TvExternalInput(
      id: id ?? this.id,
      label: label ?? this.label,
      port: port ?? this.port,
      connected: connected ?? this.connected,
      appId: appId ?? this.appId,
      icon: icon ?? this.icon,
      osdName: osdName ?? this.osdName,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        if (port != null) 'port': port,
        'connected': connected,
        'appId': appId,
        if (icon != null) 'icon': icon,
        if (osdName != null) 'osdName': osdName,
      };

  factory TvExternalInput.fromJson(Map<String, dynamic> json) {
    // webOS returns subList containing CEC device details:
    // "subList": [{"osdName": "PlayStation 5", "deviceId": "CEC_DEVICE_1"}]
    String? resolvedOsdName = json['osdName'] as String?;
    if (resolvedOsdName == null || resolvedOsdName.isEmpty) {
      final subList = json['subList'] as List<dynamic>?;
      if (subList != null && subList.isNotEmpty) {
        final firstSub = subList.first as Map<String, dynamic>?;
        resolvedOsdName = firstSub?['osdName'] as String?;
      }
    }

    return TvExternalInput(
      id: json['id'] as String? ?? '',
      label: json['label'] as String? ?? '',
      port: (json['port'] as num?)?.toInt(),
      connected: json['connected'] as bool? ?? false,
      appId: json['appId'] as String? ?? '',
      icon: json['icon'] as String?,
      osdName: resolvedOsdName,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TvExternalInput &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          connected == other.connected &&
          osdName == other.osdName;

  @override
  int get hashCode => id.hashCode ^ connected.hashCode ^ osdName.hashCode;

  @override
  String toString() =>
      'TvExternalInput(id: $id, displayName: $displayName, connected: $connected)';
}
