import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/song.dart';
import '../services/spotify_service.dart';

/// Provider for SpotifyService instance
final spotifyServiceProvider = Provider<SpotifyService>((ref) {
  return SpotifyService();
});

/// Provider for song search results
final songSearchProvider = StateNotifierProvider<SongSearchNotifier, AsyncValue<List<Song>>>((ref) {
  return SongSearchNotifier(ref.read(spotifyServiceProvider));
});

/// Notifier for managing song search state
class SongSearchNotifier extends StateNotifier<AsyncValue<List<Song>>> {
  final SpotifyService _spotifyService;
  
  SongSearchNotifier(this._spotifyService) : super(const AsyncValue.data([]));

  /// Search for songs
  Future<void> searchSongs(String query) async {
    if (query.trim().isEmpty) {
      state = const AsyncValue.data([]);
      return;
    }

    state = const AsyncValue.loading();
    
    try {
      final songs = await _spotifyService.searchSongs(query);
      state = AsyncValue.data(songs);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Clear search results
  void clearResults() {
    state = const AsyncValue.data([]);
  }
}

/// Provider for selected song
final selectedSongProvider = StateProvider<Song?>((ref) => null);
