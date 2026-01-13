import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/playlist_track.dart';
import '../providers/global_state_provider.dart';
import '../providers/playlist_provider.dart';
import '../services/supabase_service.dart';
import 'youtube_audio_extractor.dart';

class DuetAudioHandler extends BaseAudioHandler {
  final AudioPlayer _player = AudioPlayer();
  final ProviderContainer _container;
  final YouTubeAudioExtractor _audioExtractor = YouTubeAudioExtractor();
  
  String? _currentTrackId;
  bool _isUpdatingFromSupabase = false;
  int _loadRequestId = 0; // To track and cancel stale requests

  DuetAudioHandler(this._container) {
    _init();
  }

  void _init() async {
    // Listen to player state changes
    _player.playbackEventStream.listen((event) {
      _broadcastState();
    });

    // Listen to player completion
    _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _handleTrackCompletion();
      }
    });

    // FIRST: Subscribe to Supabase realtime updates immediately
    print('🎧 Setting up DIRECT INDEPENDENT Supabase listener for audio handler...');
    
    // Create a standalone client that ignores Flutter app lifecycle
    // This ensures the connection stays open even when the app is in the background
    final supabaseClient = SupabaseClient(
      SupabaseConfig.supabaseUrl, 
      SupabaseConfig.supabaseAnonKey,
    );
    
    final channel = supabaseClient.channel('audio_handler_sync');
    
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'global_state',
          callback: (payload) {
            print('🎧 Audio handler received database update!');
            print('   Payload: ${payload.newRecord}');
            
            final isPlaying = payload.newRecord['is_playing'] as bool? ?? false;
            final trackId = payload.newRecord['current_track_id'] as String?;
            
            print('🔔 Database state: isPlaying=$isPlaying, trackId=$trackId');
            print('   Current player state: playing=${_player.playing}');
            
            // Sync play/pause state
            if (isPlaying && !_player.playing) {
              print('▶️ Database says PLAY - starting playback');
              _player.play();
            } else if (!isPlaying && _player.playing) {
              print('⏸️ Database says PAUSE - stopping playback');
              _player.pause();
            } else {
              print('⏭️ No action needed - states already match');
            }
            
            // Sync track changes
            if (trackId != null && trackId != _currentTrackId) {
              print('🎵 Database says play track: $trackId');
              _loadTrack(trackId);
            }
          },
        )
        .subscribe();
    
    print('✅ Direct INDEPENDENT Supabase listener active for audio handler');

    // THEN: Load the current track from database (using the same independent client)
    print('🎵 Loading current track from database...');
    try {
      final response = await supabaseClient.from('global_state')
          .select()
          .limit(1)
          .single();
      
      final currentTrackId = response['current_track_id'] as String?;
      final isPlaying = response['is_playing'] as bool? ?? false;
      
      if (currentTrackId != null) {
        print('✅ Found current track: $currentTrackId, isPlaying: $isPlaying');
        await _loadTrack(currentTrackId);
        
        // Sync play state
        if (isPlaying) {
          print('▶️ Auto-playing current track');
          _player.play();
        }
      } else {
        print('ℹ️ No current track in database');
      }
    } catch (e) {
      print('❌ Error loading current track: $e');
    }
  }

  // _syncFromSupabase REMOVED

  Future<void> _loadTrack(String trackId) async {
    _loadRequestId++;
    final requestId = _loadRequestId;

    print('🎵 [Req #$requestId] Request to load track: $trackId');

    try {
      // 1. Immediate invalidation of previous state
      _currentTrackId = trackId;
      
      // Stop current playback immediately to prevent overlap
      // FORCE STOP intentionally to satisfy "stopped completely... and refresh" request
      print('🛑 [Req #$requestId] Force stopping playback...');
      await _player.stop();
      await _player.seek(Duration.zero);

      // CHECK CANCELLATION
      if (requestId != _loadRequestId) {
        print('🚫 [Req #$requestId] Cancelled (newer request exists)');
        return;
      }

      // 2. Find track in playlist
      final playlist = _container.read(playlistProvider);
      
      PlaylistTrack? track;
      int retries = 0;
      const maxRetries = 5;
      
      while (track == null && retries < maxRetries) {
        // CHECK CANCELLATION BEFORE ASYNC
        if (requestId != _loadRequestId) return;

        try {
          final currentPlaylist = _container.read(playlistProvider);
          if (currentPlaylist.isNotEmpty) {
             track = currentPlaylist.firstWhere(
              (t) => t.trackId == trackId,
              orElse: () => throw Exception('Track not found in current list'),
            );
          }
        } catch (_) {
          // ignore, will retry
        }

        if (track == null) {
          print('⏳ [Req #$requestId] Waiting for playlist... (${retries + 1}/$maxRetries)');
          await Future.delayed(Duration(milliseconds: 500 * (retries + 1)));
          retries++;
        }
      }

      // CHECK CANCELLATION
      if (requestId != _loadRequestId) {
         print('🚫 [Req #$requestId] Cancelled after playlist wait');
         return;
      }
      
      if (track == null) {
        print('❌ [Req #$requestId] Track not found: $trackId');
        return; 
      }

      // 3. Extract Audio
      print('📡 [Req #$requestId] Fetching stream for: ${track.title}');
      
      // Update notification immediately while loading
      mediaItem.add(MediaItem(
        id: track.trackId,
        title: track.title,
        artist: 'Loading...',
        artUri: track.thumbnail != null ? Uri.parse(track.thumbnail!) : null,
        duration: Duration(milliseconds: track.durationMs),
      ));

      final audioUrl = await _audioExtractor.getAudioUrl(track.trackId);
      
      // Final CANCELLATION CHECK before playing
      if (requestId != _loadRequestId) {
         print('🚫 [Req #$requestId] Cancelled after extraction');
         return;
      }

      print('🔗 [Req #$requestId] Setting URL and playing for ${track.title}');
      
      // Load and Play
      await _player.setUrl(audioUrl);
      
      // Update full metadata
      mediaItem.add(MediaItem(
        id: track.trackId,
        title: track.title,
        artist: 'YouTube',
        artUri: track.thumbnail != null ? Uri.parse(track.thumbnail!) : null,
        duration: Duration(milliseconds: track.durationMs),
      ));

      // Auto-play locally after load
      print('▶️ [Req #$requestId] Auto-playing...');
      await _player.play();
      
    } catch (e) {
       print('❌ [Req #$requestId] Error loading track: $e');
       if (requestId == _loadRequestId) {
          mediaItem.add(MediaItem(
            id: trackId,
            title: 'Error loading track',
            artUri: null,
            duration: Duration.zero,
          ));
       }
    }
  }

  Future<void> _handleTrackCompletion() async {
    // Auto-skip to next track
    final playlist = _container.read(playlistProvider);
    if (playlist.isEmpty) return;

    final currentIndex = playlist.indexWhere((t) => t.trackId == _currentTrackId);
    if (currentIndex == -1 || currentIndex >= playlist.length - 1) {
      // Last track - pause
      await pause();
    } else {
      // Skip to next locally
      final nextTrack = playlist[currentIndex + 1];
      await _loadTrack(nextTrack.trackId);
    }
  }

  void _broadcastState() {
     // Broadcast local player state to system controls (Android/iOS)
     // ... (Existing implementation is fine as it uses _player.playing)
    playbackState.add(playbackState.value.copyWith(
      controls: [
        MediaControl.skipToPrevious,
        if (_player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState]!,
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
    ));
  }

  @override
  Future<void> play() async {
    print('🎮 Play button pressed - syncing to all users');
    
    // 1. Update local player immediately for instant feedback
    _player.play();
    
    // 2. Sync to database so other users get the update
    try {
      await _container.read(globalStateProvider.notifier).play();
      print('✅ Play state synced to database');
    } catch (e) {
      print('❌ Failed to sync play state: $e');
    }
  }

  @override
  Future<void> pause() async {
    print('🎮 Pause button pressed - syncing to all users');
    
    // 1. Update local player immediately for instant feedback
    _player.pause();
    
    // 2. Sync to database so other users get the update
    try {
      await _container.read(globalStateProvider.notifier).pause();
      print('✅ Pause state synced to database');
    } catch (e) {
      print('❌ Failed to sync pause state: $e');
    }
  }

  @override
  Future<void> seek(Duration position) async {
    await _player.seek(position);
  }

  @override
  Future<void> skipToNext() async {
    print('⏭️ Skip to next pressed - syncing to all users');
    final playlist = _container.read(playlistProvider);
    if (playlist.isEmpty) {
      print('❌ Playlist is empty');
      return;
    }

    final currentIndex = playlist.indexWhere((t) => t.trackId == _currentTrackId);
    if (currentIndex == -1 || currentIndex >= playlist.length - 1) {
      print('❌ No next track available');
      return;
    }

    final nextTrack = playlist[currentIndex + 1];
    print('⏭️ Skipping to: ${nextTrack.title}');
    
    // Load track and sync to database
    await _loadTrack(nextTrack.trackId);
    try {
      await _container.read(globalStateProvider.notifier).setCurrentTrack(nextTrack.trackId);
      print('✅ Track change synced to database');
    } catch (e) {
      print('❌ Failed to sync track change: $e');
    }
  }

  @override
  Future<void> skipToPrevious() async {
    print('⏮️ Skip to previous pressed - syncing to all users');
    final playlist = _container.read(playlistProvider);
    if (playlist.isEmpty) {
      print('❌ Playlist is empty');
      return;
    }

    final currentIndex = playlist.indexWhere((t) => t.trackId == _currentTrackId);
    if (currentIndex <= 0) {
      print('❌ No previous track available');
      return;
    }

    final previousTrack = playlist[currentIndex - 1];
    print('⏮️ Skipping to: ${previousTrack.title}');
    
    // Load track and sync to database
    await _loadTrack(previousTrack.trackId);
    try {
      await _container.read(globalStateProvider.notifier).setCurrentTrack(previousTrack.trackId);
      print('✅ Track change synced to database');
    } catch (e) {
      print('❌ Failed to sync track change: $e');
    }
  }

  @override
  Future<void> playFromMediaId(String mediaId, [Map<String, dynamic>? extras]) async {
    print('🎮 Play from Media ID: $mediaId');
    await _loadTrack(mediaId);
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    // Required if using queue index
    final playlist = _container.read(playlistProvider);
    if (index >= 0 && index < playlist.length) {
      await _loadTrack(playlist[index].trackId);
    }
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }
}
