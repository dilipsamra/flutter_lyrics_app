import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/song.dart';
import 'lyrics_provider.dart';
import '../models/song_translation.dart';
import '../services/language_detector.dart';
import '../services/song_about_service.dart';
import '../services/song_meaning_service.dart';
import '../services/translation_service.dart';

/// Provider for TranslationService instance (offline engine + Google)
final translationServiceProvider = Provider<TranslationService>((ref) {
  return TranslationService();
});

final songMeaningServiceProvider = Provider<SongMeaningService>((ref) {
  final genius = ref.read(geniusServiceProvider);
  return SongMeaningService(
    fallback: ref.read(translationServiceProvider),
    findHumanTranslation: (song) =>
        genius.findEnglishTranslation(song.name, song.artist),
  );
});

final languageDetectorProvider = Provider<LanguageDetector>((ref) {
  return const LanguageDetector();
});

/// Metadata-only language guess, used to badge search results.
final songLanguageProvider = Provider.family<LanguageGuess, Song>((ref, song) {
  return ref.watch(languageDetectorProvider).detectFromSong(song);
});

/// Translation state for the song currently open in the lyrics screen.
final songMeaningProvider =
    StateNotifierProvider<SongMeaningNotifier, AsyncValue<SongTranslation?>>(
        (ref) {
  return SongMeaningNotifier(ref.read(songMeaningServiceProvider));
});

class SongMeaningNotifier extends StateNotifier<AsyncValue<SongTranslation?>> {
  final SongMeaningService _service;

  /// Song the in-flight request belongs to; stale results are dropped when
  /// the user moves to another song mid-translation.
  String? _activeSongId;

  SongMeaningNotifier(this._service) : super(const AsyncValue.data(null));

  bool get aiAvailable => _service.aiAvailable;

  /// Model used by the current/most recent request (shown while loading).
  String? get aiModel => _model ?? _service.aiModel();
  String? _model;

  /// Show a previously saved translation immediately (free, no network).
  Future<void> loadCached(Song song, String lyrics,
      {bool anyLyrics = false}) async {
    _activeSongId = song.id;
    final cached =
        await _service.getCached(song.id, lyrics, anyLyrics: anyLyrics);
    if (_activeSongId == song.id && cached != null && mounted) {
      state = AsyncValue.data(cached);
    }
  }

  Future<void> translate(Song song, String lyrics,
      {bool forceRefresh = false, bool highQuality = false}) async {
    if (lyrics.trim().isEmpty) return;
    _activeSongId = song.id;
    _model = _service.aiModel(highQuality: highQuality);
    state = const AsyncValue.loading();
    try {
      final result = await _service.translate(song, lyrics,
          forceRefresh: forceRefresh, highQuality: highQuality);
      if (_activeSongId == song.id && mounted) {
        state = AsyncValue.data(result);
      }
    } catch (e, st) {
      if (_activeSongId == song.id && mounted) {
        state = AsyncValue.error(e, st);
      }
    }
  }

  void clear() {
    _activeSongId = null;
    state = const AsyncValue.data(null);
  }
}

final songAboutServiceProvider = Provider<SongAboutService>((ref) {
  return SongAboutService();
});

/// "What's this song about?" for songs without lyrics.
final songAboutProvider =
    FutureProvider.family<SongAbout, Song>((ref, song) {
  return ref.read(songAboutServiceProvider).explain(song);
});

/// Songs translated before (library screen). Invalidate after changes.
final savedTranslationsProvider =
    FutureProvider.autoDispose<List<SavedSongTranslation>>((ref) {
  return ref.read(songMeaningServiceProvider).listSaved();
});

/// Romanized lyrics from a linked Genius "Romanized" page.
final romanizedLyricsProvider =
    FutureProvider.family<String, String>((ref, url) {
  return ref.read(geniusServiceProvider).fetchLyricsText(url);
});

/// Show only songs detected as Punjabi in search results.
final punjabiOnlyProvider = StateProvider<bool>((ref) => false);

enum TranslationViewMode { original, lineByLine, meaning }

final translationViewModeProvider = StateProvider<TranslationViewMode>((ref) {
  return TranslationViewMode.original;
});
