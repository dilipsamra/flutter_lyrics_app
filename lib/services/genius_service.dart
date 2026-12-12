import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:html/parser.dart' as html_parser;
import '../models/lyrics.dart';
import 'genius_matcher.dart';

/// Service for interacting with Genius API and fetching lyrics
class GeniusService {
  final Dio _dio;

  GeniusService() : _dio = Dio(BaseOptions(
    baseUrl: 'https://api.genius.com',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));

  String get _accessToken {
    final token = dotenv.env['GENIUS_ACCESS_TOKEN'];
    if (token == null) {
      throw Exception('Genius access token not found in .env file');
    }
    return token;
  }

  final GeniusMatcher _matcher = const GeniusMatcher();

  Future<List<dynamic>> _search(String query) async {
    try {
      final response = await _dio.get(
        '/search',
        queryParameters: {'q': query},
        options: Options(
          headers: {'Authorization': 'Bearer $_accessToken'},
        ),
      );
      return _hitsFrom(response.data);
    } on DioException catch (e) {
      throw Exception('Failed to search Genius: ${e.message}');
    }
  }

  /// Genius occasionally answers with a non-JSON body (throttling / edge
  /// errors); Dio then hands back a String.
  static List<dynamic> _hitsFrom(Object? data) {
    var d = data;
    if (d is String) {
      try {
        d = jsonDecode(d);
      } on FormatException {
        throw Exception('Genius returned an unexpected response (rate limited?). '
            'Try again shortly.');
      }
    }
    Object? hits;
    if (d is Map && d['response'] is Map) {
      hits = (d['response'] as Map)['hits'];
    }
    if (hits is! List) {
      throw Exception('Genius search response had no results list');
    }
    return hits;
  }

  /// Search for the original-lyrics page of a song.
  ///
  /// Hits are scored by title/artist similarity instead of trusting the
  /// first result; Genius translation/romanization pages are skipped.
  /// Returns null rather than a wrong song when nothing matches well.
  Future<Map<String, dynamic>?> searchSong(String songTitle, String artist) async {
    final cleanTitle = GeniusMatcher.cleanForQuery(songTitle);
    final primaryArtist = GeniusMatcher.spotifyArtists(artist).firstOrNull ?? artist;

    final queries = <String>{
      '$cleanTitle $primaryArtist',
      '$songTitle $artist',
      cleanTitle,
    };
    for (final q in queries) {
      final hits = await _search(q);
      final best = _matcher.bestOriginal(hits, songTitle, artist);
      if (best != null) return best;
    }
    return null;
  }

  /// Song details (language, linked translations) by Genius id.
  final Map<int, Map<String, dynamic>> _songDetails = {};

  /// Genius id of the original page matched for a (title, artist).
  final Map<String, int> _matchedIds = {};

  Future<Map<String, dynamic>> _getSongDetails(int id) async {
    final cached = _songDetails[id];
    if (cached != null) return cached;
    final response = await _dio.get(
      '/songs/$id',
      queryParameters: {'text_format': 'plain'},
      options: Options(headers: {'Authorization': 'Bearer $_accessToken'}),
    );
    final song = response.data['response']['song'] as Map<String, dynamic>;
    return _songDetails[id] = song;
  }

  /// Look for a human-made English translation of a song.
  ///
  /// Uses the song's linked `translation_songs` on Genius (authoritative);
  /// falls back to searching "Genius English Translations" pages.
  /// Returns null when none exists, which is common for newer tracks.
  Future<Lyrics?> findEnglishTranslation(String songTitle, String artist) async {
    var id = _matchedIds[_key(songTitle, artist)];
    if (id == null) {
      final hit = await searchSong(songTitle, artist);
      id = hit?['result']?['id'] as int?;
    }
    if (id != null) {
      final details = await _getSongDetails(id);
      // Lyrics already in English: nothing to translate.
      if (details['language'] == 'en') return null;
      final url = Lyrics.translationUrlsFrom(details)['en'];
      if (url != null) {
        final text = await _scrapeLyrics(url);
        return Lyrics(
          songTitle: '$songTitle (English Translation)',
          artist: 'Genius English Translations',
          lyrics: text,
          sourceUrl: url,
          language: 'en',
        );
      }
      // Genius knows the song and lists no English translation.
      return null;
    }

    final cleanTitle = GeniusMatcher.cleanForQuery(songTitle);
    final primaryArtist = GeniusMatcher.spotifyArtists(artist).firstOrNull ?? artist;
    final hits = await _search(
        'Genius English Translations $primaryArtist $cleanTitle');
    final best = _matcher.bestEnglishTranslation(hits, songTitle, artist);
    if (best == null) return null;
    final text = await _scrapeLyrics(best['result']['url'] as String);
    return Lyrics.fromGeniusJson(best, text);
  }

  static String _key(String title, String artist) =>
      '${title.toLowerCase()}|${artist.toLowerCase()}';

  /// Fetch lyrics text from any Genius song page URL (e.g. a linked
  /// romanization or translation).
  Future<String> fetchLyricsText(String url) => _scrapeLyrics(url);

  /// Scrape lyrics from Genius song page
  Future<String> _scrapeLyrics(String url) async {
    try {
      final response = await Dio().get(url);
      final document = html_parser.parse(response.data);
      
      // Genius uses different div structures for lyrics
      // Try multiple selectors to find lyrics
      final lyricsContainers = document.querySelectorAll(
        'div[class*="Lyrics__Container"], div[data-lyrics-container="true"]'
      );

      if (lyricsContainers.isEmpty) {
        throw Exception('Could not find lyrics on page');
      }

      final lyrics = StringBuffer();
      for (var container in lyricsContainers) {
        // Remove script and style tags
        container.querySelectorAll('script, style').forEach((el) => el.remove());
        
        // Preserve line breaks by converting <br> tags to newlines
        var html = container.innerHtml;
        // Replace <br> tags with newlines before getting text
        html = html.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
        html = html.replaceAll(RegExp(r'<br\s+/>', caseSensitive: false), '\n');
        
        // Parse the modified HTML
        final tempDoc = html_parser.parse('<div>$html</div>');
        final text = tempDoc.body?.text ?? '';
        
        if (text.trim().isNotEmpty) {
          lyrics.write(text);
          lyrics.write('\n\n'); // Add spacing between containers
        }
      }

      final result = _cleanLyrics(lyrics.toString().trim());
      if (result.isEmpty) {
        throw Exception('Lyrics content is empty');
      }

      return result;
    } catch (e) {
      throw Exception('Failed to scrape lyrics: $e');
    }
  }

  /// Clean scraped lyrics by removing Genius metadata and headers
  String _cleanLyrics(String rawLyrics) {
    String cleaned = rawLyrics;
    
    // Remove common Genius metadata patterns
    final metadataPatterns = [
      r'Contributors.*?Lyrics',
      r'Translations.*?Lyrics',
      r'^\d+\s*Contributors?',
      r'^\d+K?\s*Embed$',
      r'^Embed$',
      r'You might also like',
      r'See.*?Live',
      r'Get tickets as low as \$\d+',
      r'\d+\s*Translations available',
      r'Choose Translation',
    ];
    
    for (var pattern in metadataPatterns) {
      cleaned = cleaned.replaceAll(RegExp(pattern, multiLine: true, caseSensitive: false), '');
    }
    
    // Remove lines that are just navigation/metadata
    final lines = cleaned.split('\n');
    final filteredLines = <String>[];
    
    for (var line in lines) {
      final trimmed = line.trim();
      
      // Skip empty lines, but preserve them within the lyrics
      if (trimmed.isEmpty) {
        if (filteredLines.isNotEmpty) {
          filteredLines.add('');
        }
        continue;
      }
      
      // Skip metadata lines
      if (trimmed.toLowerCase().contains('embed') ||
          trimmed.toLowerCase().contains('you might also like') ||
          trimmed.toLowerCase().startsWith('see') && trimmed.toLowerCase().contains('live') ||
          RegExp(r'^\d+$').hasMatch(trimmed) ||
          trimmed.toLowerCase().contains('get tickets')) {
        continue;
      }
      
      filteredLines.add(line);
    }
    
    return filteredLines.join('\n').trim();
  }

  /// Get lyrics for a song (search + scrape)
  Future<Lyrics> getLyrics(String songTitle, String artist) async {
    try {
      // Search for the song
      final searchResult = await searchSong(songTitle, artist);
      
      if (searchResult == null) {
        throw Exception('Song not found on Genius');
      }

      var songData = searchResult['result'] as Map<String, dynamic>;
      final id = songData['id'] as int?;
      if (id != null) {
        _matchedIds[_key(songTitle, artist)] = id;
        // Full details add language + linked translations; optional.
        try {
          songData = await _getSongDetails(id);
        } catch (_) {}
      }

      final lyricsText = await _scrapeLyrics(songData['url'] as String);
      return Lyrics.fromGeniusJson({'result': songData}, lyricsText);
    } catch (e) {
      throw Exception('Failed to get lyrics: $e');
    }
  }


  /// Get lyrics by Genius song ID
  Future<Lyrics> getLyricsById(int songId) async {
    try {
      final response = await _dio.get(
        '/songs/$songId',
        options: Options(
          headers: {'Authorization': 'Bearer $_accessToken'},
        ),
      );

      final song = response.data['response']['song'] as Map<String, dynamic>;
      final lyricsText = await _scrapeLyrics(song['url'] as String);

      // fromGeniusJson expects a search-hit shape: {'result': song}
      return Lyrics.fromGeniusJson({'result': song}, lyricsText);
    } on DioException catch (e) {
      throw Exception('Failed to get lyrics by ID: ${e.message}');
    } catch (e) {
      throw Exception('Failed to get lyrics by ID: $e');
    }
  }
}
