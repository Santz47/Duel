import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/playlist_track.dart';
import '../services/supabase_service.dart';
import 'global_state_provider.dart';

class PlaylistNotifier extends StateNotifier<List<PlaylistTrack>> {
  final SupabaseService _supabaseService;
  final Ref _ref;
  RealtimeChannel? _channel;

  PlaylistNotifier(this._supabaseService, this._ref) : super([]) {
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      // Fetch initial playlist
      await _fetchPlaylist();

      // Subscribe to realtime updates
      _channel = _supabaseService.createChannel('playlist_channel');
      
      _channel!
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'playlist',
            callback: (payload) {
              final track = PlaylistTrack.fromJson(payload.newRecord);
              state = [...state, track]..sort((a, b) => a.position.compareTo(b.position));
            },
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'playlist',
            callback: (payload) {
              final updatedTrack = PlaylistTrack.fromJson(payload.newRecord);
              state = [
                for (final track in state)
                  if (track.id == updatedTrack.id) updatedTrack else track
              ]..sort((a, b) => a.position.compareTo(b.position));
            },
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.delete,
            schema: 'public',
            table: 'playlist',
            callback: (payload) async {
              final deletedId = payload.oldRecord['id'] as String;
              final deletedTrackId = payload.oldRecord['track_id'] as String?;
              
              state = state.where((track) => track.id != deletedId).toList();
              
              // Handle edge cases
              await _handleDeleteEdgeCases(deletedTrackId);
            },
          )
          .subscribe();
    } catch (e) {
      print('Error initializing playlist: $e');
    }
  }

  Future<void> _fetchPlaylist() async {
    try {
      final response = await _supabaseService.playlist
          .select()
          .order('position', ascending: true);
      
      state = (response as List)
          .map((json) => PlaylistTrack.fromJson(json))
          .toList();
    } catch (e) {
      print('Error fetching playlist: $e');
    }
  }

  Future<void> _handleDeleteEdgeCases(String? deletedTrackId) async {
    final globalState = _ref.read(globalStateProvider);
    
    if (globalState == null) return;

    // If deleted track was currently playing
    if (globalState.currentTrackId == deletedTrackId) {
      if (state.isEmpty) {
        // Last track deleted - pause playback
        await _ref.read(globalStateProvider.notifier).updatePlaybackState(
          isPlaying: false,
          clearCurrentTrackId: true,
        );
      } else {
        // Auto-skip to next track
        final nextTrack = state.first;
        await _ref.read(globalStateProvider.notifier).setCurrentTrack(nextTrack.trackId);
      }
    }
  }

  Future<void> addTrack({
    required String trackId,
    required String title,
    String? thumbnail,
    required int durationMs,
    String? addedBy,
  }) async {
    try {
      final newPosition = state.isEmpty ? 0 : state.map((t) => t.position).reduce((a, b) => a > b ? a : b) + 1;
      
      await _supabaseService.playlist.insert({
        'id': const Uuid().v4(),
        'track_id': trackId,
        'title': title,
        'thumbnail': thumbnail,
        'duration_ms': durationMs,
        'source': 'youtube',
        'position': newPosition,
        'added_by': addedBy,
        'created_at': DateTime.now().toIso8601String(),
      });

      // Realtime will handle state update
    } catch (e) {
      print('Error adding track: $e');
      rethrow;
    }
  }

  Future<void> deleteTrack(String trackId) async {
    try {
      await _supabaseService.playlist.delete().eq('id', trackId);
      // Realtime will handle state update and edge cases
    } catch (e) {
      print('Error deleting track: $e');
      rethrow;
    }
  }

  Future<void> reorderTrack(String trackId, int newPosition) async {
    try {
      await _supabaseService.playlist
          .update({'position': newPosition})
          .eq('id', trackId);
      // Realtime will handle state update
    } catch (e) {
      print('Error reordering track: $e');
      rethrow;
    }
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }
}

final playlistProvider = StateNotifierProvider<PlaylistNotifier, List<PlaylistTrack>>((ref) {
  return PlaylistNotifier(SupabaseService(), ref);
});
