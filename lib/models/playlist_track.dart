class PlaylistTrack {
  final String id;
  final String trackId; // YouTube videoId
  final String title;
  final String? thumbnail;
  final int durationMs;
  final String source; // 'youtube'
  final int position; // playlist order
  final String? addedBy;
  final DateTime createdAt;

  PlaylistTrack({
    required this.id,
    required this.trackId,
    required this.title,
    this.thumbnail,
    required this.durationMs,
    this.source = 'youtube',
    required this.position,
    this.addedBy,
    required this.createdAt,
  });

  factory PlaylistTrack.fromJson(Map<String, dynamic> json) {
    return PlaylistTrack(
      id: json['id'] as String,
      trackId: json['track_id'] as String,
      title: json['title'] as String,
      thumbnail: json['thumbnail'] as String?,
      durationMs: json['duration_ms'] as int? ?? 0,
      source: json['source'] as String? ?? 'youtube',
      position: json['position'] as int? ?? 0,
      addedBy: json['added_by'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'track_id': trackId,
      'title': title,
      'thumbnail': thumbnail,
      'duration_ms': durationMs,
      'source': source,
      'position': position,
      'added_by': addedBy,
      'created_at': createdAt.toIso8601String(),
    };
  }

  PlaylistTrack copyWith({
    String? id,
    String? trackId,
    String? title,
    String? thumbnail,
    int? durationMs,
    String? source,
    int? position,
    String? addedBy,
    DateTime? createdAt,
  }) {
    return PlaylistTrack(
      id: id ?? this.id,
      trackId: trackId ?? this.trackId,
      title: title ?? this.title,
      thumbnail: thumbnail ?? this.thumbnail,
      durationMs: durationMs ?? this.durationMs,
      source: source ?? this.source,
      position: position ?? this.position,
      addedBy: addedBy ?? this.addedBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  String get formattedDuration {
    final duration = Duration(milliseconds: durationMs);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  String toString() {
    return 'PlaylistTrack(id: $id, trackId: $trackId, title: $title, position: $position)';
  }
}
