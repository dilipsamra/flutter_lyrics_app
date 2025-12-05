# Flutter Punjabi Lyrics Translator

A Flutter app for searching Spotify songs, fetching lyrics from Genius, and translating Punjabi lyrics to English using Google Translate.

---

## 🎵 Features

- **Spotify Integration**: Search for any song on Spotify with rich metadata (album art, artist, album)
- **Genius Lyrics**: Automatically fetch lyrics from Genius.com
- **Translation**: Translate Punjabi lyrics to English using Google Cloud Translation API
- **Multiple View Modes**: View original lyrics, translated lyrics, or side-by-side comparison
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

   **C. Google Cloud Translation API** (Required for translation)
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

## 📱 Usage

1. **Search for a Song**
   - Enter a song name or artist in the search bar
   - Tap the search icon or press Enter
   - Browse through the Spotify results

2. **View Lyrics**
   - Tap any song from the search results
   - Lyrics will be automatically fetched from Genius
   - View the original lyrics

3. **Translate Lyrics**
   - Tap the "Translate to English" button
   - Wait for the translation to complete
   - Use the view mode menu to switch between:
     - **Original**: Shows only the original lyrics
     - **Translated**: Shows only the English translation
     - **Side by Side**: Shows both lyrics simultaneously

4. **Copy & Share**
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
│   └── translation.dart           # Translation model
├── services/                      # API services
│   ├── spotify_service.dart       # Spotify API client
│   ├── genius_service.dart        # Genius API + web scraping
│   └── translation_service.dart   # Google Translate API client
├── providers/                     # Riverpod state management
│   ├── song_provider.dart         # Song search state
│   ├── lyrics_provider.dart       # Lyrics state
│   └── translation_provider.dart  # Translation state
├── screens/                       # App screens
│   ├── home_screen.dart           # Main search screen
│   └── lyrics_screen.dart         # Lyrics display screen
└── widgets/                       # Reusable widgets
    ├── song_search_bar.dart       # Search input widget
    ├── song_result_list.dart      # Search results list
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

### State Management
- Uses **Riverpod 2.x** for reactive state management
- Separate providers for songs, lyrics, and translations
- Automatic loading and error states
- Clean separation of business logic and UI

### Error Handling
- Network error handling with user-friendly messages
- Retry functionality for failed requests
- Graceful fallbacks when APIs are unavailable
- Missing .env file warning

### UI/UX
- Material Design 3 with adaptive theming
- Responsive layouts for different screen sizes
- Smooth transitions between screens
- Loading indicators for async operations
- Empty states with helpful messages

---

## 🚧 Future Enhancements

- [ ] Local caching of lyrics and translations
- [ ] Favorites/bookmarks functionality
- [ ] Recently viewed songs
- [ ] Support for more languages
- [ ] Offline mode for saved lyrics
- [ ] Share lyrics as images
- [ ] Audio playback integration with Spotify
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

---

## 🙏 Acknowledgments

- **Spotify** for music metadata
- **Genius** for lyrics
- **Google Cloud** for translation services
- **Flutter** community for amazing packages

---

Enjoy translating lyrics! 🎶
