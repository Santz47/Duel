-- ============================================
-- DUET - Global Sync Music Player Database
-- Version 2.0 - Optimized Schema
-- ============================================
-- 
-- Features:
-- - No authentication required
-- - Single global playlist shared by all users
-- - Real-time playback sync (play/pause/skip/back)
-- - YouTube video search and playback
-- 
-- Run this SQL in your Supabase SQL Editor
-- ============================================

-- ============================================
-- 1. DROP EXISTING TABLES (Clean Start)
-- ============================================

DROP TABLE IF EXISTS control_events CASCADE;
DROP TABLE IF EXISTS playlist CASCADE;
DROP TABLE IF EXISTS global_state CASCADE;

-- ============================================
-- 2. CREATE TABLES
-- ============================================

-- Global Playback State (Single Row)
-- Stores the current playback state shared by all users
CREATE TABLE global_state (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  current_track_id TEXT,                          -- Currently playing YouTube video ID
  is_playing BOOLEAN DEFAULT false,               -- Play/pause state
  position_ms INTEGER DEFAULT 0,                  -- Current playback position
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Global Playlist
-- Stores all tracks in the shared playlist
CREATE TABLE playlist (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  track_id TEXT NOT NULL,                         -- YouTube video ID
  title TEXT NOT NULL,                            -- Video title
  thumbnail TEXT,                                 -- Thumbnail URL
  duration_ms INTEGER DEFAULT 0,                  -- Duration in milliseconds
  source TEXT DEFAULT 'youtube',                  -- Source platform
  position INTEGER NOT NULL,                      -- Order in playlist
  added_by TEXT DEFAULT 'anonymous',              -- User identifier (optional)
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Control Events (Optional - for analytics/debugging)
-- Logs user actions for debugging and analytics
CREATE TABLE control_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  event_type TEXT NOT NULL,                       -- 'play', 'pause', 'skip', 'add', 'delete'
  track_id TEXT,                                  -- Related track ID
  user_id TEXT DEFAULT 'anonymous',               -- User identifier
  metadata JSONB,                                 -- Additional event data
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- ============================================
-- 3. INSERT INITIAL DATA
-- ============================================

-- Insert initial global state row
INSERT INTO global_state (id, is_playing, position_ms, current_track_id)
VALUES (gen_random_uuid(), false, 0, null);

-- ============================================
-- 4. CREATE INDEXES (Performance Optimization)
-- ============================================

CREATE INDEX idx_playlist_position ON playlist(position);
CREATE INDEX idx_playlist_track_id ON playlist(track_id);
CREATE INDEX idx_playlist_created_at ON playlist(created_at DESC);
CREATE INDEX idx_control_events_created_at ON control_events(created_at DESC);
CREATE INDEX idx_control_events_type ON control_events(event_type);

-- ============================================
-- 5. ENABLE ROW LEVEL SECURITY (RLS)
-- ============================================

ALTER TABLE global_state ENABLE ROW LEVEL SECURITY;
ALTER TABLE playlist ENABLE ROW LEVEL SECURITY;
ALTER TABLE control_events ENABLE ROW LEVEL SECURITY;

-- ============================================
-- 6. CREATE RLS POLICIES (Public Access)
-- ============================================

-- Global State Policies: Anyone can read and update
CREATE POLICY "public_read_global_state"
  ON global_state FOR SELECT
  USING (true);

CREATE POLICY "public_update_global_state"
  ON global_state FOR UPDATE
  USING (true);

-- Playlist Policies: Anyone can read, insert, update, delete
CREATE POLICY "public_read_playlist"
  ON playlist FOR SELECT
  USING (true);

CREATE POLICY "public_insert_playlist"
  ON playlist FOR INSERT
  WITH CHECK (true);

CREATE POLICY "public_update_playlist"
  ON playlist FOR UPDATE
  USING (true);

CREATE POLICY "public_delete_playlist"
  ON playlist FOR DELETE
  USING (true);

-- Control Events Policies: Anyone can insert and read
CREATE POLICY "public_insert_control_events"
  ON control_events FOR INSERT
  WITH CHECK (true);

CREATE POLICY "public_read_control_events"
  ON control_events FOR SELECT
  USING (true);

-- ============================================
-- 7. ENABLE REALTIME (Critical for Sync)
-- ============================================

-- Enable Realtime for global_state table
ALTER PUBLICATION supabase_realtime ADD TABLE global_state;

-- Enable Realtime for playlist table
ALTER PUBLICATION supabase_realtime ADD TABLE playlist;

-- Enable Realtime for control_events table (optional)
ALTER PUBLICATION supabase_realtime ADD TABLE control_events;

-- ============================================
-- 8. VERIFICATION QUERIES
-- ============================================

-- Verify tables were created
SELECT 
  table_name,
  (SELECT COUNT(*) FROM information_schema.columns WHERE table_name = t.table_name) as column_count
FROM information_schema.tables t
WHERE table_schema = 'public' 
  AND table_name IN ('global_state', 'playlist', 'control_events')
ORDER BY table_name;

-- Verify global_state has initial row
SELECT 
  id, 
  current_track_id, 
  is_playing, 
  position_ms, 
  updated_at 
FROM global_state;

-- Verify RLS policies
SELECT 
  schemaname,
  tablename,
  policyname,
  cmd
FROM pg_policies
WHERE tablename IN ('global_state', 'playlist', 'control_events')
ORDER BY tablename, policyname;

-- ============================================
-- SETUP COMPLETE! 🎉
-- ============================================

SELECT '✅ Database setup complete!' as status,
       'Tables created: global_state, playlist, control_events' as tables,
       'Realtime enabled for all tables' as realtime,
       'Public access enabled (no auth required)' as security;
