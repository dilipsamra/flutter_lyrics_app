import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/lyrics.dart';
import '../models/lyrics_candidate.dart';
import '../models/song.dart';
import '../services/genius_matcher.dart';
import '../services/genius_service.dart';
import '../services/lrclib_service.dart';
import '../services/song_meaning_service.dart';
import '../services/title_variants_service.dart';
import 'translation_provider.dart';

/// Provider for GeniusService instance
final geniusServiceProvider = Provider<GeniusService>((ref) {
  return GeniusService();
});

final lrclibServiceProvider = Provider<LrclibService>((ref) {
  return LrclibService();
});

/// Provider for managing current lyrics state
final titleVariantsServiceProvider = Provider<TitleVariantsService>((ref) {
  return TitleVariantsService();
});

final currentLyricsProvider =
    StateNotifierProvider<CurrentLyricsNotifier, AsyncValue<Lyrics?>>((ref) {
  final meaning = ref.read(songMeaningServiceProvider);
  final genius = ref.read(geniusServiceProvider);
  final lrclib = ref.read(lrclibServiceProvider);
  return CurrentLyricsNotifier(
    genius: genius,
    lrclib: lrclib.find,
    savedLyrics: meaning.savedLyrics,
    geniusCatalog: (s) => genius.catalogCandidates(s.name, s.artist),
    lrclibArtist: lrclib.artistCandidates,
    titleVariants: ref.read(titleVariantsServiceProvider).variants,
  );
});

/// No source had lyrics for the song.
class LyricsNotFoundException implements Exception {
  final List<String> attempts;

  /// Near misses to offer as "Did you mean…?", best first.
  final List<LyricsCandidate> candidates;

  LyricsNotFoundException(this.attempts, {this.candidates = const []});

  @override
  String toString() =>
      'No lyrics found for this song.\n${attempts.join('\n')}';
}

/// Loads lyrics with fallbacks: Genius → LRCLIB → saved copy.
class CurrentLyricsNotifier extends StateNotifier<AsyncValue<Lyrics?>> {
  final GeniusService _genius;
  final Future<Lyrics?> Function(Song song) _lrclib;
  final Future<String?> Function(String songId) _savedLyrics;
  final Future<List<LyricsCandidate>> Function(Song song)? _geniusCatalog;
  final Future<List<LyricsCandidate>> Function(Song song)? _lrclibArtist;
  final Future<List<String>> Function(Song song)? _titleVariants;

  /// Catalog matches at or above this are used without asking.
  static const autoAcceptScore = 0.8;

  /// Song the in-flight load belongs to; stale results are dropped.
  String? _activeSongId;

  CurrentLyricsNotifier({
    required GeniusService genius,
    required Future<Lyrics?> Function(Song song) lrclib,
    required Future<String?> Function(String songId) savedLyrics,
    Future<List<LyricsCandidate>> Function(Song song)? geniusCatalog,
    Future<List<LyricsCandidate>> Function(Song song)? lrclibArtist,
    Future<List<String>> Function(Song song)? titleVariants,
  })  : _genius = genius,
        _lrclib = lrclib,
        _savedLyrics = savedLyrics,
        _geniusCatalog = geniusCatalog,
        _lrclibArtist = lrclibArtist,
        _titleVariants = titleVariants,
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

    // Offline, or lyrics the user pasted earlier: no need to dig deeper.
    if (saved != null) return savedCopy();

    // Deeper search: the artist's whole catalog (spelling-tolerant), then
    // AI-suggested alternative spellings of the title.
    final byKey = <String, LyricsCandidate>{};
    for (final (label, fn) in [
      ('Genius catalog', _geniusCatalog),
      ('LRCLIB artist search', _lrclibArtist),
    ]) {
      if (fn == null) continue;
      try {
        for (final c in await fn(song)) {
          final prev = byKey[c.key];
          if (prev == null || c.score > prev.score) byKey[c.key] = c;
        }
      } catch (e) {
        attempts.add('$label: ${_short(e)}');
      }
    }
    final candidates = byKey.values.toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    Future<Lyrics?> tryLoad(LyricsCandidate c) async {
      try {
        final l = await c.load();
        return l.isEmpty ? null : l;
      } catch (_) {
        return null;
      }
    }

    if (candidates.isNotEmpty && candidates.first.score >= autoAcceptScore) {
      final l = await tryLoad(candidates.first);
      if (l != null) return l;
    }

    var variants = const <String>[];
    try {
      variants = await _titleVariants?.call(song) ?? const [];
    } catch (e) {
      debugPrint('Title variants failed: $e');
    }
    for (final v in variants) {
      for (final c in candidates) {
        if (GeniusMatcher.similarity(v, c.title) >= 0.9) {
          final l = await tryLoad(c);
          if (l != null) return l;
        }
      }
      try {
        return await _genius.getLyrics(v, song.artist);
      } catch (_) {}
      try {
        final l = await _lrclib(_withTitle(song, v));
        if (l != null && !l.isEmpty) return l;
      } catch (_) {}
    }
    if (variants.isNotEmpty) {
      attempts.add('Also tried: ${variants.join(', ')}');
    }

    throw LyricsNotFoundException(attempts,
        candidates: candidates.take(5).toList());
  }

  /// Use a "Did you mean…?" match the user picked.
  Future<void> useCandidate(Song song, LyricsCandidate candidate) async {
    _activeSongId = song.id;
    state = const AsyncValue.loading();
    try {
      final l = await candidate.load();
      if (_activeSongId == song.id && mounted) state = AsyncValue.data(l);
    } catch (e, st) {
      if (_activeSongId == song.id && mounted) state = AsyncValue.error(e, st);
    }
  }

  static Song _withTitle(Song s, String title) => Song(
        id: s.id,
        name: title,
        artist: s.artist,
        album: s.album,
        albumArtUrl: s.albumArtUrl,
        durationMs: s.durationMs,
        spotifyUrl: s.spotifyUrl,
        artistIds: s.artistIds,
        genres: s.genres,
      );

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
