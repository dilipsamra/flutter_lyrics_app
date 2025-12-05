import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/lyrics.dart';
import '../models/song.dart';
import '../services/genius_service.dart';

/// Provider for GeniusService instance
final geniusServiceProvider = Provider<GeniusService>((ref) {
  return GeniusService();
});

/// Provider for fetching lyrics for a specific song
final lyricsProvider = FutureProvider.family<Lyrics, Song>((ref, song) async {
  final geniusService = ref.read(geniusServiceProvider);
  return await geniusService.getLyrics(song.name, song.artist);
});

/// Provider for managing current lyrics state
final currentLyricsProvider = StateNotifierProvider<CurrentLyricsNotifier, AsyncValue<Lyrics?>>((ref) {
  return CurrentLyricsNotifier(ref.read(geniusServiceProvider));
});

/// Notifier for managing current lyrics state
class CurrentLyricsNotifier extends StateNotifier<AsyncValue<Lyrics?>> {
  final GeniusService _geniusService;
  
  CurrentLyricsNotifier(this._geniusService) : super(const AsyncValue.data(null));

  /// Fetch lyrics for a song
  Future<void> fetchLyrics(Song song) async {
    state = const AsyncValue.loading();
    
    try {
      final lyrics = await _geniusService.getLyrics(song.name, song.artist);
      state = AsyncValue.data(lyrics);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Clear current lyrics
  void clearLyrics() {
    state = const AsyncValue.data(null);
  }
}
