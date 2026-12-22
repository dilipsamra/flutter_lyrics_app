# Flutter Punjabi Lyrics Translator

A Flutter app for searching Spotify songs, fetching lyrics from Genius, and explaining what Punjabi songs mean in English. **Plays songs through your Spotify app, with the lyrics following along.**

---

## 🎵 Features

- **Spotify Integration**: Search for any song on Spotify with rich metadata (album art, artist, album)
- **🎧 Play in Spotify**: Play, pause and seek the song in your Spotify app from the lyrics screen; the Lines view highlights and follows the line being sung (when LRCLIB has time-synced lyrics)
- **Genius Lyrics**: Automatically fetch lyrics from Genius.com
- **Translation**: Translate Punjabi lyrics to English using Google Cloud Translation API
- **Multiple View Modes**: View original lyrics, translated lyrics, or side-by-side comparison
- **⚡ Performance Optimized**: Live search with debouncing, reduced lag, smooth scrolling
- **Material Design 3**: Modern UI with light/dark theme support
- **Copy & Share**: Easy copying of lyrics and translations

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (>=3.0.0)
- Xcode (for iOS development)
- VS Code or Android Studio

### Installation

1. **Clone the repository**
   ```bash
   cd flutter_lyrics_app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Set up API credentials**
   
   Copy `.env.example` to `.env`:
   ```bash
   cp .env.example .env
   ```

4. **Get API Keys**

   You'll need three API keys:

   **A. Spotify API** (Required for song search)
   - Go to [Spotify Developer Dashboard](https://developer.spotify.com/dashboard)
   - Create a new app
   - Copy the Client ID and Client Secret
   - Add to `.env`:
     ```
     SPOTIFY_CLIENT_ID=your_client_id_here
     SPOTIFY_CLIENT_SECRET=your_client_secret_here
     ```

   **B. Genius API** (Required for lyrics)
   - Go to [Genius API Clients](https://genius.com/api-clients)
   - Create a new API Client
   - Generate an Access Token
   - Add to `.env`:
     ```
     GENIUS_ACCESS_TOKEN=your_token_here
     ```

   **C. Free AI translator** (Recommended, for song *meaning*)
   - Go to [Google AI Studio](https://aistudio.google.com/apikey) and create a free API key (no billing)
   - Add to `.env`:
     ```
     LLM_API_KEY=your_gemini_key_here
     ```
   - Without it, the app falls back to a rough offline word-by-word glossary.
   - Any OpenAI-compatible provider works (Groq, OpenRouter, or a local Ollama server);
     see `.env.example` and [docs/LOCAL_LLM_SETUP.md](docs/LOCAL_LLM_SETUP.md).
   - Defaults: `gemini-flash-lite-latest` (fast), `gemini-flash-latest` for "higher quality";
     override with `LLM_MODEL` / `LLM_QUALITY_MODEL`
   - Note: Gemini's free tier may use prompts to improve Google products and is rate-limited
     (a few requests per minute is plenty: one request per song, then cached).

   **D. Google Cloud Translation API** (Optional: Gurmukhi-script fallback only)
   - Go to [Google Cloud Console](https://console.cloud.google.com)
   - Enable the Cloud Translation API
   - Create an API key
   - Add to `.env`:
     ```
     GOOGLE_TRANSLATE_API_KEY=your_api_key_here
     ```

5. **Run the app**
   ```bash
   flutter run
   ```

---

## 🎧 Spotify playback setup (one-time)

Playback goes through the Spotify app (App Remote), which needs a little setup in the
[Spotify Developer Dashboard](https://developer.spotify.com/dashboard) for the app whose
`SPOTIFY_CLIENT_ID` is in `.env`:

1. Open your app → **Settings** → **Edit**.
2. Under **Redirect URIs** add exactly: `punjabilyrics://spotify-login-callback`
3. Under **APIs used** tick **iOS** (and **Android** if you build for it).
4. Under **iOS app bundles** add the bundle ID: `com.example.flutterLyricsApp`
   (shown in Xcode → Runner target → General).
5. Save. If friends will use it, add their Spotify emails under **User Management**
   (new apps allow the owner plus 5 users).

Requirements: the **Spotify app installed** on the phone, and **Spotify Premium** to play a
specific song (Free accounts are limited to shuffle by Spotify). Optional: override the
redirect with `SPOTIFY_REDIRECT_URL` in `.env` (must match the dashboard and the URL scheme in
`ios/Runner/Info.plist`).

---

## 📱 Usage

1. **Search for a Song**
   - Enter a song name or artist in the search bar
   - Results appear as you type (with intelligent debouncing for smooth performance)
   - Browse through the Spotify results

2. **Play in Spotify** 🎧 (needs the Spotify app; see *Spotify playback setup* below)
   - On the lyrics screen tap **Play in Spotify**. The first time, Spotify opens briefly to
     authorise, then the song starts
   - Pause/resume and seek from the bar; it keeps playing in the background like normal Spotify
   - In **Lines**, the line being sung is highlighted and scrolled into view when time-synced
     lyrics are available (most romanized songs; Gurmukhi/romanized mismatches don't sync)

3. **View Lyrics**
   - Tap any song from the search results
   - Lyrics will be automatically fetched from Genius
   - View the original lyrics
   - Use the built-in audio player for synchronized listening

4. **Understand Punjabi Songs**
   - Search results tagged **ਪੰਜਾਬੀ · English meaning** are detected as Punjabi
     (Gurmukhi script, known Punjabi artists, or Punjabi words in the title)
   - Open one: once lyrics load, a banner offers **See English meaning**
     (other songs get a smaller "Translate meaning to English" link)
   - If Genius has a human **English Translation** page for the song, it's used first:
     shown in full, and passed to the AI as the reference for its line-by-line meaning
   - Lyrics are matched to Genius by scored title/artist similarity (handles "feat.",
     film suffixes and romanization variants like Sohnee/Sohni) instead of the first hit
   - The whole song is translated in one AI call with full context, then saved on-device;
     reopening the song is instant and free
   - Switch views:
     - **Original**: lyrics as published
     - **Lines**: each line with its English meaning underneath. Slang and cultural terms
       are **highlighted inline**; tap one to see what it means. Lines already in English
       are shown once (tagged EN) instead of being "translated". Tap a line for the literal
       rendering and notes
     - **Meaning**: what the song is about, themes, and a slang & references glossary
   - The **⋮** menu has Copy English, Copy original, and **Re-translate (higher quality)**:
     the default model (Gemini Flash-Lite) takes ~5–8 s per song; the higher-quality model
     (Gemini Flash) takes ~40–75 s and can be more nuanced
   - **Romanized:** when Genius has the lyrics in Gurmukhi and links a romanized version,
     a *Romanized* chip shows it (and under each line in the Lines view)
   - **Saved translations** (bookmark icon on the search screen): every song you've
     translated, readable offline; swipe left to delete
   - **Punjabi only** chip filters search results to songs detected as Punjabi
   - **Lyrics fallbacks:** Genius → [LRCLIB](https://lrclib.net) (free, no key) → your saved copy
     (so saved songs open offline). If nothing has the song, tap **Paste lyrics** (also available
     any time from the ✎ icon if the match is wrong) and translate those instead

5. **Copy & Share**
   - Use the copy icon to copy lyrics or translations
   - Share with other apps using system share functionality

---

## 🏗️ Project Structure

```
lib/
├── main.dart                      # App entry point with Riverpod setup
├── models/                        # Data models
│   ├── song.dart                  # Spotify song model
│   ├── lyrics.dart                # Genius lyrics model
│   └── translation.dart           # Translation model with HTML decoding
├── services/                      # API services
│   ├── spotify_service.dart       # Spotify API client
│   ├── genius_service.dart        # Genius API + web scraping
│   ├── translation_service.dart   # Google Translate API client
│   ├── spotify_remote.dart        # Spotify App Remote wrapper
│   └── synced_lyrics.dart         # LRC parsing + line alignment
├── providers/                     # Riverpod state management
│   ├── song_provider.dart         # Song search state with debouncing
│   ├── lyrics_provider.dart       # Lyrics state
│   ├── translation_provider.dart  # Translation state
│   └── spotify_player_provider.dart # Spotify playback state
├── screens/                       # App screens
│   ├── home_screen.dart           # Main search screen
│   └── lyrics_screen.dart         # Lyrics display with audio player
└── widgets/                       # Reusable widgets
    ├── song_search_bar.dart       # Search input with live search
    ├── song_result_list.dart      # Search results with play buttons
    └── lyrics_display.dart        # Lyrics/translation display
```

---

## 🛠️ Technologies Used

- **Flutter & Dart**: Cross-platform mobile framework
- **Riverpod**: State management solution
- **Dio**: HTTP client for API calls
- **flutter_dotenv**: Environment variable management
- **cached_network_image**: Image caching for album art
- **html**: HTML parsing for web scraping Genius lyrics
- **spotify_sdk**: Spotify App Remote (play/pause/seek in the Spotify app)

---

## ⚡ Performance Optimizations

### Search Debouncing
- Live search with 500ms debouncing prevents excessive API calls
- Duplicate search prevention
- Smooth typing experience without lag

### Efficient List Rendering
- ListView with optimized caching (`cacheExtent: 100`)
- Bouncing physics for smooth scrolling
- Efficient image loading with `cached_network_image`

### State Management
- Fixed Riverpod dispose errors by proper lifecycle management
- Clean state clearing when navigating between songs
- Automatic translation view mode reset

### Translation Improvements
- HTML entity decoding for clean text display
- Proper line break preservation
- Format optimization for readable translations

---

## 🔧 API Information

### Spotify API
- **Type**: OAuth 2.0 Client Credentials
- **Rate Limits**: Varies by endpoint
- **Documentation**: [Spotify Web API](https://developer.spotify.com/documentation/web-api)

### Genius API
- **Type**: Bearer Token Authentication
- **Rate Limits**: Approximately 1000 requests per day
- **Documentation**: [Genius API Docs](https://docs.genius.com/)
- **Note**: Lyrics are scraped from Genius web pages as the API doesn't provide lyrics directly

### Google Cloud Translation API
- **Type**: API Key Authentication
- **Rate Limits**: 500,000 characters per month (free tier)
- **Documentation**: [Cloud Translation](https://cloud.google.com/translate/docs)
- **Pricing**: Pay-as-you-go after free tier

---

## 🎨 Features in Detail

### Spotify playback
- Spotify App Remote (`spotify_sdk`): controls the Spotify app, so it's full songs with
  your own account
- Spotify Free: shuffle-style playback only; **playing a chosen song needs Premium**
  (Spotify's rule for App Remote)
- Synced lines from LRCLIB time-stamped lyrics, aligned to the displayed lines

### State Management
- Uses **Riverpod 2.x** for reactive state management
- Separate providers for songs, lyrics, translations, and audio
- Automatic loading and error states
- Clean separation of business logic and UI
- Proper lifecycle management to prevent memory leaks

### Error Handling
- Network error handling with user-friendly messages
- Retry functionality for failed requests
- Graceful fallbacks when APIs are unavailable
- Missing .env file warning
- Fixed dispose errors in Riverpod

### UI/UX
- Material Design 3 with adaptive theming
- Responsive layouts for different screen sizes
- Smooth transitions between screens
- Loading indicators for async operations
- Empty states with helpful messages
- Interactive audio player controls

---

## 🐛 Bug Fixes (Latest Update)

### Dispose Error Fixed ✅
- Removed unsafe `ref.read()` calls in dispose method
- State now clears safely in `initState()`
- No more "Cannot use ref after widget was disposed" errors

### Translation Formatting Fixed ✅
- Added HTML entity decoding (`&quot;`, `&#39;`, etc.)
- Line breaks now preserved properly
- Clean, readable translation text

### Translation Persistence Fixed ✅
- Previous song translations no longer appear on new songs
- Automatic state clearing when switching songs
- View mode resets to "original" on new song load

---

## 🚧 Future Enhancements

- [x] Audio playback integration with Spotify
- [x] Performance optimizations (debouncing, list caching)
- [ ] Local caching of lyrics and translations
- [ ] Favorites/bookmarks functionality
- [ ] Recently viewed songs
- [ ] Support for more languages
- [ ] Offline mode for saved lyrics
- [ ] Share lyrics as images
- [ ] Full Spotify SDK integration for complete tracks
- [ ] Lyrics synchronization with audio

---

## 📄 License

This project is for educational purposes. Please respect the terms of service for:
- Spotify API
- Genius API
- Google Cloud Translation API

---

## 🤝 Contributing

Feel free to fork this project and submit pull requests for any improvements!

---

## 📞 Support

If you encounter any issues:
1. Check that all API keys are correctly configured in `.env`
2. Ensure all dependencies are installed (`flutter pub get`)
3. Verify your Flutter SDK is up to date (`flutter upgrade`)
4. Check API quotas haven't been exceeded
5. For playback issues, see *Spotify playback setup* (redirect URI, bundle ID, Premium)

---

## 🙏 Acknowledgments

- **Spotify** for music metadata and App Remote playback
- **LRCLIB** for open, time-synced lyrics
- **Genius** for lyrics
- **Google Cloud** for translation services
- **Flutter** community for amazing packages

---

Enjoy understanding the songs you love! 🎶
