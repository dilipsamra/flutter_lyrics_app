/// Rich translation result model for Punjabi lyrics translation
/// 
/// Provides multiple translation styles to capture the nuances of lyrical content:
/// - Literal: Word-for-word translation
/// - Natural: Conversational English equivalent
/// - Poetic: Maintains lyrical flow and emotional tone
class TranslationResult {
  /// Original Punjabi text (romanized)
  final String originalText;
  
  /// Word-for-word translation
  final String literalTranslation;
  
  /// Natural conversational English
  final String naturalTranslation;
  
  /// Poetic/lyrical interpretation
  final String poeticTranslation;
  
  /// Cultural context notes (if applicable)
  final String? culturalNotes;
  
  /// Source of translation: "glossary", "rule-based", or "gpt-fallback"
  final String source;
  
  /// Confidence score (0.0 to 1.0) based on coverage
  final double confidence;
  
  /// Words that were successfully translated
  final int wordsTranslated;
  
  /// Total words in original text
  final int totalWords;

  TranslationResult({
    required this.originalText,
    required this.literalTranslation,
    required this.naturalTranslation,
    required this.poeticTranslation,
    this.culturalNotes,
    required this.source,
    required this.confidence,
    required this.wordsTranslated,
    required this.totalWords,
  });

  /// Calculate translation coverage percentage
  double get coveragePercentage => 
      totalWords > 0 ? (wordsTranslated / totalWords) * 100 : 0;

  /// Check if translation is complete
  bool get isComplete => wordsTranslated == totalWords;
  
  /// Check if translation required GPT fallback
  bool get usedGptFallback => source == 'gpt-fallback';

  /// Create a failed/empty translation result
  factory TranslationResult.empty(String originalText) {
    return TranslationResult(
      originalText: originalText,
      literalTranslation: originalText,
      naturalTranslation: originalText,
      poeticTranslation: originalText,
      culturalNotes: null,
      source: 'none',
      confidence: 0.0,
      wordsTranslated: 0,
      totalWords: originalText.trim().isEmpty
          ? 0
          : originalText.trim().split(RegExp(r'\s+')).length,
    );
  }

  /// Convert to JSON (for caching or storage)
  Map<String, dynamic> toJson() {
    return {
      'originalText': originalText,
      'literalTranslation': literalTranslation,
      'naturalTranslation': naturalTranslation,
      'poeticTranslation': poeticTranslation,
      'culturalNotes': culturalNotes,
      'source': source,
      'confidence': confidence,
      'wordsTranslated': wordsTranslated,
      'totalWords': totalWords,
    };
  }

  /// Create from JSON
  factory TranslationResult.fromJson(Map<String, dynamic> json) {
    return TranslationResult(
      originalText: json['originalText'] as String,
      literalTranslation: json['literalTranslation'] as String,
      naturalTranslation: json['naturalTranslation'] as String,
      poeticTranslation: json['poeticTranslation'] as String,
      culturalNotes: json['culturalNotes'] as String?,
      source: json['source'] as String,
      confidence: (json['confidence'] as num).toDouble(),
      wordsTranslated: json['wordsTranslated'] as int,
      totalWords: json['totalWords'] as int,
    );
  }

  @override
  String toString() {
    return 'TranslationResult(source: $source, coverage: ${coveragePercentage.toStringAsFixed(1)}%)';
  }

  /// Create a copy with updated fields
  TranslationResult copyWith({
    String? originalText,
    String? literalTranslation,
    String? naturalTranslation,
    String? poeticTranslation,
    String? culturalNotes,
    String? source,
    double? confidence,
    int? wordsTranslated,
    int? totalWords,
  }) {
    return TranslationResult(
      originalText: originalText ?? this.originalText,
      literalTranslation: literalTranslation ?? this.literalTranslation,
      naturalTranslation: naturalTranslation ?? this.naturalTranslation,
      poeticTranslation: poeticTranslation ?? this.poeticTranslation,
      culturalNotes: culturalNotes ?? this.culturalNotes,
      source: source ?? this.source,
      confidence: confidence ?? this.confidence,
      wordsTranslated: wordsTranslated ?? this.wordsTranslated,
      totalWords: totalWords ?? this.totalWords,
    );
  }
}
