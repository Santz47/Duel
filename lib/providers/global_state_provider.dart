import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/global_state.dart';
import '../services/supabase_service.dart';

class GlobalStateNotifier extends StateNotifier<GlobalState?> {
  final SupabaseService _supabaseService;
  RealtimeChannel? _channel;
  String? _lastUpdateId; // Prevent self-update loops

  GlobalStateNotifier(this._supabaseService) : super(null) {
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      // Fetch initial state
      final response = await _supabaseService.globalState
          .select()
          .limit(1)
          .single();
      
      state = GlobalState.fromJson(response);

      // Subscribe to realtime updates
      _channel = _supabaseService.createChannel('global_state_channel');
      
      print('🔔 Setting up realtime subscription for global_state...');
      
      _channel!
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'global_state',
            callback: (payload) {
              print('🌍 Realtime update received from database!');
              print('   Payload: ${payload.newRecord}');
              
              final newState = GlobalState.fromJson(payload.newRecord);
              
              // Prevent self-update loops
              if (_lastUpdateId != newState.updatedAt.toIso8601String()) {
                print('✅ Applying remote state change: isPlaying=${newState.isPlaying}, trackId=${newState.currentTrackId}');
                state = newState;
              } else {
                print('⏭️ Skipping self-update (same timestamp)');
              }
            },
          )
          .subscribe();
      
      print('✅ Realtime subscription active for global_state');
    } catch (e) {
      print('❌ Error initializing global state: $e');
    }
  }

  Future<void> updatePlaybackState({
    String? currentTrackId,
    bool? isPlaying,
    int? positionMs,
    bool clearCurrentTrackId = false,
  }) async {
    if (state == null) return;

    try {
      final now = DateTime.now();
      _lastUpdateId = now.toIso8601String();

      final updates = <String, dynamic>{
        'updated_at': now.toIso8601String(),
      };

      if (clearCurrentTrackId) {
        updates['current_track_id'] = null;
      } else if (currentTrackId != null) {
        updates['current_track_id'] = currentTrackId;
      }

      if (isPlaying != null) {
        updates['is_playing'] = isPlaying;
      }

      if (positionMs != null) {
        updates['position_ms'] = positionMs;
      }

      print('📤 Updating database with: $updates');

      // Optimistic update: Update local state immediately before network call
      state = state!.copyWith(
        currentTrackId: currentTrackId,
        isPlaying: isPlaying,
        positionMs: positionMs,
        updatedAt: now,
        clearCurrentTrackId: clearCurrentTrackId,
      );

      await _supabaseService.globalState
          .update(updates)
          .eq('id', state!.id);
      
      print('✅ Database updated successfully');
    } catch (e) {
      print('❌ Error updating playback state: $e');
    }
  }

  Future<void> play() async {
    await updatePlaybackState(isPlaying: true);
  }

  Future<void> pause() async {
    await updatePlaybackState(isPlaying: false);
  }

  Future<void> seek(int positionMs) async {
    await updatePlaybackState(positionMs: positionMs);
  }

  Future<void> setCurrentTrack(String trackId) async {
    await updatePlaybackState(
      currentTrackId: trackId,
      positionMs: 0,
      isPlaying: true,
    );
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }
}

final globalStateProvider = StateNotifierProvider<GlobalStateNotifier, GlobalState?>((ref) {
  return GlobalStateNotifier(SupabaseService());
});
