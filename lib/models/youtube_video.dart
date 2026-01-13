class YouTubeVideo {
  final String videoId;
  final String title;
  final String thumbnailUrl;
  final int durationMs;
  final String channelTitle;

  YouTubeVideo({
    required this.videoId,
    required this.title,
    required this.thumbnailUrl,
    required this.durationMs,
    required this.channelTitle,
  });

  factory YouTubeVideo.fromJson(Map<String, dynamic> json) {
    // Parse duration from ISO 8601 format (e.g., "PT4M13S")
    final durationStr = json['contentDetails']?['duration'] as String? ?? 'PT0S';
    final durationMs = _parseDuration(durationStr);

    return YouTubeVideo(
      videoId: json['id'] as String,
      title: json['snippet']['title'] as String,
      thumbnailUrl: json['snippet']['thumbnails']['high']['url'] as String,
      durationMs: durationMs,
      channelTitle: json['snippet']['channelTitle'] as String? ?? '',
    );
  }

  static int _parseDuration(String duration) {
    // Parse ISO 8601 duration format (e.g., "PT4M13S" = 4 minutes 13 seconds)
    final regex = RegExp(r'PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?');
    final match = regex.firstMatch(duration);
    
    if (match == null) return 0;
    
    final hours = int.tryParse(match.group(1) ?? '0') ?? 0;
    final minutes = int.tryParse(match.group(2) ?? '0') ?? 0;
    final seconds = int.tryParse(match.group(3) ?? '0') ?? 0;
    
    return (hours * 3600 + minutes * 60 + seconds) * 1000;
  }

  String get formattedDuration {
    final duration = Duration(milliseconds: durationMs);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
