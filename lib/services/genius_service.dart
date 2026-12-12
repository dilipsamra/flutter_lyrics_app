import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:html/parser.dart' as html_parser;
import '../models/lyrics.dart';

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

  /// Search for a song on Genius
  Future<Map<String, dynamic>?> searchSong(String songTitle, String artist) async {
    try {
      final query = '$songTitle $artist';
      final response = await _dio.get(
        '/search',
        queryParameters: {'q': query},
        options: Options(
          headers: {'Authorization': 'Bearer $_accessToken'},
        ),
      );

      final hits = response.data['response']['hits'] as List<dynamic>;
      
      if (hits.isEmpty) {
        return null;
      }

      // Return the first matching song
      return hits.first as Map<String, dynamic>;
    } on DioException catch (e) {
      throw Exception('Failed to search Genius: ${e.message}');
    } catch (e) {
      throw Exception('Failed to search Genius: $e');
    }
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

      final songData = response.data['response'];
      final songUrl = songData['song']['url'] as String;
      final lyricsText = await _scrapeLyrics(songUrl);

      return Lyrics.fromGeniusJson(songData, lyricsText);
    } on DioException catch (e) {
      throw Exception('Failed to get lyrics by ID: ${e.message}');
    } catch (e) {
      throw Exception('Failed to get lyrics by ID: $e');
    }
  }
}
