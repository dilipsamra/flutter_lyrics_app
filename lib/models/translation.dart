/// Model representing translated text
class Translation {
  final String originalText;
  final String translatedText;
  final String sourceLanguage;
  final String targetLanguage;

  Translation({
    required this.originalText,
    required this.translatedText,
    required this.sourceLanguage,
    required this.targetLanguage,
  });

  /// Create Translation from Google Translate API response
  factory Translation.fromGoogleJson(
    Map<String, dynamic> json,
    String originalText,
  ) {
    final translations = json['data']['translations'] as List<dynamic>;
    final firstTranslation = translations.first as Map<String, dynamic>;

    return Translation(
      originalText: originalText,
      translatedText: firstTranslation['translatedText'] as String,
      sourceLanguage: firstTranslation['detectedSourceLanguage'] as String? ?? 'unknown',
      targetLanguage: 'en',
    );
  }

  /// Check if translation is empty
  bool get isEmpty => translatedText.trim().isEmpty;

  @override
  String toString() => 'Translation from $sourceLanguage to $targetLanguage';
}
