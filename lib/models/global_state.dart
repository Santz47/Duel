class GlobalState {
  final String id;
  final String? currentTrackId;
  final bool isPlaying;
  final int positionMs;
  final DateTime updatedAt;

  GlobalState({
    required this.id,
    this.currentTrackId,
    required this.isPlaying,
    required this.positionMs,
    required this.updatedAt,
  });

  factory GlobalState.fromJson(Map<String, dynamic> json) {
    return GlobalState(
      id: json['id'] as String,
      currentTrackId: json['current_track_id'] as String?,
      isPlaying: json['is_playing'] as bool? ?? false,
      positionMs: json['position_ms'] as int? ?? 0,
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'current_track_id': currentTrackId,
      'is_playing': isPlaying,
      'position_ms': positionMs,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  GlobalState copyWith({
    String? id,
    String? currentTrackId,
    bool? isPlaying,
    int? positionMs,
    DateTime? updatedAt,
    bool clearCurrentTrackId = false,
  }) {
    return GlobalState(
      id: id ?? this.id,
      currentTrackId: clearCurrentTrackId ? null : (currentTrackId ?? this.currentTrackId),
      isPlaying: isPlaying ?? this.isPlaying,
      positionMs: positionMs ?? this.positionMs,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'GlobalState(id: $id, currentTrackId: $currentTrackId, isPlaying: $isPlaying, positionMs: $positionMs, updatedAt: $updatedAt)';
  }
}
