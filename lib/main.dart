import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:audio_service/audio_service.dart';
import 'services/supabase_service.dart';
import 'services/audio_handler.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  try {
    await SupabaseService().initialize();
    print('✅ Supabase initialized successfully');
  } catch (e) {
    print('❌ Failed to initialize Supabase: $e');
    print('Please update your credentials in lib/config/supabase_config.dart');
  }

  runApp(const ProviderScope(child: DuetApp()));
}

class DuetApp extends ConsumerStatefulWidget {
  const DuetApp({super.key});

  @override
  ConsumerState<DuetApp> createState() => _DuetAppState();
}

class _DuetAppState extends ConsumerState<DuetApp> {
  AudioHandler? _audioHandler;
  late ProviderContainer _providerContainer;
  bool _initializationFailed = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    // Create a provider container for the audio handler
    _providerContainer = ProviderContainer();
    _initAudioService();
  }

  @override
  void dispose() {
    _providerContainer.dispose();
    super.dispose();
  }

  Future<void> _initAudioService() async {
    try {
      // Add timeout to prevent infinite loading
      _audioHandler = await AudioService.init(
        builder: () => DuetAudioHandler(_providerContainer),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.duet.audio',
          androidNotificationChannelName: 'Duet Playback',
          androidNotificationOngoing: true,
          androidNotificationIcon: 'mipmap/ic_launcher',
          androidShowNotificationBadge: true,
        ),
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('AudioService initialization timed out');
        },
      );
      
      if (mounted) {
        setState(() {});
      }
      print('✅ AudioService initialized successfully');
    } catch (e) {
      print('❌ Failed to initialize AudioService: $e');
      if (mounted) {
        setState(() {
          _initializationFailed = true;
          _errorMessage = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Duet',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: Colors.red[700],
        scaffoldBackgroundColor: Colors.black,
        colorScheme: ColorScheme.dark(
          primary: Colors.red[700]!,
          secondary: Colors.red[400]!,
          surface: Colors.grey[900]!,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.grey[900],
          elevation: 0,
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: Colors.red[700],
        ),
        useMaterial3: true,
      ),
      home: _audioHandler != null
          ? HomeScreen(audioHandler: _audioHandler!)
          : _initializationFailed
              ? Scaffold(
                  backgroundColor: Colors.black,
                  body: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 80,
                            color: Colors.red[700],
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Configuration Required',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Please configure your credentials:',
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.grey[900],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '1. Open lib/config/supabase_config.dart',
                                  style: TextStyle(
                                    color: Colors.grey[300],
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '2. Add your Supabase URL and Anon Key',
                                  style: TextStyle(
                                    color: Colors.grey[300],
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '3. Add your YouTube API Key',
                                  style: TextStyle(
                                    color: Colors.grey[300],
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '4. Run supabase_setup.sql in Supabase',
                                  style: TextStyle(
                                    color: Colors.grey[300],
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _initializationFailed = false;
                                _audioHandler = null;
                              });
                              _initAudioService();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red[700],
                              padding: const EdgeInsets.symmetric(
                                horizontal: 32,
                                vertical: 16,
                              ),
                            ),
                            child: const Text(
                              'Retry',
                              style: TextStyle(fontSize: 16),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : const Scaffold(
                  backgroundColor: Colors.black,
                  body: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: Colors.red),
                        SizedBox(height: 20),
                        Text(
                          'Initializing Duet...',
                          style: TextStyle(color: Colors.white, fontSize: 18),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
