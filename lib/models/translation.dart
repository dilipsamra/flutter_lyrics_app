/// Model representing translated text
class Translation {
  final String originalText;
  final String translatedText;
  final String sourceLanguage;
  final String targetLanguage;
  final String? detailedSource; // Detailed source: 'cache', 'glossary', 'gpt-fallback', etc.

  Translation({
    required this.originalText,
    required this.translatedText,
    required this.sourceLanguage,
    required this.targetLanguage,
    this.detailedSource,
  });

  /// Create Translation from Google Translate API response
  factory Translation.fromGoogleJson(
    Map<String, dynamic> json,
    String originalText,
  ) {
    final translations = json['data']['translations'] as List<dynamic>;
    final firstTranslation = translations.first as Map<String, dynamic>;
    
    String rawTranslatedText = firstTranslation['translatedText'] as String;
    
    // Decode HTML entities and format the text properly
    String decodedText = _decodeHtmlEntities(rawTranslatedText);

    return Translation(
      originalText: originalText,
      translatedText: decodedText,
      sourceLanguage: firstTranslation['detectedSourceLanguage'] as String? ?? 'unknown',
      targetLanguage: 'en',
    );
  }

  /// Decode HTML entities from Google Translate response
  static String _decodeHtmlEntities(String text) {
    String decoded = text
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&#x27;', "'")
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&#x2F;', '/')
        .replaceAll('&#47;', '/')
        .replaceAll('&apos;', "'");
    
    // Preserve line breaks
    decoded = decoded
        .replaceAll('<br>', '\n')
        .replaceAll('<br/>', '\n')
        .replaceAll('<br />', '\n')
        .replaceAll('\\n', '\n');
    
    return decoded;
  }

  /// Check if translation is empty
  bool get isEmpty => translatedText.trim().isEmpty;

  @override
  String toString() => 'Translation from $sourceLanguage to $targetLanguage';
}
