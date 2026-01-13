# 🐛 Sync Not Working - Debug Guide

## ⚠️ CRITICAL: You Need to RESTART the App

**The code changes we made will NOT work with hot reload!**

### Stop All Running Instances

1. **Stop all `flutter run` processes:**
   - Press `q` in each terminal running flutter
   - Or close the terminals
   - Or press Ctrl+C in each terminal

2. **Verify they're stopped:**
   ```bash
   # All flutter processes should be gone
   ```

### Full Restart Required

```bash
# Clean build (recommended)
flutter clean
flutter pub get
flutter run
```

**Why?** The audio handler changes require a full app restart because:
- Audio service initialization happens at startup
- Provider listeners are set up during init
- Hot reload doesn't re-initialize services

---

## 🔍 Debug Checklist

### 1. Check Console Logs

After restarting, look for these messages when you click play/pause:

**✅ GOOD - Sync is working:**
```
🎮 Play button pressed - syncing to all users
✅ Play state synced to database
```

**❌ BAD - Old code still running:**
```
🎮 Play button pressed (Local)
```

### 2. Check Database Updates

1. Open Supabase Dashboard
2. Go to **Table Editor** → `global_state`
3. Click play in the app
4. **Expected:** `is_playing` should change to `true` immediately
5. Click pause
6. **Expected:** `is_playing` should change to `false`

### 3. Check Realtime Connection

Look for this log on app startup:
```
✅ Supabase initialized successfully
```

If you see errors, check your credentials in `lib/config/supabase_config.dart`

---

## 🎵 Why is `current_track_id` null?

**This is normal if you haven't added any songs yet!**

### To Fix:
1. Click the search button (🔍)
2. Search for a song (e.g., "lofi music")
3. Click the + button to add to playlist
4. Click on the song to play it
5. **Now check database:** `current_track_id` should have a YouTube video ID

---

## 🔄 Testing Sync Between Devices

### Setup
1. **Device 1:** Stop the app completely
2. **Device 2:** Stop the app completely
3. **Both:** Restart with `flutter run`
4. **Both:** Add at least one song to the playlist

### Test Play/Pause Sync
1. **Device 1:** Click play
2. **Watch console on Device 1:**
   ```
   🎮 Play button pressed - syncing to all users
   ✅ Play state synced to database
   ```
3. **Watch console on Device 2:**
   ```
   🌍 Remote PLAY received - syncing local player
   ```
4. **Device 2 should start playing automatically**

### Test Skip Sync
1. **Device 2:** Click skip next
2. **Watch console on Device 2:**
   ```
   ⏭️ Skip to next pressed - syncing to all users
   ✅ Track change synced to database
   ```
3. **Watch console on Device 1:**
   ```
   🌍 Remote track change: <video_id>
   ```
4. **Device 1 should skip to the same track**

---

## ❌ Common Issues

### Issue: "Supabase not initialized"
**Fix:** Check credentials in `lib/config/supabase_config.dart`

### Issue: No console logs at all
**Fix:** App didn't restart properly. Kill all processes and restart.

### Issue: Only seeing "Local" messages
**Fix:** Old code is still running. Do `flutter clean` then restart.

### Issue: Database not updating
**Fix:** 
1. Check Supabase dashboard is showing the correct project
2. Verify RLS policies are set (run `supabase_setup_v2.sql`)
3. Check API key is correct

### Issue: One device syncs, other doesn't
**Fix:**
1. Both devices must use the SAME Supabase project
2. Check both have correct credentials
3. Restart both devices completely

---

## 📱 Quick Test Commands

```bash
# Stop everything
# Press 'q' in all flutter terminals

# Clean restart
flutter clean
flutter pub get

# Run on specific device
flutter run -d 13565404AT003783  # Infinix X6531
flutter run -d 12632704B1006003  # Infinix X6532
flutter run -d emulator-5554     # Emulator
```

---

## 🆘 Still Not Working?

Check these in order:

1. ✅ App fully restarted (not hot reload)
2. ✅ Console shows "syncing to all users" messages
3. ✅ Database `is_playing` column updates when you click play/pause
4. ✅ Both devices have same Supabase credentials
5. ✅ Realtime is enabled in Supabase (check Database → Replication)
6. ✅ At least one song is in the playlist

If all above are ✅ and still not working, share the console logs!
