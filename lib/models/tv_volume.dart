/// Represents the audio volume and mute status of the TV.
class TvVolume {
  /// Master volume level (typically 0 to 100).
  final int volume;

  /// Whether audio output is currently muted.
  final bool isMuted;

  /// The maximum volume supported by the active audio output.
  final int maxVolume;

  /// Current audio output destination (e.g. "tv_speaker", "external_arc", "optical").
  final String soundOutput;

  const TvVolume({
    this.volume = 0,
    this.isMuted = false,
    this.maxVolume = 100,
    this.soundOutput = 'tv_speaker',
  });

  TvVolume copyWith({
    int? volume,
    bool? isMuted,
    int? maxVolume,
    String? soundOutput,
  }) {
    return TvVolume(
      volume: volume ?? this.volume,
      isMuted: isMuted ?? this.isMuted,
      maxVolume: maxVolume ?? this.maxVolume,
      soundOutput: soundOutput ?? this.soundOutput,
    );
  }

  Map<String, dynamic> toJson() => {
        'volume': volume,
        'isMuted': isMuted,
        'maxVolume': maxVolume,
        'soundOutput': soundOutput,
      };

  factory TvVolume.fromJson(Map<String, dynamic> json) {
    // webOS audio/getVolume response format:
    // {"volume": 22, "muted": false, "volumeStatus": {"soundOutput": "tv_speaker", "maxVolume": 100}}
    final volumeStatus = json['volumeStatus'] as Map<String, dynamic>?;
    return TvVolume(
      volume: (json['volume'] as num?)?.toInt() ??
          (volumeStatus?['volume'] as num?)?.toInt() ??
          0,
      isMuted: (json['muted'] as bool?) ??
          (volumeStatus?['muteStatus'] as bool?) ??
          false,
      maxVolume: (volumeStatus?['maxVolume'] as num?)?.toInt() ??
          (json['maxVolume'] as num?)?.toInt() ??
          100,
      soundOutput: (volumeStatus?['soundOutput'] as String?) ??
          (json['soundOutput'] as String?) ??
          'tv_speaker',
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TvVolume &&
          runtimeType == other.runtimeType &&
          volume == other.volume &&
          isMuted == other.isMuted &&
          maxVolume == other.maxVolume &&
          soundOutput == other.soundOutput;

  @override
  int get hashCode =>
      volume.hashCode ^
      isMuted.hashCode ^
      maxVolume.hashCode ^
      soundOutput.hashCode;

  @override
  String toString() =>
      'TvVolume(volume: $volume, muted: $isMuted, soundOutput: $soundOutput)';
}
