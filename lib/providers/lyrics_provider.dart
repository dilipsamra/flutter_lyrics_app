import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/lyrics.dart';
import '../models/song.dart';
import '../services/genius_service.dart';
import '../services/lrclib_service.dart';
import '../services/song_meaning_service.dart';
import 'translation_provider.dart';

/// Provider for GeniusService instance
final geniusServiceProvider = Provider<GeniusService>((ref) {
  return GeniusService();
});

final lrclibServiceProvider = Provider<LrclibService>((ref) {
  return LrclibService();
});

/// Provider for managing current lyrics state
final currentLyricsProvider =
    StateNotifierProvider<CurrentLyricsNotifier, AsyncValue<Lyrics?>>((ref) {
  final meaning = ref.read(songMeaningServiceProvider);
  return CurrentLyricsNotifier(
    genius: ref.read(geniusServiceProvider),
    lrclib: ref.read(lrclibServiceProvider).find,
    savedLyrics: meaning.savedLyrics,
  );
});

/// No source had lyrics for the song.
class LyricsNotFoundException implements Exception {
  final List<String> attempts;
  LyricsNotFoundException(this.attempts);

  @override
  String toString() =>
      'No lyrics found for this song.\n${attempts.join('\n')}';
}

/// Loads lyrics with fallbacks: Genius → LRCLIB → saved copy.
class CurrentLyricsNotifier extends StateNotifier<AsyncValue<Lyrics?>> {
  final GeniusService _genius;
  final Future<Lyrics?> Function(Song song) _lrclib;
  final Future<String?> Function(String songId) _savedLyrics;

  /// Song the in-flight load belongs to; stale results are dropped.
  String? _activeSongId;

  CurrentLyricsNotifier({
    required GeniusService genius,
    required Future<Lyrics?> Function(Song song) lrclib,
    required Future<String?> Function(String songId) savedLyrics,
  })  : _genius = genius,
        _lrclib = lrclib,
        _savedLyrics = savedLyrics,
        super(const AsyncValue.data(null));

  Future<void> fetchLyrics(Song song) async {
    _activeSongId = song.id;
    state = const AsyncValue.loading();
    try {
      final lyrics = await loadWithFallbacks(song);
      if (_activeSongId == song.id && mounted) state = AsyncValue.data(lyrics);
    } catch (e, stack) {
      if (_activeSongId == song.id && mounted) state = AsyncValue.error(e, stack);
    }
  }

  /// Public for testing.
  ///
  /// If a translation was saved for this song, its lyrics win over freshly
  /// fetched ones that differ (e.g. it was made from pasted or LRCLIB
  /// lyrics), so the saved translation keeps matching.
  Future<Lyrics> loadWithFallbacks(Song song) async {
    final attempts = <String>[];

    String? saved;
    try {
      saved = await _savedLyrics(song.id);
      if (saved != null && saved.trim().isEmpty) saved = null;
    } catch (e) {
      debugPrint('Saved lyrics lookup failed: $e');
    }
    Lyrics savedCopy() => Lyrics(
          songTitle: song.name,
          artist: song.artist,
          lyrics: saved!,
          sourceUrl: '',
          source: LyricsSource.saved,
        );
    bool matchesSaved(Lyrics l) =>
        saved == null ||
        SongMeaningService.lyricsHash(l.lyrics) ==
            SongMeaningService.lyricsHash(saved);

    try {
      final l = await _genius.getLyrics(song.name, song.artist);
      return matchesSaved(l) ? l : savedCopy();
    } catch (e) {
      attempts.add('Genius: ${_short(e)}');
    }

    try {
      final l = await _lrclib(song);
      if (l != null && !l.isEmpty) return matchesSaved(l) ? l : savedCopy();
      attempts.add('LRCLIB: no match');
    } catch (e) {
      attempts.add('LRCLIB: ${_short(e)}');
    }

    // Offline, or lyrics the user pasted earlier.
    if (saved != null) return savedCopy();

    throw LyricsNotFoundException(attempts);
  }

  /// Use lyrics the user pasted.
  void useManualLyrics(Song song, String text) {
    _activeSongId = song.id;
    state = AsyncValue.data(Lyrics(
      songTitle: song.name,
      artist: song.artist,
      lyrics: text.trim(),
      sourceUrl: '',
      source: LyricsSource.manual,
      language: RegExp(r'[਀-੿]').hasMatch(text) ? 'pa' : null,
    ));
  }

  void clearLyrics() {
    _activeSongId = null;
    state = const AsyncValue.data(null);
  }

  static String _short(Object e) {
    final s = e.toString().replaceAll('Exception: ', '');
    final firstLine = s.split('\n').first;
    return firstLine.length > 120 ? '${firstLine.substring(0, 120)}…' : firstLine;
  }
}
