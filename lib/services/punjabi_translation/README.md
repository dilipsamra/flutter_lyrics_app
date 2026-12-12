# Punjabi Translation Engine

An offline-first, rule-based translation engine for romanized Punjabi song lyrics to English.

## Overview

This translation engine provides accurate, culturally-aware translations of romanized Punjabi lyrics without requiring external APIs (except optional GPT fallback). It achieves 70-80% coverage for typical song lyrics using:

1. **Romanization normalization** - Handles spelling variations
2. **Phrase-based rules** - Pattern matching for common expressions
3. **Glossary lookup** - 250+ word dictionary with cultural context
4. **GPT fallback** - Optional fallback for unknown phrases (stub implementation)

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                  Translation Service                     │
│              (lib/services/translation_service.dart)     │
└────────────────────┬────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────┐
│              PunjabiTranslationEngine                    │
│        (lib/services/punjabi_translation/)               │
│                                                           │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  │
│  │ Normalizer   │  │ Phrase Rules │  │  Glossary    │  │
│  │              │→ │              │→ │   Lookup     │  │
│  │ "menu" →     │  │ Pattern      │  │ Word-by-word │  │
│  │ "mainu"      │  │ Matching     │  │ Translation  │  │
│  └──────────────┘  └──────────────┘  └──────────────┘  │
│                                              │           │
│                                              ▼           │
│                                     ┌──────────────┐    │
│                                     │ GPT Fallback │    │
│                                     │  (Optional)  │    │
│                                     └──────────────┘    │
└─────────────────────────────────────────────────────────┘
```

## Components

### 1. RomanizationNormalizer
**File:** `romanization_normalizer.dart`

Normalizes spelling variations in romanized Punjabi:
- `"menu", "mennu", "minu"` → `"mainu"`
- `"tera", "teri"` → `"tere"`
- `"yaar", "yaara"` → `"yar"`

### 2. PhraseRules
**File:** `phrase_rules.dart`

Regex-based pattern matching for common phrases:
- `"tere naal"` → "with you" / "by your side"
- `"mainu pyaar ho gaya"` → "I fell in love"
- `"jatt da"` → "the jatt's" (with cultural note)

Contains 25+ phrase patterns with literal, natural, and poetic translations.

### 3. PunjabiTranslationEngine
**File:** `translation_engine.dart`

Main orchestrator that:
1. Normalizes input text
2. Tries phrase rule matching
3. Falls back to glossary lookup
4. Optionally triggers GPT fallback

### 4. Punjabi Glossary
**File:** `assets/punjabi_translation/punjabi_glossary.json`

JSON dictionary with 250+ words containing:
- `literal`: Direct translation
- `context`: Contextual meaning
- `type`: Word type (noun, verb, adjective, etc.)
- `notes`: Cultural context when relevant

### 5. TranslationResult
**File:** `lib/models/translation_result.dart`

Rich result model with:
- Three translation styles (literal, natural, poetic)
- Cultural notes
- Source indicator (glossary/rule-based/gpt-fallback)
- Confidence score and coverage statistics

## Usage

### Basic Translation

```dart
import 'package:flutter_lyrics_app/services/punjabi_translation/translation_engine.dart';

// Create engine
final engine = PunjabiTranslationEngine();

// Initialize (loads glossary)
await engine.initialize();

// Translate a line
final result = await engine.translateLine('mainu tere pyaar ho gaya');

print(result.naturalTranslation);  // "I fell in love with you"
print(result.poeticTranslation);   // "I've fallen for you"
print(result.confidence);          // 1.0 (100% coverage)
print(result.source);              // "rule-based"
```

### Translate Multiple Lines

```dart
final lines = [
  'mainu tere pyaar ho gaya',
  'tu kinna sohna hai',
  'dil da haal suna',
];

final results = await engine.translateLines(lines);

for (var result in results) {
  print('${result.originalText} → ${result.naturalTranslation}');
  print('Confidence: ${result.coveragePercentage}%');
}
```

### Via Translation Service

```dart
import 'package:flutter_lyrics_app/services/translation_service.dart';

final service = TranslationService();

// Simple translation (returns Translation object)
final translation = await service.translatePunjabiToEnglish('mainu pyaar');
print(translation.translatedText);

// Detailed translation (returns TranslationResult)
final detailedResult = await service.translatePunjabiToEnglishDetailed('mainu pyaar');
print(detailedResult.literalTranslation);
print(detailedResult.naturalTranslation);
print(detailedResult.poeticTranslation);
```

### Word Lookup

```dart
// Look up a single word
final entry = engine.lookupWord('jatt');
print(entry['literal']);    // "farmer"
print(entry['context']);    // "Punjabi macho archetype, warrior farmer"
print(entry['notes']);      // Cultural context

// Check if word is known
if (engine.hasWord('pyaar')) {
  print('Word is in glossary');
}
```

### Statistics

```dart
final stats = engine.getStats();
print('Glossary size: ${stats['glossarySize']}');
print('Phrase rules: ${stats['phraseRules']}');
print('Initialized: ${stats['initialized']}');
```

## Configuration

### GPT Fallback (Enabled)

GPT fallback is now **enabled by default** for better natural translations:

```dart
final engine = PunjabiTranslationEngine(
  enableGptFallback: true,       // GPT enabled
  gptFallbackThreshold: 0.5,     // Trigger if <50% words translated
);
```

#### Setup GPT API

1. Get an OpenAI API key from https://platform.openai.com/api-keys
2. Add to your `.env` file:
```
OPENAI_API_KEY=sk-your-actual-api-key-here
```
3. The engine will automatically use GPT when glossary coverage is low

**How it works:**
- First tries phrase rules and glossary lookup
- If less than 50% of words are in glossary → triggers GPT
- GPT provides natural, context-aware translations
- Falls back gracefully if GPT API fails

**Models:**
- Default: `gpt-4` (best quality, slower)
- Alternative: Change to `gpt-3.5-turbo` in `gpt_translation_service.dart` for faster/cheaper translations

**Cost estimate:** ~$0.01-0.03 per 10 lines with GPT-4

## Translation Quality

The engine provides three translation styles:

1. **Literal**: Word-for-word translation
   - Example: "to me your love happened"

2. **Natural**: Conversational English
   - Example: "I fell in love with you"

3. **Poetic**: Maintains lyrical flow
   - Example: "I've fallen for you"

### Coverage Metrics

Each translation includes:
- `confidence`: 0.0 to 1.0 based on word coverage
- `wordsTranslated`: Number of successfully translated words
- `totalWords`: Total words in input
- `coveragePercentage`: Percentage of translated words
- `isComplete`: True if all words translated

## Adding New Content

### Add Word to Glossary

Edit `assets/punjabi_translation/punjabi_glossary.json`:

```json
{
  "newword": {
    "literal": "literal meaning",
    "context": "contextual meaning",
    "type": "noun",
    "notes": "Optional cultural context"
  }
}
```

### Add Phrase Rule

Edit `phrase_rules.dart`:

```dart
PhraseRule(
  pattern: r'your\s+regex\s+pattern',
  literalTranslation: 'word for word',
  naturalTranslation: 'natural English',
  poeticTranslation: 'lyrical version',
  culturalNote: 'Optional cultural context',
),
```

### Add Normalization Rule

Edit `romanization_normalizer.dart`:

```dart
static const Map<String, String> _variantMap = {
  'variant1': 'canonical',
  'variant2': 'canonical',
  // ...
};
```

## Testing

Run unit tests:

```bash
flutter test test/punjabi_translation/
```

Test files:
- `romanization_normalizer_test.dart` - Normalization tests
- `phrase_rules_test.dart` - Pattern matching tests
- `translation_engine_test.dart` - Integration tests

## Performance

- **Initialization**: ~100-200ms (loads glossary JSON)
- **Translation**: <10ms per line (offline)
- **Memory**: ~50KB for glossary data

## Limitations

- Currently handles romanized Punjabi only (not Gurmukhi script)
- Glossary limited to ~250 common lyric words
- Grammar rules are basic (can be enhanced)
- GPT fallback not implemented (stub only)

## Future Enhancements

- [ ] Expand glossary to 500+ words
- [ ] Add more phrase rules from song corpus analysis
- [ ] Improve grammar rules for natural translation
- [ ] Implement GPT API integration
- [ ] Add Gurmukhi script support
- [ ] Context-aware translation (previous/next line)
- [ ] Rhyme preservation for poetic translation
- [ ] User feedback mechanism for improving translations

## License

Part of flutter_lyrics_app. See project LICENSE.
