import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/supabase_config.dart';
import '../models/youtube_video.dart';

class YouTubeService {
  static final YouTubeService _instance = YouTubeService._internal();
  factory YouTubeService() => _instance;
  YouTubeService._internal();

  final String _baseUrl = 'https://www.googleapis.com/youtube/v3';

  /// Search for YouTube videos
  Future<List<YouTubeVideo>> searchVideos(String query, {int maxResults = 10}) async {
    try {
      final searchUrl = Uri.parse('$_baseUrl/search').replace(queryParameters: {
        'part': 'snippet',
        'q': query,
        'type': 'video',
        'maxResults': maxResults.toString(),
        'key': SupabaseConfig.youtubeApiKey,
      });

      final searchResponse = await http.get(searchUrl);
      
      if (searchResponse.statusCode != 200) {
        throw Exception('Failed to search videos: ${searchResponse.statusCode}');
      }

      final searchData = json.decode(searchResponse.body);
      final items = searchData['items'] as List;
      
      if (items.isEmpty) return [];

      // Get video IDs to fetch details
      final videoIds = items.map((item) => item['id']['videoId'] as String).join(',');
      
      // Fetch video details to get duration
      final videos = await getVideoDetails(videoIds);
      
      return videos;
    } catch (e) {
      print('Error searching videos: $e');
      rethrow;
    }
  }

  /// Get video details including duration
  Future<List<YouTubeVideo>> getVideoDetails(String videoIds) async {
    try {
      final detailsUrl = Uri.parse('$_baseUrl/videos').replace(queryParameters: {
        'part': 'snippet,contentDetails',
        'id': videoIds,
        'key': SupabaseConfig.youtubeApiKey,
      });

      final detailsResponse = await http.get(detailsUrl);
      
      if (detailsResponse.statusCode != 200) {
        throw Exception('Failed to get video details: ${detailsResponse.statusCode}');
      }

      final detailsData = json.decode(detailsResponse.body);
      final items = detailsData['items'] as List;

      return items.map((item) => YouTubeVideo.fromJson(item)).toList();
    } catch (e) {
      print('Error getting video details: $e');
      rethrow;
    }
  }
}
