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
      return response.data['response']['hits'] as List<dynamic>;
    } on DioException catch (e) {
      throw Exception('Failed to search Genius: ${e.message}');
    }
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

  /// Look for a human-made "Genius English Translations" page for a song.
  /// Returns null when none exists (common for newer/smaller tracks).
  Future<Lyrics?> findEnglishTranslation(String songTitle, String artist) async {
    final cleanTitle = GeniusMatcher.cleanForQuery(songTitle);
    final primaryArtist = GeniusMatcher.spotifyArtists(artist).firstOrNull ?? artist;

    final hits = await _search('$primaryArtist $cleanTitle English Translation');
    final best = _matcher.bestEnglishTranslation(hits, songTitle, artist);
    if (best == null) return null;

    final url = best['result']['url'] as String;
    final text = await _scrapeLyrics(url);
    return Lyrics.fromGeniusJson(best, text);
  }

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

      // searchResult is the full hit object with 'result' key
      final songData = searchResult['result'] as Map<String, dynamic>;
      
      final songUrl = songData['url'] as String;

      // Scrape lyrics from the song page
      final lyricsText = await _scrapeLyrics(songUrl);

      // Pass only the result part to Lyrics.fromGeniusJson
      return Lyrics.fromGeniusJson(searchResult, lyricsText);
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
