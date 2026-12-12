import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/services/punjabi_translation/romanization_normalizer.dart';

void main() {
  late RomanizationNormalizer normalizer;

  setUp(() {
    normalizer = RomanizationNormalizer();
  });

  group('RomanizationNormalizer - Word Normalization', () {
    test('normalizes pronoun variations correctly', () {
      expect(normalizer.normalizeWord('menu'), 'mainu');
      expect(normalizer.normalizeWord('mennu'), 'mainu');
      expect(normalizer.normalizeWord('minu'), 'mainu');
      expect(normalizer.normalizeWord('manu'), 'mainu');
    });

    test('normalizes "you" variations correctly', () {
      expect(normalizer.normalizeWord('tu'), 'tú');
      expect(normalizer.normalizeWord('too'), 'tú');
      expect(normalizer.normalizeWord('toon'), 'tú');
    });

    test('normalizes possessive variations correctly', () {
      expect(normalizer.normalizeWord('tera'), 'tere');
      expect(normalizer.normalizeWord('teri'), 'tere');
      expect(normalizer.normalizeWord('mera'), 'mere');
      expect(normalizer.normalizeWord('meri'), 'mere');
    });

    test('normalizes verb variations correctly', () {
      expect(normalizer.normalizeWord('kehndi'), 'kehdi');
      expect(normalizer.normalizeWord('kahdi'), 'kehdi');
      expect(normalizer.normalizeWord('kendi'), 'kehdi');
    });

    test('normalizes negation variations correctly', () {
      expect(normalizer.normalizeWord('naa'), 'na');
      expect(normalizer.normalizeWord('nahi'), 'na');
      expect(normalizer.normalizeWord('nahin'), 'na');
      expect(normalizer.normalizeWord('nai'), 'na');
    });

    test('normalizes common nouns correctly', () {
      expect(normalizer.normalizeWord('yaar'), 'yar');
      expect(normalizer.normalizeWord('yaara'), 'yar');
      expect(normalizer.normalizeWord('jatta'), 'jatt');
      expect(normalizer.normalizeWord('jatti'), 'jatt');
    });

    test('handles case insensitivity', () {
      expect(normalizer.normalizeWord('MENU'), 'mainu');
      expect(normalizer.normalizeWord('Menu'), 'mainu');
      expect(normalizer.normalizeWord('MeNu'), 'mainu');
    });

    test('removes punctuation', () {
      expect(normalizer.normalizeWord('menu,'), 'mainu');
      expect(normalizer.normalizeWord('menu.'), 'mainu');
      expect(normalizer.normalizeWord('menu!'), 'mainu');
      expect(normalizer.normalizeWord('menu?'), 'mainu');
    });

    test('handles words not in variant map', () {
      final result = normalizer.normalizeWord('unknown');
      expect(result, 'unknown');
    });

    test('handles empty string', () {
      expect(normalizer.normalizeWord(''), '');
    });
  });

  group('RomanizationNormalizer - Line Normalization', () {
    test('normalizes complete line correctly', () {
      final input = 'menu tera pyaar ho gaya';
      final result = normalizer.normalizeLine(input);
      // Expected: mainu tere pyaar hoi
      expect(result.contains('mainu'), true);
      expect(result.contains('tere'), true);
      expect(result.contains('pyaar'), true);
    });

    test('preserves word order in line', () {
      final input = 'tu kinna sohna hai';
      final result = normalizer.normalizeLine(input);
      final words = result.split(' ');
      expect(words.length, 4);
    });

    test('handles empty line', () {
      expect(normalizer.normalizeLine(''), '');
      expect(normalizer.normalizeLine('   '), '');
    });

    test('handles line with multiple spaces', () {
      final input = 'menu    tera    pyaar';
      final result = normalizer.normalizeLine(input);
      // Should normalize spacing
      expect(result.split(RegExp(r'\s+')).length, 3);
    });
  });

  group('RomanizationNormalizer - Multiple Lines', () {
    test('normalizes multiple lines correctly', () {
      final lines = [
        'menu tera pyaar ho gaya',
        'tu kinna sohna hai',
        'yaar mera',
      ];
      final results = normalizer.normalizeLines(lines);
      
      expect(results.length, 3);
      expect(results[0].contains('mainu'), true);
      expect(results[1].contains('tú'), true);
      expect(results[2].contains('yar'), true);
    });

    test('handles empty lines in list', () {
      final lines = ['menu tera', '', 'yaar mera'];
      final results = normalizer.normalizeLines(lines);
      
      expect(results.length, 3);
      expect(results[1], '');
    });
  });

  group('RomanizationNormalizer - Utility Methods', () {
    test('hasKnownVariants returns true for known words', () {
      expect(normalizer.hasKnownVariants('menu'), true);
      expect(normalizer.hasKnownVariants('tera'), true);
      expect(normalizer.hasKnownVariants('yaar'), true);
    });

    test('hasKnownVariants returns false for unknown words', () {
      expect(normalizer.hasKnownVariants('unknown'), false);
      expect(normalizer.hasKnownVariants('xyz'), false);
    });

    test('getCanonicalForm returns correct canonical form', () {
      expect(normalizer.getCanonicalForm('menu'), 'mainu');
      expect(normalizer.getCanonicalForm('tera'), 'tere');
      expect(normalizer.getCanonicalForm('yaar'), 'yar');
    });

    test('getCanonicalForm returns null for unknown words', () {
      expect(normalizer.getCanonicalForm('unknown'), null);
    });

    test('knownWords returns list of variants', () {
      final words = normalizer.knownWords;
      expect(words, isNotEmpty);
      expect(words.contains('menu'), true);
      expect(words.contains('tera'), true);
    });

    test('getStats returns valid statistics', () {
      final stats = normalizer.getStats();
      expect(stats['totalVariants'], greaterThan(0));
      expect(stats['phoneticRules'], greaterThan(0));
      expect(stats['uniqueCanonicalForms'], greaterThan(0));
    });
  });

  group('RomanizationNormalizer - Edge Cases', () {
    test('handles single character words', () {
      final result = normalizer.normalizeWord('a');
      expect(result, isNotNull);
    });

    test('handles very long words', () {
      final longWord = 'verylongwordthatdoesnotexist';
      final result = normalizer.normalizeWord(longWord);
      expect(result, longWord);
    });

    test('handles special characters in middle of word', () {
      final result = normalizer.normalizeWord('me-nu');
      expect(result, isNotNull);
    });

    test('handles numbers in text', () {
      final result = normalizer.normalizeWord('menu123');
      expect(result, isNotNull);
    });
  });
}
