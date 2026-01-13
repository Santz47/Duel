import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  SupabaseClient? _client;
  
  SupabaseClient get client {
    if (_client == null) {
      throw Exception('Supabase not initialized. Call initialize() first.');
    }
    return _client!;
  }

  Future<void> initialize() async {
    await Supabase.initialize(
      url: SupabaseConfig.supabaseUrl,
      anonKey: SupabaseConfig.supabaseAnonKey,
    );
    _client = Supabase.instance.client;
  }

  // Database accessors
  PostgrestQueryBuilder get globalState => client.from('global_state');
  PostgrestQueryBuilder get playlist => client.from('playlist');
  PostgrestQueryBuilder get controlEvents => client.from('control_events');

  // Realtime channel
  RealtimeChannel createChannel(String channelName) {
    return client.channel(channelName);
  }

  // Full state resync (called on reconnect)
  Future<void> resync() async {
    // This will be called by providers to refresh their state
    // after a connection loss
  }
}
