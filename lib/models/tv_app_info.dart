/// Represents an installed application or launch point on the LG webOS TV.
class TvAppInfo {
  /// Unique package identifier (e.g. "netflix", "youtube.leanback.v4").
  final String id;

  /// User-facing display title (e.g. "Netflix", "YouTube").
  final String title;

  /// HTTP URL to the application icon.
  final String? icon;

  /// HTTP URL to background banner image.
  final String? bgImage;

  /// Launch parameters required by the app.
  final Map<String, dynamic>? params;

  /// Whether user has pinned this app as a favorite.
  final bool isFavorite;

  const TvAppInfo({
    required this.id,
    required this.title,
    this.icon,
    this.bgImage,
    this.params,
    this.isFavorite = false,
  });

  /// Whether this is a built-in webOS or LG system application.
  ///
  /// Important for the Clean Home Navigation pattern: system apps and HDMI inputs
  /// should NOT be closed before sending the HOME command.
  bool get isSystemApp =>
      id.startsWith('com.webos.') ||
      id.startsWith('com.lge.') ||
      id == 'com.webos.app.home' ||
      id == 'com.webos.app.livetv';

  TvAppInfo copyWith({
    String? id,
    String? title,
    String? icon,
    String? bgImage,
    Map<String, dynamic>? params,
    bool? isFavorite,
  }) {
    return TvAppInfo(
      id: id ?? this.id,
      title: title ?? this.title,
      icon: icon ?? this.icon,
      bgImage: bgImage ?? this.bgImage,
      params: params ?? this.params,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        if (icon != null) 'icon': icon,
        if (bgImage != null) 'bgImage': bgImage,
        if (params != null) 'params': params,
        'isFavorite': isFavorite,
      };

  factory TvAppInfo.fromJson(Map<String, dynamic> json) => TvAppInfo(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        icon: json['icon'] as String?,
        bgImage: json['bgImage'] as String?,
        params: json['params'] as Map<String, dynamic>?,
        isFavorite: json['isFavorite'] as bool? ?? false,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TvAppInfo && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'TvAppInfo(id: $id, title: $title, isFavorite: $isFavorite)';
}
