# Translation Cache Testing Guide

## 🎯 What to Test

The persistent translation cache is **fully integrated** into the UI. Here's how to test it manually:

---

## ✅ Setup (One-Time)

### 1. Add OpenAI API Key (Optional but Recommended)

Edit `.env` file:
```env
OPENAI_API_KEY=sk-your-actual-key-here
```

> **Note:** Without an API key, the system will use glossary/phrase rules only (still works offline!)

### 2. Run the App

```bash
flutter run
```

---

## 🧪 Test Scenarios

### **Test 1: First Translation (Not in Cache)**

**Steps:**
1. Search for a Punjabi song (e.g., "Diljit Dosanjh")
2. Open any song's lyrics
3. Click "Translate to English"
4. Scroll to the bottom of the translation

**Expected Result:**
- At the bottom, you should see one of:
  - `Translation: Glossary Translation (Free - Saved to Cache)` ← Most common
  - `Translation: GPT Translation (Saved to Cache)` ← If glossary coverage is low
  - `Translation: Phrase Rules (Free - Saved to Cache)` ← If exact phrase matched

**This means:** Fresh translation created and **saved to the database** 🎉

---

### **Test 2: Cache Hit (Same Song Again)**

**Steps:**
1. Go back to the song list
2. Open **the same song** again
3. Click "Translate to English"
4. Scroll to the bottom

**Expected Result:**
- Translation appears **instantly** (much faster!)
- At the bottom: `Translation: From Cache ⚡ (Free - No API Cost!)`

**This means:** Translation loaded from **persistent database cache** 🚀

---

### **Test 3: Cache Persistence Across App Restarts**

**Steps:**
1. Translate a song (any song)
2. **Close the app completely** (kill it, don't just minimize)
3. Reopen the app
4. Navigate to the **same song**
5. Click "Translate to English"

**Expected Result:**
- Still shows: `Translation: From Cache ⚡ (Free - No API Cost!)`
- Translation appears instantly

**This means:** Database survives app restarts! Cache is truly persistent 🎊

---

### **Test 4: Cross-Song Translation Reuse**

**Steps:**
1. Find two songs with common Punjabi phrases (e.g., both by same artist)
2. Translate the first song → See "Saved to Cache"
3. Translate the second song
4. Check if any lines show "From Cache"

**Expected Result:**
- Lines that appear in both songs will show "From Cache"
- This is line-by-line caching in action!

**This means:** Translations are reused across different songs 💰

---

### **Test 5: Cost Tracking (Verify Database is Working)**

After translating a few songs, the database should contain:
- All translated lines
- Usage counts (how many times each line was reused)
- Cost tracking (GPT calls vs free translations)

You can verify this worked by checking:
```bash
# On macOS
ls -lh ~/Library/Application\ Support/com.example.flutter_lyrics_app/translation_cache.db

# On Linux
ls -lh ~/.local/share/com.example.flutter_lyrics_app/translation_cache.db
```

**Expected Result:**
- File exists and grows in size as you translate more songs
- Each translation adds ~few KB to the database

---

## 📊 What the UI Shows

### Cache Status Indicators

| UI Text | Meaning | Cost |
|---------|---------|------|
| `From Cache ⚡ (Free - No API Cost!)` | Loaded from database | $0.00 |
| `Glossary Translation (Free - Saved to Cache)` | Translated using built-in dictionary | $0.00 |
| `Phrase Rules (Free - Saved to Cache)` | Matched common phrase pattern | $0.00 |
| `GPT Translation (Saved to Cache)` | Called OpenAI API | ~$0.002 per line |

---

## 🐛 Troubleshooting

### "Translation fails"
- **Check:** Is your OpenAI API key valid? (Only needed for GPT fallback)
- **Solution:** The glossary/phrase rules will still work without it

### "Not showing cache status"
- **Check:** Are you translating **Punjabi romanized** lyrics?
- **Note:** Gurmukhi script bypasses our engine (uses Google Translate)

### "Cache not persisting"
- **Check:** Look for database file in app documents directory
- **Logs:** Check console for "Cache lookup error" or "Cache save error"

---

## 💡 Expected Performance

### First Time (Cache Miss)
- **Speed:** 1-2 seconds (depending on GPT)
- **Cost:** $0.00 - $0.04 per song (depending on glossary coverage)

### Subsequent Times (Cache Hit)
- **Speed:** Instant (<100ms)
- **Cost:** $0.00 (completely free!)

### After 20-30 Songs
- **Cache Hit Rate:** 60-80% (phrases repeat a lot in Punjabi music!)
- **Total Cost Savings:** 70-90% reduction vs. no cache

---

## 🎉 Success Criteria

You know it's working when:

✅ **First translation:** Shows "Saved to Cache"  
✅ **Second translation (same song):** Shows "From Cache ⚡"  
✅ **After app restart:** Still shows "From Cache ⚡"  
✅ **Database file exists:** in app documents directory  
✅ **Performance:** Cached translations are instant  

---

## 📈 Real-World Testing Scenario

**Best test sequence:**
1. Translate "Brown Munde" by AP Dhillon → First time
2. Close and reopen app
3. Translate "Brown Munde" again → Should be cached!
4. Translate "Excuses" by AP Dhillon → Some lines might be cached (shared phrases)
5. Check database file size → Should be growing

---

## 🚀 Next Steps

After verifying the cache works, you can:

1. **Monitor Cost Savings:**
   - Use the `TranslationCacheService` API to get statistics
   - Track how much money you're saving over time

2. **Build a Cache Browser UI** (optional):
   - Show all cached translations
   - Display usage statistics
   - Allow export/import

3. **Share Cache Database:**
   - Export your cache as JSON
   - Share with other users
   - Import to get thousands of pre-translated lines instantly!

---

**Questions? Issues?**
Check console logs for detailed error messages. The cache system is designed to fail gracefully - if caching fails, translations still work (just slower/more expensive).
