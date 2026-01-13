import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class YouTubeAudioExtractor {
  static final YouTubeAudioExtractor _instance = YouTubeAudioExtractor._internal();
  factory YouTubeAudioExtractor() => _instance;
  YouTubeAudioExtractor._internal();

  final YoutubeExplode _yt = YoutubeExplode();
  final Map<String, _CachedAudioUrl> _cache = {};

  /// Extract audio stream URL from YouTube video
  Future<String> getAudioUrl(String videoId) async {
    try {
      // Check cache first
      if (_cache.containsKey(videoId)) {
        final cached = _cache[videoId]!;
        // Check if cache is still valid (URLs expire after ~6 hours)
        if (DateTime.now().difference(cached.timestamp).inHours < 5) {
          print('Using cached audio URL for $videoId');
          return cached.url;
        } else {
          print('Cache expired for $videoId, re-extracting...');
          _cache.remove(videoId);
        }
      }

      print('Extracting audio URL for video: $videoId');
      
      // Get video manifest
      final manifest = await _yt.videos.streamsClient.getManifest(videoId);
      
      // Reverting to MUXED streams as per specific User Request
      // "give the exoPlayer the video and thats it"
      final muxedStream = manifest.muxed.withHighestBitrate();
      
      if (muxedStream == null) {
        throw Exception('No muxed stream found for video: $videoId');
      }

      final audioUrl = muxedStream.url.toString();
      
      // Cache the URL
      _cache[videoId] = _CachedAudioUrl(
        url: audioUrl,
        timestamp: DateTime.now(),
      );

      print('Successfully extracted MUXED stream URL for $videoId');
      print('Stream bitrate: ${muxedStream.bitrate.kiloBitsPerSecond} kbps');
      
      return audioUrl;
    } catch (e) {
      print('Error extracting audio URL for $videoId: $e');
      
      // Provide helpful error messages
      if (e.toString().contains('Video is unavailable')) {
        throw Exception('This video is unavailable or has been removed');
      } else if (e.toString().contains('Video is age restricted')) {
        throw Exception('This video is age-restricted and cannot be played');
      } else if (e.toString().contains('Video is private')) {
        throw Exception('This video is private');
      } else {
        throw Exception('Failed to load audio: ${e.toString()}');
      }
    }
  }

  /// Clear expired cache entries
  void clearExpiredCache() {
    final now = DateTime.now();
    _cache.removeWhere((key, value) => 
      now.difference(value.timestamp).inHours >= 5
    );
  }

  /// Clear all cache
  void clearCache() {
    _cache.clear();
  }

  /// Dispose resources
  void dispose() {
    _yt.close();
  }
}

class _CachedAudioUrl {
  final String url;
  final DateTime timestamp;

  _CachedAudioUrl({
    required this.url,
    required this.timestamp,
  });
}
