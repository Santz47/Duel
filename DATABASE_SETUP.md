# 🗄️ Database Setup Guide

## Quick Setup

### 1. Create New Supabase Project (Optional)

If you want a fresh start:
1. Go to [supabase.com](https://supabase.com)
2. Click "New Project"
3. Choose organization and name your project (e.g., "duet-music")
4. Wait for project to be created (~2 minutes)

### 2. Run Database Schema

1. Open your Supabase project
2. Go to **SQL Editor** (left sidebar)
3. Click **New Query**
4. Copy and paste the contents of [`supabase_setup_v2.sql`](file:///c:/Users/Santz/Desktop/duet/supabase_setup_v2.sql)
5. Click **Run** (or press F5)
6. You should see: ✅ Database setup complete!

### 3. Get Your Credentials

1. Go to **Settings** → **API**
2. Copy these values:
   - **Project URL** (e.g., `https://xxxxx.supabase.co`)
   - **anon/public key** (the long JWT token)

3. Go to Google Cloud Console and get your **YouTube API Key**

### 4. Update App Configuration

Edit [`lib/config/supabase_config.dart`](file:///c:/Users/Santz/Desktop/duet/lib/config/supabase_config.dart):

```dart
class SupabaseConfig {
  static const String supabaseUrl = 'YOUR_PROJECT_URL_HERE';
  static const String supabaseAnonKey = 'YOUR_ANON_KEY_HERE';
  static const String youtubeApiKey = 'YOUR_YOUTUBE_API_KEY_HERE';
}
```

### 5. Run the App

```bash
flutter run
```

---

## Database Schema

### Tables

#### `global_state` (Single Row)
Stores the current playback state shared by all users.

| Column | Type | Description |
|--------|------|-------------|
| `id` | UUID | Primary key |
| `current_track_id` | TEXT | Currently playing YouTube video ID |
| `is_playing` | BOOLEAN | Play/pause state |
| `position_ms` | INTEGER | Current playback position |
| `updated_at` | TIMESTAMP | Last update time |

#### `playlist`
Stores all tracks in the shared playlist.

| Column | Type | Description |
|--------|------|-------------|
| `id` | UUID | Primary key |
| `track_id` | TEXT | YouTube video ID |
| `title` | TEXT | Video title |
| `thumbnail` | TEXT | Thumbnail URL |
| `duration_ms` | INTEGER | Duration in milliseconds |
| `source` | TEXT | Source platform (default: 'youtube') |
| `position` | INTEGER | Order in playlist |
| `added_by` | TEXT | User identifier (default: 'anonymous') |
| `created_at` | TIMESTAMP | When track was added |

#### `control_events` (Optional)
Logs user actions for debugging and analytics.

| Column | Type | Description |
|--------|------|-------------|
| `id` | UUID | Primary key |
| `event_type` | TEXT | Action type ('play', 'pause', 'skip', etc.) |
| `track_id` | TEXT | Related track ID |
| `user_id` | TEXT | User identifier |
| `metadata` | JSONB | Additional event data |
| `created_at` | TIMESTAMP | When event occurred |

---

## Features Enabled

✅ **No Authentication** - Anyone can use the app  
✅ **Global Playlist** - All users share one playlist  
✅ **Real-time Sync** - Play/pause/skip syncs instantly  
✅ **YouTube Search** - Search and add videos  
✅ **Background Playback** - Music continues when app is minimized  

---

## Troubleshooting

### "Supabase not initialized"
- Check your credentials in `lib/config/supabase_config.dart`
- Make sure you ran the SQL setup script

### "No data in global_state"
- The SQL script should auto-insert a row
- Manually run: `INSERT INTO global_state (is_playing) VALUES (false);`

### "Realtime not working"
- Verify realtime is enabled: Go to Database → Replication
- Check that `global_state` and `playlist` are listed
- If not, run: `ALTER PUBLICATION supabase_realtime ADD TABLE global_state;`

### "Permission denied"
- Check RLS policies are created
- Verify policies allow public access (no auth required)

---

## Verify Setup

Run these queries in SQL Editor to verify everything is working:

```sql
-- Check tables exist
SELECT table_name FROM information_schema.tables 
WHERE table_schema = 'public' 
AND table_name IN ('global_state', 'playlist', 'control_events');

-- Check global_state has initial row
SELECT * FROM global_state;

-- Check realtime is enabled
SELECT * FROM pg_publication_tables 
WHERE pubname = 'supabase_realtime';
```

---

## Migration from Old Database

If you have existing data you want to keep:

1. **Export old data:**
   ```sql
   -- Export playlist
   SELECT * FROM playlist ORDER BY position;
   ```

2. **Run new schema** (drops old tables)

3. **Import data:**
   ```sql
   -- Import playlist (adjust values as needed)
   INSERT INTO playlist (track_id, title, thumbnail, duration_ms, position)
   VALUES ('video_id', 'Song Title', 'thumbnail_url', 180000, 1);
   ```

---

## Need Help?

- Check [Supabase Docs](https://supabase.com/docs)
- Verify your API keys are correct
- Check browser console for errors
- Look at Flutter console logs
