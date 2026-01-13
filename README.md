# 🎵 Duet - Global Sync Music Player

A Flutter-based globally synchronized music player where all users share **one playlist** and **one playback state** in real-time.

## ✨ Features

- 🌍 **Global Synchronization**: All users control the same playlist and playback
- 🎵 **YouTube Integration**: Search and play music from YouTube (compliant with ToS)
- 🔄 **Real-time Updates**: Instant sync via Supabase Realtime
- 📱 **Background Playback**: Continue listening with screen off
- 🎮 **Media Controls**: Notification bar, lock screen, and Bluetooth controls
- 🗑️ **Smart Delete**: Auto-skip or pause when tracks are deleted
- 🌙 **Dark Theme**: Beautiful dark-mode-first design

## 🚀 Quick Start

### Prerequisites

1. **Flutter SDK** (3.10.4 or higher)
2. **Supabase Account** (free tier works)
3. **YouTube Data API v3 Key**

### Setup Instructions

#### 1. Clone and Install Dependencies

```bash
cd duet
flutter pub get
```

#### 2. Configure Supabase

1. Create a new project at [supabase.com](https://supabase.com)
2. Go to **SQL Editor** and run the contents of `supabase_setup.sql`
3. Get your credentials:
   - **Project URL**: Settings → API → Project URL
   - **Anon Key**: Settings → API → Project API keys → anon/public

#### 3. Configure YouTube API

1. Go to [Google Cloud Console](https://console.cloud.google.com)
2. Create a new project
3. Enable **YouTube Data API v3**
4. Create credentials → API Key
5. Copy the API key

#### 4. Update Configuration

Edit `lib/config/supabase_config.dart`:

```dart
class SupabaseConfig {
  static const String supabaseUrl = 'YOUR_SUPABASE_URL';
  static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
  static const String youtubeApiKey = 'YOUR_YOUTUBE_API_KEY';
}
```

#### 5. Run the App

```bash
flutter run
```

## 📱 Usage

1. **Search Music**: Tap the search button (🔍) to find YouTube videos
2. **Add to Playlist**: Tap the + button on search results
3. **Play/Pause**: Use the main play button or notification controls
4. **Skip Tracks**: Use previous/next buttons
5. **Delete Tracks**: Swipe left on playlist items
6. **View Playlist**: Tap the playlist button (🎵)

## 🏗️ Architecture

### Tech Stack

- **Frontend**: Flutter with Riverpod state management
- **Backend**: Supabase (PostgreSQL + Realtime)
- **Audio**: audio_service + just_audio
- **Video**: youtube_player_flutter (compliant playback)

### Key Components

```
lib/
├── config/           # Configuration (Supabase, YouTube API)
├── models/           # Data models (GlobalState, PlaylistTrack, YouTubeVideo)
├── services/         # Services (Supabase, YouTube, AudioHandler)
├── providers/        # Riverpod state providers
├── screens/          # UI screens (Home, Playlist, Search)
├── widgets/          # Reusable widgets (LiveIndicator, PlaybackControls)
└── main.dart         # App entry point
```

### Database Schema

**global_state** (single row)
- `id`: UUID
- `current_track_id`: Currently playing track
- `is_playing`: Play/pause state
- `position_ms`: Playback position
- `updated_at`: Last update timestamp

**playlist**
- `id`: UUID
- `track_id`: YouTube video ID
- `title`, `thumbnail`, `duration_ms`
- `position`: Playlist order
- `added_by`: User identifier
- `created_at`: Timestamp

## 🔧 Important Notes

### YouTube Compliance

This app uses:
- ✅ YouTube Data API v3 for search/metadata
- ✅ YouTube IFrame Player for playback
- ❌ No stream extraction or URL manipulation

**Note**: For production audio-only playback, you'll need to implement proper YouTube audio extraction using compliant methods or use the official YouTube player.

### Current Limitations

1. **Audio Extraction**: The current implementation uses a placeholder for YouTube audio. For production, integrate `youtube_explode_dart` or similar compliant solution.
2. **Authentication**: Currently uses anonymous access. Add user authentication for production.
3. **Rate Limiting**: YouTube API has quotas. Implement caching and rate limiting.

## 🐛 Troubleshooting

### "Supabase not initialized"
- Check your credentials in `lib/config/supabase_config.dart`
- Ensure you ran `supabase_setup.sql` in your Supabase project

### "YouTube API error"
- Verify your API key is correct
- Check API quota in Google Cloud Console
- Ensure YouTube Data API v3 is enabled

### Audio not playing
- Check Android permissions in `AndroidManifest.xml`
- Ensure AudioService is properly configured
- For production, implement proper YouTube audio extraction

## 📄 License

This project is for educational purposes. Ensure compliance with YouTube's Terms of Service when deploying.

## 🤝 Contributing

This is a demonstration project. Feel free to fork and customize for your needs!

---

**Built with ❤️ using Flutter and Supabase**
