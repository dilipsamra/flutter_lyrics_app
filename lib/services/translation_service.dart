import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/translation.dart';
import '../models/translation_result.dart';
import 'punjabi_translation/translation_engine.dart';

/// Service for translating text
/// 
/// Now uses offline Punjabi translation engine for romanized Punjabi lyrics,
/// with optional fallback to Google Translate API for other languages.
class TranslationService {
  final Dio _dio;
  late final PunjabiTranslationEngine _punjabiEngine;
  bool _punjabiEngineInitialized = false;

  TranslationService() : _dio = Dio(BaseOptions(
    baseUrl: 'https://translation.googleapis.com/language/translate/v2',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  )) {
    // Offline-only: whole-song AI translation lives in SongMeaningService.
    // Per-line GPT calls were slow, context-free and needed a paid key.
    _punjabiEngine = PunjabiTranslationEngine(enableGptFallback: false);
  }

  /// Initialize the Punjabi translation engine
  Future<void> initializePunjabiEngine() async {
    if (!_punjabiEngineInitialized) {
      await _punjabiEngine.initialize();
      _punjabiEngineInitialized = true;
    }
  }

  String get _apiKey {
    final key = dotenv.env['GOOGLE_TRANSLATE_API_KEY'];
    if (key == null) {
      throw Exception('Google Translate API key not found in .env file');
    }
    return key;
  }

  /// Translate text to English
  Future<Translation> translateToEnglish(String text, {String? sourceLanguage}) async {
    if (text.trim().isEmpty) {
      throw Exception('Text to translate cannot be empty');
    }

    try {
      // Send text with format=text to preserve line breaks
      final response = await _dio.post(
        '',
        queryParameters: {
          'key': _apiKey,
          'q': text,
          'target': 'en',
          'format': 'text', // Preserve formatting
          if (sourceLanguage != null) 'source': sourceLanguage,
        },
      );

      return Translation.fromGoogleJson(response.data, text);
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        throw Exception('Invalid API key or API not enabled');
      } else if (e.response?.statusCode == 400) {
        throw Exception('Invalid translation request');
      }
      throw Exception('Failed to translate text: ${e.message}');
    } catch (e) {
      throw Exception('Failed to translate text: $e');
    }
  }

  /// Translate Punjabi text to English using offline engine
  /// 
  /// Handles both Gurmukhi script (falls back to Google) and romanized Punjabi
  /// (uses offline engine).
  Future<Translation> translatePunjabiToEnglish(String text) async {
    // Check if text contains Gurmukhi script
    final hasGurmukhiScript = _containsGurmukhiScript(text);
    
    if (hasGurmukhiScript) {
      // For Gurmukhi script, use Google Translate
      return translateToEnglish(text, sourceLanguage: 'pa');
    } else {
      // For romanized Punjabi, use offline engine
      return await _translateRomanizedPunjabi(text);
    }
  }

  /// Translate romanized Punjabi using the offline engine
  Future<Translation> _translateRomanizedPunjabi(String text) async {
    try {
      print('🔄 Starting Punjabi translation for ${text.split('\n').length} lines...');
      
      // Initialize engine if needed
      if (!_punjabiEngineInitialized) {
        print('📦 Initializing Punjabi engine...');
        await initializePunjabiEngine();
        print('✅ Engine initialized');
      }

      // Split text into lines for line-by-line translation
      final lines = text.split('\n');
      print('📝 Translating ${lines.length} lines...');
      final results = await _punjabiEngine.translateLines(lines);

      // Combine results into a single translation
      final translatedLines = results.map((r) => r.naturalTranslation).toList();
      final combinedTranslation = translatedLines.join('\n');

      // Determine the most common source from results to show in UI
      String detailedSource = _getMostCommonSource(results);
      print('✅ Translation complete! Source: $detailedSource');
      print('📊 Sample translation (first 3 lines):');
      for (int i = 0; i < 3 && i < lines.length; i++) {
        print('  Original: ${lines[i]}');
        print('  Translated: ${translatedLines[i]}');
      }

      // Return as Translation object for compatibility
      return Translation(
        originalText: text,
        translatedText: combinedTranslation,
        sourceLanguage: 'pa-romanized',
        targetLanguage: 'en',
        detailedSource: detailedSource, // Pass through detailed source!
      );
    } catch (e, stackTrace) {
      print('❌ Translation error: $e');
      print('Stack trace: $stackTrace');
      // Google Translate's 'pa' expects Gurmukhi; it returns romanized text
      // mostly untranslated, so don't pretend that's a fallback.
      rethrow;
    }
  }

  /// Get the most common source from translation results
  String _getMostCommonSource(List<TranslationResult> results) {
    if (results.isEmpty) return 'unknown';
    
    // Count sources
    final sourceCounts = <String, int>{};
    for (final result in results) {
      sourceCounts[result.source] = (sourceCounts[result.source] ?? 0) + 1;
    }
    
    // Find most common
    String mostCommon = 'unknown';
    int maxCount = 0;
    sourceCounts.forEach((source, count) {
      if (count > maxCount) {
        maxCount = count;
        mostCommon = source;
      }
    });
    
    return mostCommon;
  }

  /// Translate romanized Punjabi and get detailed TranslationResult
  /// 
  /// This method returns the rich TranslationResult with multiple translation
  /// styles (literal, natural, poetic) and cultural notes.
  Future<TranslationResult> translatePunjabiToEnglishDetailed(String line) async {
    // Initialize engine if needed
    if (!_punjabiEngineInitialized) {
      await initializePunjabiEngine();
    }

    return await _punjabiEngine.translateLine(line);
  }

  /// Translate multiple lines and get detailed results
  Future<List<TranslationResult>> translatePunjabiLyricsDetailed(List<String> lines) async {
    // Initialize engine if needed
    if (!_punjabiEngineInitialized) {
      await initializePunjabiEngine();
    }

    return await _punjabiEngine.translateLines(lines);
  }

  /// Check if text contains Gurmukhi script characters
  bool _containsGurmukhiScript(String text) {
    // Gurmukhi Unicode range: U+0A00 to U+0A7F
    final gurmukhiPattern = RegExp(r'[\u0A00-\u0A7F]');
    return gurmukhiPattern.hasMatch(text);
  }

  /// Detect the language of text
  Future<String> detectLanguage(String text) async {
    if (text.trim().isEmpty) {
      throw Exception('Text for language detection cannot be empty');
    }

    try {
      final response = await _dio.post(
        '/detect',
        queryParameters: {
          'key': _apiKey,
          'q': text,
        },
      );

      final detections = response.data['data']['detections'] as List<dynamic>;
      if (detections.isEmpty) {
        throw Exception('Could not detect language');
      }

      final firstDetection = detections.first as List<dynamic>;
      final detection = firstDetection.first as Map<String, dynamic>;
      
      return detection['language'] as String;
    } on DioException catch (e) {
      throw Exception('Failed to detect language: ${e.message}');
    } catch (e) {
      throw Exception('Failed to detect language: $e');
    }
  }

  /// Check if text is in Punjabi
  Future<bool> isPunjabi(String text) async {
    try {
      final language = await detectLanguage(text);
      return language == 'pa';
    } catch (e) {
      // If detection fails, assume it might be Punjabi
      return false;
    }
  }
}
