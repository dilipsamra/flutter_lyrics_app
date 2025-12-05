import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/translation.dart';

/// Service for translating text using Google Cloud Translation API
class TranslationService {
  final Dio _dio;

  TranslationService() : _dio = Dio(BaseOptions(
    baseUrl: 'https://translation.googleapis.com/language/translate/v2',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));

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
      final response = await _dio.post(
        '',
        queryParameters: {
          'key': _apiKey,
          'q': text,
          'target': 'en',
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

  /// Translate Punjabi text to English
  Future<Translation> translatePunjabiToEnglish(String text) async {
    return translateToEnglish(text, sourceLanguage: 'pa');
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
