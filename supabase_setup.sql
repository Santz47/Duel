-- Duet Database Schema
-- Run this SQL in your Supabase SQL Editor

-- ============================================
-- 1. CREATE TABLES
-- ============================================

-- Global State Table (Single Row)
CREATE TABLE IF NOT EXISTS global_state (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  current_track_id TEXT,
  is_playing BOOLEAN DEFAULT false,
  position_ms INTEGER DEFAULT 0,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Playlist Table
CREATE TABLE IF NOT EXISTS playlist (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  track_id TEXT NOT NULL,
  title TEXT NOT NULL,
  thumbnail TEXT,
  duration_ms INTEGER DEFAULT 0,
  source TEXT DEFAULT 'youtube',
  position INTEGER NOT NULL,
  added_by TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Control Events Table (Optional - for logging)
CREATE TABLE IF NOT EXISTS control_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  event_type TEXT NOT NULL,
  track_id TEXT,
  user_id TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- ============================================
-- 2. INSERT INITIAL DATA
-- ============================================

-- Insert initial global state row (only if table is empty)
INSERT INTO global_state (id, is_playing, position_ms)
SELECT gen_random_uuid(), false, 0
WHERE NOT EXISTS (SELECT 1 FROM global_state);

-- ============================================
-- 3. ENABLE REALTIME
-- ============================================

-- Enable Realtime for global_state table
ALTER PUBLICATION supabase_realtime ADD TABLE global_state;

-- Enable Realtime for playlist table
ALTER PUBLICATION supabase_realtime ADD TABLE playlist;

-- ============================================
-- 4. ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================

-- Enable RLS on all tables
ALTER TABLE global_state ENABLE ROW LEVEL SECURITY;
ALTER TABLE playlist ENABLE ROW LEVEL SECURITY;
ALTER TABLE control_events ENABLE ROW LEVEL SECURITY;

-- Global State Policies: Anyone can read and update
CREATE POLICY "Anyone can read global_state"
  ON global_state FOR SELECT
  USING (true);

CREATE POLICY "Anyone can update global_state"
  ON global_state FOR UPDATE
  USING (true);

-- Playlist Policies: Anyone can read, insert, update, delete
CREATE POLICY "Anyone can read playlist"
  ON playlist FOR SELECT
  USING (true);

CREATE POLICY "Anyone can insert playlist"
  ON playlist FOR INSERT
  WITH CHECK (true);

CREATE POLICY "Anyone can update playlist"
  ON playlist FOR UPDATE
  USING (true);

CREATE POLICY "Anyone can delete playlist"
  ON playlist FOR DELETE
  USING (true);

-- Control Events Policies: Anyone can insert and read
CREATE POLICY "Anyone can insert control_events"
  ON control_events FOR INSERT
  WITH CHECK (true);

CREATE POLICY "Anyone can read control_events"
  ON control_events FOR SELECT
  USING (true);

-- ============================================
-- 5. INDEXES (Optional - for performance)
-- ============================================

CREATE INDEX IF NOT EXISTS idx_playlist_position ON playlist(position);
CREATE INDEX IF NOT EXISTS idx_playlist_track_id ON playlist(track_id);
CREATE INDEX IF NOT EXISTS idx_control_events_created_at ON control_events(created_at DESC);

-- ============================================
-- SETUP COMPLETE
-- ============================================

-- Verify setup
SELECT 'Setup complete! Tables created:' as status;
SELECT table_name FROM information_schema.tables 
WHERE table_schema = 'public' 
AND table_name IN ('global_state', 'playlist', 'control_events');
