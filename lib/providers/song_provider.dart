import 'dart:async';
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

/// Notifier for managing song search state with debouncing
class SongSearchNotifier extends StateNotifier<AsyncValue<List<Song>>> {
  final SpotifyService _spotifyService;
  Timer? _debounceTimer;
  String? _lastQuery;
  
  SongSearchNotifier(this._spotifyService) : super(const AsyncValue.data([]));

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  /// Search for songs with debouncing for better performance
  Future<void> searchSongs(String query, {bool immediate = false}) async {
    if (query.trim().isEmpty) {
      state = const AsyncValue.data([]);
      _debounceTimer?.cancel();
      return;
    }

    // Avoid duplicate searches
    if (_lastQuery == query.trim()) {
      return;
    }

    // Cancel previous timer
    _debounceTimer?.cancel();

    if (immediate) {
      _performSearch(query.trim());
    } else {
      // Debounce search by 500ms for better performance
      _debounceTimer = Timer(const Duration(milliseconds: 500), () {
        _performSearch(query.trim());
      });
    }
  }

  Future<void> _performSearch(String query) async {
    _lastQuery = query;
    state = const AsyncValue.loading();
    
    try {
      final songs = await _spotifyService.searchSongs(query, limit: 25);
      state = AsyncValue.data(songs);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Clear search results
  void clearResults() {
    state = const AsyncValue.data([]);
    _lastQuery = null;
    _debounceTimer?.cancel();
  }
}

/// Provider for selected song
final selectedSongProvider = StateProvider<Song?>((ref) => null);
