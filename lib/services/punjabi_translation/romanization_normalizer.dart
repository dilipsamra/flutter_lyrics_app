/// Normalizes romanized Punjabi text to handle spelling variations
/// 
/// Romanized Punjabi has many spelling variations based on personal preference
/// and regional pronunciation. This normalizer maps common variants to canonical forms.
class RomanizationNormalizer {
  /// Mapping of common spelling variations to canonical form
  static const Map<String, String> _variantMap = {
    // Pronouns
    'menu': 'mainu',
    'mennu': 'mainu',
    'minu': 'mainu',
    'manu': 'mainu',
    
    'tu': 'tú',
    'too': 'tú',
    'toon': 'tú',
    
    'tere': 'tere',
    'tera': 'tere',
    'teri': 'tere',
    
    'mera': 'mere',
    'meri': 'mere',
    
    // Common verbs
    'kehndi': 'kehdi',
    'kahdi': 'kehdi',
    'kendi': 'kehdi',
    
    'hoyea': 'hoyi',
    'hoiya': 'hoyi',
    'hogaya': 'hoyi',
    'hogya': 'hoyi',
    
    'lage': 'lagde',
    'lagi': 'lagde',
    
    'naa': 'na',
    'nahi': 'na',
    'nahin': 'na',
    'nai': 'na',
    
    // Adjectives
    'kinna': 'kina',
    'kitna': 'kina',
    'kitne': 'kina',
    
    'sohna': 'sohne',
    'sohni': 'sohne',
    
    // Common nouns
    'yaar': 'yar',
    'yara': 'yar',
    'yaara': 'yar',
    
    'jatta': 'jatt',
    'jatti': 'jatt',
    
    'gabru': 'gabbrú',
    'gabbru': 'gabbrú',
    
    'kudi': 'kudí',
    'kudiyan': 'kudí',
    'kuriya': 'kudí',
    
    'dilbar': 'dil',
    'dilbara': 'dil',
    
    // Expressions
    'oye': 'oi',
    'oyee': 'oi',
    'oyye': 'oi',
    
    'ho': 'hoi',
    'hoe': 'hoi',
    
    've': 'vey',
    'vey': 'vey',
    
    // Emotions/States
    'russi': 'russi',
    'russia': 'russi',
    'russ': 'russi',
    
    'pyar': 'pyaar',
    'pyaar': 'pyaar',
    'piyar': 'pyaar',
    
    // Common prepositions
    'naal': 'nal',
    'nal': 'nal',
    'nalle': 'nal',
    
    'ton': 'toh',
    
    'de': 'di',
    'da': 'di',
    
    // Time/Aspect
    'raat': 'rat',
    'raath': 'rat',
    
    'din': 'dín',
    'dinne': 'dín',
    
    'kal': 'kall',
    'kall': 'kall',
    
    // Body/Physical
    'akhan': 'akh',
    'akkhan': 'akh',
    'akha': 'akh',
    'ankhon': 'akh',
    
    'nazar': 'nazar',
    'nazara': 'nazar',
    'najar': 'nazar',
    
    // Actions
    'vekh': 'dekh',
    'dekh': 'dekh',
    'dekhna': 'dekh',
    
    'sun': 'sunn',
    'sunn': 'sunn',
    'sunna': 'sunn',
    
    // TODO: Add more variants as needed based on actual song data
  };

  /// Phonetic variations (one letter replacements)
  static const Map<String, String> _phoneticReplacements = {
    'ph': 'f',  // "phir" -> "fir"
    'kh': 'k',  // Some dialects drop the aspiration
    'gh': 'g',
    'th': 't',
    'dh': 'd',
    'bh': 'b',
  };

  /// Normalize a single word
  String normalizeWord(String word) {
    if (word.isEmpty) return word;
    
    // Convert to lowercase for matching
    String normalized = word.toLowerCase().trim();
    
    // Remove common punctuation
    normalized = normalized.replaceAll(RegExp(r'[,.\?!;:"\-]+'), '');
    
    // Check if word exists in variant map
    if (_variantMap.containsKey(normalized)) {
      return _variantMap[normalized]!;
    }
    
    // Try phonetic replacements for words not in map
    String phonetic = normalized;
    _phoneticReplacements.forEach((pattern, replacement) {
      phonetic = phonetic.replaceAll(pattern, replacement);
    });
    
    // Check if phonetic version is in map
    if (_variantMap.containsKey(phonetic)) {
      return _variantMap[phonetic]!;
    }
    
    // Return normalized lowercase if no match found
    return normalized;
  }

  /// Normalize an entire line of text
  String normalizeLine(String line) {
    if (line.trim().isEmpty) return '';
    
    // Split into words while preserving structure
    List<String> words = line.split(RegExp(r'\s+'));
    List<String> normalized = words.map(normalizeWord).toList();
    
    return normalized.join(' ');
  }

  /// Normalize multiple lines (full lyrics)
  List<String> normalizeLines(List<String> lines) {
    return lines.map((line) => normalizeLine(line)).toList();
  }

  /// Check if a word has known variants
  bool hasKnownVariants(String word) {
    String normalized = word.toLowerCase().trim();
    return _variantMap.containsKey(normalized);
  }

  /// Get the canonical form of a word if it exists
  String? getCanonicalForm(String word) {
    String normalized = word.toLowerCase().trim();
    return _variantMap[normalized];
  }

  /// Get all known words in the normalizer
  List<String> get knownWords => _variantMap.keys.toList();

  /// Get statistics about normalization coverage
  Map<String, dynamic> getStats() {
    return {
      'totalVariants': _variantMap.length,
      'phoneticRules': _phoneticReplacements.length,
      'uniqueCanonicalForms': _variantMap.values.toSet().length,
    };
  }
}
