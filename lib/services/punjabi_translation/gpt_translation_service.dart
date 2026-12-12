import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../models/translation_result.dart';

/// Service for translating Punjabi lyrics using OpenAI GPT
/// 
/// Provides natural, context-aware translations optimized for song lyrics
class GptTranslationService {
  final Dio _dio;
  
  GptTranslationService()
      : _dio = Dio(BaseOptions(
          baseUrl: 'https://api.openai.com/v1',
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
        ));

  String get _apiKey {
    final key = dotenv.env['OPENAI_API_KEY'];
    if (key == null || key.isEmpty || key == 'your_openai_api_key_here') {
      throw Exception('OpenAI API key not found or not configured in .env file');
    }
    return key;
  }

  /// Translate a single line of romanized Punjabi to English
  Future<TranslationResult> translateLine(String line) async {
    if (line.trim().isEmpty) {
      return TranslationResult(
        originalText: line,
        literalTranslation: '',
        naturalTranslation: '',
        poeticTranslation: '',
        culturalNotes: null,
        source: 'gpt-fallback',
        confidence: 1.0,
        wordsTranslated: 0,
        totalWords: 0,
      );
    }

    try {
      final prompt = _buildPrompt(line);
      
      final response = await _dio.post(
        '/chat/completions',
        options: Options(
          headers: {
            'Authorization': 'Bearer $_apiKey',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'model': 'gpt-3.5-turbo',  // 96% cheaper than GPT-4! Change to 'gpt-4' for better quality if needed
          'messages': [
            {
              'role': 'system',
              'content': 'You are an expert translator specializing in Punjabi song lyrics. You provide natural, poetic translations that capture both meaning and emotion.',
            },
            {
              'role': 'user',
              'content': prompt,
            },
          ],
          'temperature': 0.3,  // Lower temperature for more consistent translations
          'max_tokens': 500,
        },
      );

      final content = response.data['choices'][0]['message']['content'] as String;
      return _parseGptResponse(line, content);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception('Invalid OpenAI API key');
      } else if (e.response?.statusCode == 429) {
        throw Exception('OpenAI API rate limit exceeded');
      }
      throw Exception('GPT translation failed: ${e.message}');
    } catch (e) {
      throw Exception('GPT translation failed: $e');
    }
  }

  /// Translate multiple lines of romanized Punjabi
  Future<List<TranslationResult>> translateLines(List<String> lines) async {
    final results = <TranslationResult>[];
    
    for (final line in lines) {
      try {
        final result = await translateLine(line);
        results.add(result);
      } catch (e) {
        // On error, add a fallback result
        results.add(TranslationResult(
          originalText: line,
          literalTranslation: line,
          naturalTranslation: line,
          poeticTranslation: line,
          culturalNotes: 'Translation failed: $e',
          source: 'gpt-fallback-error',
          confidence: 0.0,
          wordsTranslated: 0,
          totalWords: line.split(' ').length,
        ));
      }
    }
    
    return results;
  }

  /// Build the prompt for GPT translation
  String _buildPrompt(String line) {
    return '''Translate this romanized Punjabi song lyric to English. Provide three versions:

ORIGINAL: $line

Provide your response in this EXACT format:
LITERAL: [word-for-word translation]
NATURAL: [natural English that sounds like something someone would actually say]
POETIC: [lyrical translation that maintains the poetic feel]
CULTURAL: [any cultural context or notes, or "None" if not applicable]

Example format:
LITERAL: to me love happened
NATURAL: I fell in love
POETIC: I've fallen for you
CULTURAL: "Pyaar ho gaya" is a common expression in romantic songs

Now translate the line above:''';
  }

  /// Parse GPT response into TranslationResult
  TranslationResult _parseGptResponse(String originalText, String gptResponse) {
    String literal = originalText;
    String natural = originalText;
    String poetic = originalText;
    String? cultural;

    try {
      // Parse the response
      final literalMatch = RegExp(r'LITERAL:\s*(.+?)(?=\n|$)', multiLine: true, caseSensitive: false)
          .firstMatch(gptResponse);
      final naturalMatch = RegExp(r'NATURAL:\s*(.+?)(?=\n|$)', multiLine: true, caseSensitive: false)
          .firstMatch(gptResponse);
      final poeticMatch = RegExp(r'POETIC:\s*(.+?)(?=\n|$)', multiLine: true, caseSensitive: false)
          .firstMatch(gptResponse);
      final culturalMatch = RegExp(r'CULTURAL:\s*(.+?)(?=\n|$)', multiLine: true, caseSensitive: false)
          .firstMatch(gptResponse);

      if (literalMatch != null) {
        literal = literalMatch.group(1)!.trim();
      }
      if (naturalMatch != null) {
        natural = naturalMatch.group(1)!.trim();
      }
      if (poeticMatch != null) {
        poetic = poeticMatch.group(1)!.trim();
      }
      if (culturalMatch != null) {
        final culturalText = culturalMatch.group(1)!.trim();
        if (culturalText.toLowerCase() != 'none' && culturalText.isNotEmpty) {
          cultural = culturalText;
        }
      }
    } catch (e) {
      // If parsing fails, use the whole response as natural translation
      natural = gptResponse.trim();
    }

    final wordCount = originalText.split(RegExp(r'\s+')).length;

    return TranslationResult(
      originalText: originalText,
      literalTranslation: literal,
      naturalTranslation: natural,
      poeticTranslation: poetic,
      culturalNotes: cultural,
      source: 'gpt-fallback',
      confidence: 1.0,  // GPT translations are considered high confidence
      wordsTranslated: wordCount,
      totalWords: wordCount,
    );
  }
}
