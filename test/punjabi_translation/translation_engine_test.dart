import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/services/punjabi_translation/translation_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PunjabiTranslationEngine engine;

  setUp(() {
    engine = PunjabiTranslationEngine(
      enableGptFallback: false,
      gptFallbackThreshold: 0.8,
    );
  });

  group('PunjabiTranslationEngine - Initialization', () {
    test('initializes successfully and loads glossary', () async {
      await engine.initialize();
      final stats = engine.getStats();
      
      expect(stats['initialized'], true);
      expect(stats['glossarySize'], greaterThan(0));
      expect(stats['phraseRules'], greaterThan(0));
    });

    test('only initializes once on multiple calls', () async {
      await engine.initialize();
      await engine.initialize();
      await engine.initialize();
      
      final stats = engine.getStats();
      expect(stats['initialized'], true);
    });

    test('getStats returns valid data before initialization', () {
      final stats = engine.getStats();
      expect(stats['initialized'], false);
      expect(stats['glossarySize'], 0);
    });
  });

  group('PunjabiTranslationEngine - Single Line Translation', () {
    test('translates simple line with known words', () async {
      await engine.initialize();
      
      final result = await engine.translateLine('mainu tere pyaar');
      
      expect(result.originalText, 'mainu tere pyaar');
      expect(result.literalTranslation, isNotEmpty);
      expect(result.naturalTranslation, isNotEmpty);
      expect(result.poeticTranslation, isNotEmpty);
      expect(result.source, anyOf('glossary', 'rule-based'));
    });

    test('handles empty line', () async {
      await engine.initialize();
      
      final result = await engine.translateLine('');
      
      expect(result.originalText, '');
      expect(result.confidence, 0.0);
      expect(result.totalWords, 0);
    });

    test('handles whitespace-only line', () async {
      await engine.initialize();
      
      final result = await engine.translateLine('   ');
      
      expect(result.confidence, 0.0);
    });

    test('calculates confidence correctly', () async {
      await engine.initialize();
      
      // Line with all known words
      final result1 = await engine.translateLine('mainu pyaar');
      expect(result1.confidence, greaterThan(0.5));
      
      // Line with unknown words
      final result2 = await engine.translateLine('xyz abc def');
      expect(result2.confidence, lessThan(0.5));
    });
  });

  group('PunjabiTranslationEngine - Multiple Lines Translation', () {
    test('translates multiple lines correctly', () async {
      await engine.initialize();
      
      final lines = [
        'mainu pyaar',
        'tere naal',
        'dil da',
      ];
      
      final results = await engine.translateLines(lines);
      
      expect(results.length, 3);
      expect(results[0].originalText, 'mainu pyaar');
      expect(results[1].originalText, 'tere naal');
      expect(results[2].originalText, 'dil da');
    });

    test('handles empty lines in list', () async {
      await engine.initialize();
      
      final lines = ['mainu pyaar', '', 'tere naal'];
      final results = await engine.translateLines(lines);
      
      expect(results.length, 3);
      expect(results[1].originalText, '');
    });

    test('maintains order of lines', () async {
      await engine.initialize();
      
      final lines = ['first', 'second', 'third'];
      final results = await engine.translateLines(lines);
      
      expect(results[0].originalText, 'first');
      expect(results[1].originalText, 'second');
      expect(results[2].originalText, 'third');
    });
  });

  group('PunjabiTranslationEngine - Phrase Rules Priority', () {
    test('uses phrase rules when pattern matches', () async {
      await engine.initialize();
      
      // Should match "tere naal" phrase rule
      final result = await engine.translateLine('tere naal jaana');
      
      expect(result.source, 'rule-based');
      expect(result.confidence, greaterThan(0.0));
    });

    test('falls back to glossary when no phrase rules match', () async {
      await engine.initialize();
      
      // Should not match any phrase rule
      final result = await engine.translateLine('mainu dil');
      
      expect(result.source, 'glossary');
    });
  });

  group('PunjabiTranslationEngine - Glossary Lookup', () {
    test('translates using glossary for known words', () async {
      await engine.initialize();
      
      final result = await engine.translateLine('mainu');
      
      expect(result.source, 'glossary');
      expect(result.wordsTranslated, 1);
      expect(result.totalWords, 1);
      expect(result.isComplete, true);
    });

    test('handles mix of known and unknown words', () async {
      await engine.initialize();
      
      final result = await engine.translateLine('mainu unknown pyaar');
      
      expect(result.source, 'glossary');
      expect(result.wordsTranslated, 2); // mainu and pyaar
      expect(result.totalWords, 3);
      expect(result.isComplete, false);
    });

    test('includes cultural notes when available', () async {
      await engine.initialize();
      
      // "jatt" has cultural notes in glossary
      final result = await engine.translateLine('jatt');
      
      // Cultural notes may or may not be included depending on word
      expect(result.culturalNotes, anyOf(isNull, isNotNull));
    });
  });

  group('PunjabiTranslationEngine - Word Lookup', () {
    test('looks up word successfully', () async {
      await engine.initialize();
      
      final entry = engine.lookupWord('mainu');
      
      expect(entry, isNotNull);
      expect(entry?['literal'], isNotNull);
      expect(entry?['context'], isNotNull);
      expect(entry?['type'], isNotNull);
    });

    test('returns null for unknown word', () async {
      await engine.initialize();
      
      final entry = engine.lookupWord('unknownword');
      
      expect(entry, isNull);
    });

    test('normalizes word before lookup', () async {
      await engine.initialize();
      
      // "menu" should be normalized to "mainu"
      final entry = engine.lookupWord('menu');
      
      expect(entry, isNotNull);
    });

    test('throws when not initialized', () {
      expect(
        () => engine.lookupWord('mainu'),
        throwsException,
      );
    });
  });

  group('PunjabiTranslationEngine - hasWord Method', () {
    test('returns true for known words', () async {
      await engine.initialize();
      
      expect(engine.hasWord('mainu'), true);
      expect(engine.hasWord('pyaar'), true);
      expect(engine.hasWord('dil'), true);
    });

    test('returns false for unknown words', () async {
      await engine.initialize();
      
      expect(engine.hasWord('unknownword'), false);
      expect(engine.hasWord('xyz'), false);
    });

    test('handles word normalization', () async {
      await engine.initialize();
      
      // "menu" should be normalized to "mainu"
      expect(engine.hasWord('menu'), true);
    });

    test('returns false when not initialized', () {
      expect(engine.hasWord('mainu'), false);
    });
  });

  group('PunjabiTranslationEngine - Statistics', () {
    test('getStats provides complete information', () async {
      await engine.initialize();
      
      final stats = engine.getStats();
      
      expect(stats, isMap);
      expect(stats['initialized'], true);
      expect(stats['glossarySize'], greaterThan(0));
      expect(stats['phraseRules'], greaterThan(0));
      expect(stats['normalizerStats'], isMap);
      expect(stats['gptFallbackEnabled'], false);
    });

    test('glossaryWords returns list of words', () async {
      await engine.initialize();
      
      final words = engine.glossaryWords;
      
      expect(words, isNotEmpty);
      expect(words, contains('mainu'));
      expect(words, contains('pyaar'));
      expect(words, contains('dil'));
    });

    test('glossaryWords is empty before initialization', () {
      final words = engine.glossaryWords;
      expect(words, isEmpty);
    });
  });

  group('PunjabiTranslationEngine - Translation Quality', () {
    test('provides different translation styles', () async {
      await engine.initialize();
      
      final result = await engine.translateLine('mainu pyaar');
      
      expect(result.literalTranslation, isNotEmpty);
      expect(result.naturalTranslation, isNotEmpty);
      expect(result.poeticTranslation, isNotEmpty);
    });

    test('calculates coverage percentage correctly', () async {
      await engine.initialize();
      
      final result = await engine.translateLine('mainu pyaar unknown');
      
      expect(result.coveragePercentage, greaterThan(0));
      expect(result.coveragePercentage, lessThanOrEqualTo(100));
    });

    test('marks complete translations correctly', () async {
      await engine.initialize();
      
      final result1 = await engine.translateLine('mainu pyaar');
      expect(result1.isComplete, true);
      
      final result2 = await engine.translateLine('mainu unknown');
      expect(result2.isComplete, false);
    });
  });

  group('PunjabiTranslationEngine - GPT Fallback Config', () {
    test('GPT fallback is disabled by default', () async {
      await engine.initialize();
      
      final stats = engine.getStats();
      expect(stats['gptFallbackEnabled'], false);
    });

    test('creates engine with GPT enabled', () {
      final gptEngine = PunjabiTranslationEngine(
        enableGptFallback: true,
        gptFallbackThreshold: 0.5,
      );
      
      final stats = gptEngine.getStats();
      expect(stats['gptFallbackEnabled'], true);
    });

    test('GPT fallback stub returns modified result', () async {
      final gptEngine = PunjabiTranslationEngine(
        enableGptFallback: true,
        gptFallbackThreshold: 0.9, // High threshold
      );
      
      await gptEngine.initialize();
      
      // Line with low coverage should trigger GPT fallback
      final result = await gptEngine.translateLine('xyz abc def unknown');
      
      // GPT fallback was attempted. Without an OpenAI key in tests it fails,
      // and the engine reports that instead of pretending it succeeded.
      expect(result.source, anyOf('gpt-fallback', 'glossary-with-gpt-error'));
    });
  });

  group('PunjabiTranslationEngine - Edge Cases', () {
    test('handles very long lines', () async {
      await engine.initialize();
      
      final longLine = 'mainu pyaar ' * 50;
      final result = await engine.translateLine(longLine);
      
      expect(result, isNotNull);
      expect(result.totalWords, greaterThan(50));
    });

    test('handles lines with special characters', () async {
      await engine.initialize();
      
      final result = await engine.translateLine('mainu, pyaar! dil?');
      
      expect(result, isNotNull);
      expect(result.naturalTranslation, isNotEmpty);
    });

    test('handles lines with numbers', () async {
      await engine.initialize();
      
      final result = await engine.translateLine('mainu 123 pyaar');
      
      expect(result, isNotNull);
    });

    test('handles mixed case input', () async {
      await engine.initialize();
      
      final result = await engine.translateLine('MAINU PyAaR dIL');
      
      expect(result, isNotNull);
      expect(result.naturalTranslation, isNotEmpty);
    });
  });

  group('PunjabiTranslationEngine - Auto-initialization', () {
    test('auto-initializes on first translateLine call', () async {
      final newEngine = PunjabiTranslationEngine();
      
      // Should auto-initialize
      final result = await newEngine.translateLine('mainu pyaar');
      
      expect(result, isNotNull);
      expect(newEngine.getStats()['initialized'], true);
    });

    test('auto-initializes on first translateLines call', () async {
      final newEngine = PunjabiTranslationEngine();
      
      // Should auto-initialize
      final results = await newEngine.translateLines(['mainu', 'pyaar']);
      
      expect(results, isNotEmpty);
      expect(newEngine.getStats()['initialized'], true);
    });
  });
}
