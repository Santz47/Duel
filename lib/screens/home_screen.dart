import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/playlist_track.dart';
import '../providers/global_state_provider.dart';
import '../providers/playlist_provider.dart';
import '../widgets/live_indicator.dart';
import '../widgets/playback_controls.dart';
import 'playlist_screen.dart';
import 'search_screen.dart';

class HomeScreen extends ConsumerWidget {
  final AudioHandler audioHandler;

  const HomeScreen({
    super.key,
    required this.audioHandler,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final globalState = ref.watch(globalStateProvider);
    final playlist = ref.watch(playlistProvider);

    // Watch local audio handler state
    return StreamBuilder<MediaItem?>(
      stream: audioHandler.mediaItem,
      builder: (context, snapshot) {
        final mediaItem = snapshot.data;
        
        // Find current track details from playlist if available, or use mediaItem
        PlaylistTrack? currentTrack;
        if (mediaItem != null && playlist.isNotEmpty) {
           try {
             currentTrack = playlist.firstWhere((t) => t.trackId == mediaItem.id);
           } catch (_) {
             // Fallback to media item data if not in playlist
             currentTrack = PlaylistTrack(
               id: 'temp', 
               trackId: mediaItem.id, 
               title: mediaItem.title, 
               thumbnail: mediaItem.artUri?.toString(), 
               durationMs: mediaItem.duration?.inMilliseconds ?? 0, 
                position: 0, 
                addedBy: 'system',
                createdAt: DateTime.now(),
              );
            }
        }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Header with LIVE indicator
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'DUET',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      foreground: Paint()
                        ..shader = LinearGradient(
                          colors: [Colors.red[400]!, Colors.red[700]!],
                        ).createShader(const Rect.fromLTWH(0, 0, 200, 70)),
                    ),
                  ),
                  const LiveIndicator(isConnected: true),
                ],
              ),
            ),

            // Current track display
            Expanded(
              child: Center(
                child: currentTrack != null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Album art
                          Container(
                            width: 280,
                            height: 280,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.red.withOpacity(0.3),
                                  blurRadius: 30,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: currentTrack.thumbnail != null
                                  ? CachedNetworkImage(
                                      imageUrl: currentTrack.thumbnail!,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) => Container(
                                        color: Colors.grey[900],
                                        child: const Center(
                                          child: CircularProgressIndicator(
                                            color: Colors.red,
                                          ),
                                        ),
                                      ),
                                      errorWidget: (context, url, error) =>
                                          Container(
                                        color: Colors.grey[900],
                                        child: const Icon(
                                          Icons.music_note,
                                          size: 80,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    )
                                  : Container(
                                      color: Colors.grey[900],
                                      child: const Icon(
                                        Icons.music_note,
                                        size: 80,
                                        color: Colors.grey,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 40),
                          // Track title
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              currentTrack.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'YouTube',
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 16,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.music_note,
                            size: 100,
                            color: Colors.grey[800],
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'No track playing',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Add music to get started',
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            // Playback controls
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: PlaybackControls(audioHandler: audioHandler),
            ),
          ],
        ),
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'search',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SearchScreen()),
              );
            },
            backgroundColor: Colors.red[700],
            child: const Icon(Icons.search),
          ),
          const SizedBox(height: 16),
          FloatingActionButton(
            heroTag: 'playlist',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PlaylistScreen(audioHandler: audioHandler),
                ),
              );
            },
            backgroundColor: Colors.red[700],
            child: const Icon(Icons.queue_music),
          ),
        ],
      ),
    ); // Scaffold
      }, // builder
    ); // StreamBuilder
  }
}
