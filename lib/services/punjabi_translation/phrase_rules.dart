import '../../models/translation_result.dart';

/// Pattern-based translation rules for common Punjabi lyric phrases
/// 
/// Uses regex-based matching to recognize and translate common expressions,
/// idioms, and sentence structures found in Punjabi songs.
class PhraseRules {
  /// List of translation rules with patterns and translations
  static final List<PhraseRule> _rules = [
    // Romantic expressions
    PhraseRule(
      pattern: r'tere\s+(naal|nal)',
      literalTranslation: 'with you',
      naturalTranslation: 'with you',
      poeticTranslation: 'by your side',
      culturalNote: null,
    ),
    
    PhraseRule(
      pattern: r'(mainu|menu|mennu)\s+pyaar\s+(ho\s+gaya|hogya|hoyi)',
      literalTranslation: 'to me love happened',
      naturalTranslation: 'I fell in love',
      poeticTranslation: 'I\'ve fallen for you',
      culturalNote: null,
    ),
    
    PhraseRule(
      pattern: r'tere\s+bina',
      literalTranslation: 'without you',
      naturalTranslation: 'without you',
      poeticTranslation: 'in your absence',
      culturalNote: null,
    ),
    
    PhraseRule(
      pattern: r'dil\s+(toh|ton|di)',
      literalTranslation: 'of heart',
      naturalTranslation: 'from the heart',
      poeticTranslation: 'with all my heart',
      culturalNote: null,
    ),
    
    PhraseRule(
      pattern: r'(akh|akhan|ankh|ankhon)\s+(naal|nal)',
      literalTranslation: 'with eyes',
      naturalTranslation: 'with eyes',
      poeticTranslation: 'through my gaze',
      culturalNote: null,
    ),
    
    PhraseRule(
      pattern: r'nazar\s+(na|nai|nahi)\s+(lahndi|lehndi|lendi)',
      literalTranslation: 'eyes not turn away',
      naturalTranslation: 'can\'t look away',
      poeticTranslation: 'my eyes are drawn to you',
      culturalNote: null,
    ),
    
    // Jatt/Gabru expressions (cultural identity)
    PhraseRule(
      pattern: r'(jatt|jatta)\s+(da|di)',
      literalTranslation: 'farmer\'s',
      naturalTranslation: 'the jatt\'s',
      poeticTranslation: 'a proud man\'s',
      culturalNote: 'Jatt represents Punjabi masculine pride and rural heritage',
    ),
    
    PhraseRule(
      pattern: r'(gabru|gabbru)\s+(da|di)',
      literalTranslation: 'young man\'s',
      naturalTranslation: 'the young guy\'s',
      poeticTranslation: 'a handsome youth\'s',
      culturalNote: null,
    ),
    
    // Common negations
    PhraseRule(
      pattern: r'(na|nai|nahi|nahin)\s+(koi|koe)',
      literalTranslation: 'not anyone',
      naturalTranslation: 'no one',
      poeticTranslation: 'nobody',
      culturalNote: null,
    ),
    
    PhraseRule(
      pattern: r'(kadi|kadhi)\s+(na|nai|nahi)',
      literalTranslation: 'ever not',
      naturalTranslation: 'never',
      poeticTranslation: 'not ever',
      culturalNote: null,
    ),
    
    // Emotional states
    PhraseRule(
      pattern: r'russi\s+(ho\s+gayi|hogyi|hoyi)',
      literalTranslation: 'angry became',
      naturalTranslation: 'got upset',
      poeticTranslation: 'became distant',
      culturalNote: 'Russi often refers to romantic sulking or playful upset',
    ),
    
    PhraseRule(
      pattern: r'pagal\s+(ho\s+gaya|hogya|hoyi)',
      literalTranslation: 'crazy became',
      naturalTranslation: 'went crazy',
      poeticTranslation: 'lost my mind',
      culturalNote: null,
    ),
    
    // Time references
    PhraseRule(
      pattern: r'(rat|raat)\s+(din|dín)',
      literalTranslation: 'night day',
      naturalTranslation: 'night and day',
      poeticTranslation: 'day and night',
      culturalNote: null,
    ),
    
    PhraseRule(
      pattern: r'(rat|raat)\s+(bhar|var)',
      literalTranslation: 'night full',
      naturalTranslation: 'all night long',
      poeticTranslation: 'throughout the night',
      culturalNote: null,
    ),
    
    // Village/City contrast
    PhraseRule(
      pattern: r'(pind|pindh)\s+(da|di)',
      literalTranslation: 'village\'s',
      naturalTranslation: 'from the village',
      poeticTranslation: 'of my homeland',
      culturalNote: 'Pind represents roots, authenticity, and rural identity',
    ),
    
    // Party/Celebration phrases
    PhraseRule(
      pattern: r'(nach|naach)\s+(le|lai)',
      literalTranslation: 'dance take',
      naturalTranslation: 'let\'s dance',
      poeticTranslation: 'come dance',
      culturalNote: null,
    ),
    
    PhraseRule(
      pattern: r'(sharab|sharabi)\s+(nasha|nashey?)',
      literalTranslation: 'alcohol intoxication',
      naturalTranslation: 'drunk on liquor',
      poeticTranslation: 'intoxicated by spirits',
      culturalNote: 'Common in party songs, can also be metaphorical',
    ),
    
    PhraseRule(
      pattern: r'(yaad|yad)\s+(aundi|aaundi|aandi)',
      literalTranslation: 'memory comes',
      naturalTranslation: 'I remember',
      poeticTranslation: 'memories flood back',
      culturalNote: null,
    ),
    
    // Common questions
    PhraseRule(
      pattern: r'(ki|kee)\s+(hoya|hoiya|hogya)',
      literalTranslation: 'what happened',
      naturalTranslation: 'what happened',
      poeticTranslation: 'what\'s the matter',
      culturalNote: null,
    ),
    
    PhraseRule(
      pattern: r'(kina|kitna|kinna)\s+(pyaar|pyar)',
      literalTranslation: 'how much love',
      naturalTranslation: 'how much love',
      poeticTranslation: 'such deep love',
      culturalNote: null,
    ),
    
    // Comparisons/Similes
    PhraseRule(
      pattern: r'(chand|chaand)\s+(varga|warga)',
      literalTranslation: 'moon like',
      naturalTranslation: 'like the moon',
      poeticTranslation: 'as radiant as moonlight',
      culturalNote: 'Moon is a common romantic metaphor',
    ),
    
    PhraseRule(
      pattern: r'(taare|tare)\s+(varga|warga)',
      literalTranslation: 'stars like',
      naturalTranslation: 'like stars',
      poeticTranslation: 'as bright as stars',
      culturalNote: null,
    ),
    
    // Religious/Spiritual
    PhraseRule(
      pattern: r'(rab|rabb)\s+(di|da)',
      literalTranslation: 'God\'s',
      naturalTranslation: 'God\'s',
      poeticTranslation: 'divine',
      culturalNote: null,
    ),
    
    PhraseRule(
      pattern: r'(rab|rabb)\s+(jaane|jane)',
      literalTranslation: 'God knows',
      naturalTranslation: 'God knows',
      poeticTranslation: 'only heaven knows',
      culturalNote: null,
    ),
    
    // TODO: Add more phrase patterns based on actual song corpus
  ];

  /// Try to match and translate a line using phrase rules
  /// Returns null if no rules match
  TranslationResult? tryMatch(String normalizedLine) {
    if (normalizedLine.trim().isEmpty) {
      return null;
    }

    // Try each rule in order
    for (final rule in _rules) {
      final regex = RegExp(rule.pattern, caseSensitive: false);
      if (regex.hasMatch(normalizedLine)) {
        // Calculate confidence based on coverage
        final matchLength = regex.firstMatch(normalizedLine)?.group(0)?.length ?? 0;
        final totalLength = normalizedLine.length;
        final coverage = matchLength / totalLength;
        
        return TranslationResult(
          originalText: normalizedLine,
          literalTranslation: rule.literalTranslation,
          naturalTranslation: rule.naturalTranslation,
          poeticTranslation: rule.poeticTranslation,
          culturalNotes: rule.culturalNote,
          source: 'rule-based',
          confidence: coverage,
          wordsTranslated: normalizedLine.split(RegExp(r'\s+')).length,
          totalWords: normalizedLine.split(RegExp(r'\s+')).length,
        );
      }
    }

    return null;
  }

  /// Get all available patterns (for debugging/testing)
  List<String> get patterns => _rules.map((r) => r.pattern).toList();

  /// Get number of rules
  int get ruleCount => _rules.length;
}

/// Data class representing a single phrase translation rule
class PhraseRule {
  final String pattern;
  final String literalTranslation;
  final String naturalTranslation;
  final String poeticTranslation;
  final String? culturalNote;

  const PhraseRule({
    required this.pattern,
    required this.literalTranslation,
    required this.naturalTranslation,
    required this.poeticTranslation,
    this.culturalNote,
  });
}
