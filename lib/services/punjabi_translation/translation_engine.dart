import 'dart:convert';
import 'package:flutter/services.dart';
import '../../models/translation_result.dart';
import '../translation_cache_service.dart';
import 'romanization_normalizer.dart';
import 'phrase_rules.dart';
import 'gpt_translation_service.dart';

/// Main Punjabi translation engine
/// 
/// Orchestrates the translation process:
/// 1. Normalize romanization
/// 2. Try phrase rules
/// 3. Fall back to glossary lookup
/// 4. Fall back to GPT if needed (optional)
class PunjabiTranslationEngine {
  final RomanizationNormalizer _normalizer;
  final PhraseRules _phraseRules;
  final GptTranslationService? _gptService;
  final TranslationCacheService _cacheService;
  Map<String, dynamic>? _glossary;
  bool _isInitialized = false;
  
  /// Configuration
  final bool enableGptFallback;
  final double gptFallbackThreshold;

  PunjabiTranslationEngine({
    this.enableGptFallback = false,
    this.gptFallbackThreshold = 0.8, // Trigger GPT if <80% words translated
  })  : _normalizer = RomanizationNormalizer(),
        _phraseRules = PhraseRules(),
        _gptService = enableGptFallback ? GptTranslationService() : null,
        _cacheService = TranslationCacheService();

  /// Initialize the engine (load glossary)
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      // Load glossary from assets
      final glossaryJson = await rootBundle.loadString(
        'assets/punjabi_translation/punjabi_glossary.json',
      );
      _glossary = json.decode(glossaryJson) as Map<String, dynamic>;
      _isInitialized = true;
    } catch (e) {
      throw Exception('Failed to load Punjabi glossary: $e');
    }
  }

  /// Translate a single line of Punjabi lyrics
  Future<TranslationResult> translateLine(String line) async {
    if (!_isInitialized) {
      await initialize();
    }

    if (line.trim().isEmpty) {
      return TranslationResult.empty(line);
    }

    // Step 0: Check cache FIRST (massive cost savings!)
    final cached = await _cacheService.getTranslation(line);
    if (cached != null) {
      return cached; // Return cached result immediately
    }

    // Step 1: Normalize romanization
    final normalizedLine = _normalizer.normalizeLine(line);

    // Step 2: Try phrase rules
    // Phrase rules see the normalized line; report the caller's text.
    final phraseResult =
        _phraseRules.tryMatch(normalizedLine)?.copyWith(originalText: line);
    if (phraseResult != null) {
      await _cacheService.saveTranslation(phraseResult, apiCost: 0.0);
      return phraseResult;
    }

    // Step 3: Word-by-word glossary lookup
    final glossaryResult = _translateWithGlossary(line, normalizedLine);
    
    // Step 4: Check if GPT fallback is needed
    if (enableGptFallback && glossaryResult.coveragePercentage < (gptFallbackThreshold * 100)) {
      final gptResult = await _fallbackToGpt(line, glossaryResult);
      // Only cache genuine GPT output. Failed fallbacks return a degraded
      // glossary result; caching it would serve it forever as 'cache'.
      if (gptResult.source == 'gpt-fallback') {
        await _cacheService.saveTranslation(gptResult, apiCost: 0.02);
      }
      return gptResult;
    }

    // Glossary output is cheap to recompute and often incomplete, so it is
    // not cached (cached entries are reported as confidence 1.0).
    return glossaryResult;
  }

  /// Translate multiple lines (full lyrics)
  Future<List<TranslationResult>> translateLines(List<String> lines) async {
    final results = <TranslationResult>[];
    for (final line in lines) {
      results.add(await translateLine(line));
    }
    return results;
  }

  /// Translate using glossary (word-by-word)
  TranslationResult _translateWithGlossary(String originalLine, String normalizedLine) {
    final words = normalizedLine.split(RegExp(r'\s+'));
    final literalParts = <String>[];
    final contextParts = <String>[];
    final culturalNotes = <String>[];
    int translatedCount = 0;

    for (final word in words) {
      if (word.isEmpty) continue;

      final entry = _glossary?[word] as Map<String, dynamic>?;
      
      if (entry != null) {
        // Take only the first alternative before comma for cleaner translations
        final literal = entry['literal'] as String;
        final context = entry['context'] as String;
        
        // Parse context: "yours, of you" → "yours" (first alternative only)
        final primaryContext = context.contains(',') 
            ? context.split(',')[0].trim() 
            : context;
        
        literalParts.add(literal);
        contextParts.add(primaryContext);  // Use primary context only
        translatedCount++;
        
        // Collect cultural notes
        final note = entry['notes'] as String?;
        if (note != null && note.contains('Cultural:')) {
          culturalNotes.add(note);
        }
      } else {
        // Word not found in glossary
        literalParts.add(word);
        contextParts.add(word);
      }
    }

    // Build translations
    final literal = literalParts.join(' ');
    final natural = _naturalizeTranslation(contextParts);
    final poetic = _poeticizeTranslation(contextParts);
    
    final coverage = words.isEmpty ? 0.0 : translatedCount / words.length;
    
    return TranslationResult(
      originalText: originalLine,
      literalTranslation: literal,
      naturalTranslation: natural,
      poeticTranslation: poetic,
      culturalNotes: culturalNotes.isEmpty ? null : culturalNotes.join('\n'),
      source: 'glossary',
      confidence: coverage,
      wordsTranslated: translatedCount,
      totalWords: words.length,
    );
  }

  /// Convert glossary translation to more natural English
  String _naturalizeTranslation(List<String> parts) {
    // TODO: Add grammar rules to improve naturalness
    // For now, just join and capitalize
    if (parts.isEmpty) return '';
    
    String result = parts.join(' ');
    
    // Basic capitalization
    if (result.isNotEmpty) {
      result = result[0].toUpperCase() + result.substring(1);
    }
    
    return result;
  }

  /// Convert to more poetic/lyrical translation
  String _poeticizeTranslation(List<String> parts) {
    // TODO: Add poetic transformations
    // For now, similar to natural but could be enhanced
    return _naturalizeTranslation(parts);
  }

  /// Fallback to GPT for translation
  Future<TranslationResult> _fallbackToGpt(
    String originalText,
    TranslationResult glossaryResult,
  ) async {
    if (_gptService == null) {
      // GPT not enabled, return glossary result with note
      return glossaryResult.copyWith(
        source: 'glossary-incomplete',
        culturalNotes: '${glossaryResult.culturalNotes ?? ''}\nNote: GPT fallback not enabled',
      );
    }

    try {
      // Use GPT for natural translation
      return await _gptService!.translateLine(originalText);
    } catch (e) {
      // If GPT fails, return glossary result with error note
      return glossaryResult.copyWith(
        source: 'glossary-with-gpt-error',
        culturalNotes: '${glossaryResult.culturalNotes ?? ''}\nNote: GPT fallback failed: $e',
      );
    }
  }

  /// Lookup a single word in the glossary
  Map<String, dynamic>? lookupWord(String word) {
    if (!_isInitialized) {
      throw Exception('Engine not initialized. Call initialize() first.');
    }
    
    final normalized = _normalizer.normalizeWord(word);
    return _glossary?[normalized] as Map<String, dynamic>?;
  }

  /// Get glossary statistics
  Map<String, dynamic> getStats() {
    return {
      'initialized': _isInitialized,
      'glossarySize': _glossary?.length ?? 0,
      'phraseRules': _phraseRules.ruleCount,
      'normalizerStats': _normalizer.getStats(),
      'gptFallbackEnabled': enableGptFallback,
    };
  }

  /// Check if a word is in the glossary
  bool hasWord(String word) {
    if (!_isInitialized) return false;
    final normalized = _normalizer.normalizeWord(word);
    return _glossary?.containsKey(normalized) ?? false;
  }

  /// Get all words in glossary (for debugging/analysis)
  List<String> get glossaryWords {
    if (!_isInitialized || _glossary == null) return [];
    return _glossary!.keys.toList();
  }
}

/// Configuration for GPT fallback
class GptFallbackConfig {
  final String apiKey;
  final String model;
  final String baseUrl;
  
  const GptFallbackConfig({
    required this.apiKey,
    this.model = 'gpt-4',
    this.baseUrl = 'https://api.openai.com/v1',
  });
}

// TODO: Implement GPT integration
// Example method signature for future implementation:
// 
// Future<TranslationResult> _callGptApi(
//   String text,
//   GptFallbackConfig config,
// ) async {
//   final prompt = '''
//   Translate this romanized Punjabi lyric line to English.
//   Provide three versions:
//   1. Literal (word-for-word)
//   2. Natural (conversational)
//   3. Poetic (maintaining lyrical flow)
//   
//   Also note any cultural context.
//   
//   Romanized Punjabi: $text
//   ''';
//   
//   // Make API call...
//   // Parse response...
//   // Return TranslationResult...
// }
