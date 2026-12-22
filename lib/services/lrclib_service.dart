import 'package:dio/dio.dart';
import '../models/lyrics.dart';
import '../models/lyrics_candidate.dart';
import '../models/song.dart';
import 'genius_matcher.dart';

/// Fallback lyrics from LRCLIB (https://lrclib.net): free, open, no API key.
///
/// Used when Genius has no match. Coverage of Punjabi tracks is good
/// (9/10 in a live spot check), mostly in Gurmukhi script.
class LrclibService {
  final Dio _dio;

  LrclibService({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: 'https://lrclib.net/api/',
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              // LRCLIB asks clients to identify themselves.
              headers: {'User-Agent': 'PunjabiLyricsTranslator/1.0'},
            ));

  /// Max difference between Spotify and LRCLIB durations for a match.
  static const durationToleranceSec = 5;

  Future<Lyrics?> find(Song song) async {
    final title = GeniusMatcher.cleanForQuery(song.name);
    final artist =
        GeniusMatcher.spotifyArtists(song.artist).firstOrNull ?? song.artist;

    for (final params in [
      {'track_name': title, 'artist_name': artist},
      {'q': '$title $artist'},
    ]) {
      final response = await _dio.get('search', queryParameters: params);
      final data = response.data;
      if (data is! List) continue;
      final best = pickBest(data, song.name, song.artist, song.durationMs ~/ 1000);
      if (best != null) return _toLyrics(best);
    }
    return null;
  }

  /// Search LRCLIB by artist and score every returned title, so spelling
  /// variants of the title still surface.
  Future<List<LyricsCandidate>> artistCandidates(Song song,
      {double minScore = 0.4}) async {
    final out = <LyricsCandidate>[];
    final durationSec = song.durationMs ~/ 1000;
    for (final artist in GeniusMatcher.spotifyArtists(song.artist).take(2)) {
      final response = await _dio.get('search', queryParameters: {'q': artist});
      final data = response.data;
      if (data is! List) continue;
      for (final r in data.whereType<Map<String, dynamic>>()) {
        final plain = r['plainLyrics'];
        if (r['instrumental'] == true || plain is! String || plain.trim().isEmpty) {
          continue;
        }
        final rArtist = (r['artistName'] as String?) ?? '';
        if (GeniusMatcher.similarity(artist, rArtist) < 0.7 &&
            !GeniusMatcher.normalize(rArtist)
                .contains(GeniusMatcher.normalize(artist))) {
          continue;
        }
        final d = r['duration'];
        if (durationSec > 0 && d is num && (d - durationSec).abs() > 30) continue;
        final title = (r['trackName'] as String?) ?? '';
        final score = GeniusMatcher.similarity(song.name, title);
        if (score < minScore) continue;
        out.add(LyricsCandidate(
          title: title,
          artist: rArtist,
          source: LyricsSource.lrclib,
          score: score,
          load: () async => _toLyrics(r),
        ));
      }
    }
    out.sort((x, y) => y.score.compareTo(x.score));
    return out;
  }

  /// Choose the best LRCLIB result: title/artist similarity (same scoring as
  /// Genius matching), plain lyrics present, not instrumental, and duration
  /// close to Spotify's when both are known.
  static Map<String, dynamic>? pickBest(
      List<dynamic> results, String title, String artist, int durationSec) {
    final artists = GeniusMatcher.spotifyArtists(artist);
    Map<String, dynamic>? best;
    var bestScore = 0.0;

    for (final r in results.whereType<Map<String, dynamic>>()) {
      final plain = r['plainLyrics'];
      if (r['instrumental'] == true || plain is! String || plain.trim().isEmpty) {
        continue;
      }
      final t = GeniusMatcher.similarity(title, (r['trackName'] as String?) ?? '');
      if (t < 0.6) continue;
      final rArtist = (r['artistName'] as String?) ?? '';
      var a = 0.0;
      for (final x in artists) {
        final s = GeniusMatcher.similarity(x, rArtist);
        if (s > a) a = s;
        final nx = GeniusMatcher.normalize(x);
        if (nx.isNotEmpty && GeniusMatcher.normalize(rArtist).contains(nx)) {
          a = a < 0.9 ? 0.9 : a;
        }
      }
      if (a < 0.5) continue;

      var score = t * 0.6 + a * 0.4;
      final d = r['duration'];
      if (durationSec > 0 && d is num) {
        final diff = (d - durationSec).abs();
        if (diff > 30) continue; // different version/song
        if (diff <= durationToleranceSec) score += 0.1;
      }
      if (score > bestScore) {
        best = r;
        bestScore = score;
      }
    }
    return best;
  }

  static Lyrics _toLyrics(Map<String, dynamic> r) {
    final text = (r['plainLyrics'] as String).trim();
    return Lyrics(
      songTitle: (r['trackName'] as String?) ?? '',
      artist: (r['artistName'] as String?) ?? '',
      lyrics: text,
      sourceUrl: 'https://lrclib.net',
      source: LyricsSource.lrclib,
      language: RegExp(r'[਀-੿]').hasMatch(text) ? 'pa' : null,
    );
  }
}
