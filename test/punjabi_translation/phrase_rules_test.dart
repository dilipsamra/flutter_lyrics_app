import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/services/punjabi_translation/phrase_rules.dart';
import 'package:flutter_lyrics_app/models/translation_result.dart';

void main() {
  late PhraseRules phraseRules;

  setUp(() {
    phraseRules = PhraseRules();
  });

  group('PhraseRules - Romantic Expressions', () {
    test('matches "tere naal" pattern', () {
      final result = phraseRules.tryMatch('tere naal jaana');
      expect(result, isNotNull);
      expect(result?.source, 'rule-based');
      expect(result?.naturalTranslation, contains('with you'));
    });

    test('matches "mainu pyaar ho gaya" pattern', () {
      final result = phraseRules.tryMatch('mainu pyaar ho gaya');
      expect(result, isNotNull);
      expect(result?.naturalTranslation, contains('fell in love'));
    });

    test('matches "tere bina" pattern', () {
      final result = phraseRules.tryMatch('tere bina kuch nahi');
      expect(result, isNotNull);
      expect(result?.naturalTranslation, contains('without you'));
    });

    test('matches "dil toh" pattern', () {
      final result = phraseRules.tryMatch('dil toh jaana');
      expect(result, isNotNull);
      expect(result?.naturalTranslation, contains('heart'));
    });
  });

  group('PhraseRules - Cultural Identity', () {
    test('matches "jatt da" pattern', () {
      final result = phraseRules.tryMatch('jatt da munda');
      expect(result, isNotNull);
      expect(result?.source, 'rule-based');
      expect(result?.culturalNotes, isNotNull);
      expect(result?.culturalNotes, contains('pride'));
    });

    test('matches "gabru da" pattern', () {
      final result = phraseRules.tryMatch('gabru da style');
      expect(result, isNotNull);
      expect(result?.naturalTranslation, contains('young guy'));
    });

    test('matches "pind da" pattern', () {
      final result = phraseRules.tryMatch('pind da yaar');
      expect(result, isNotNull);
      expect(result?.culturalNotes, isNotNull);
      expect(result?.culturalNotes, contains('roots'));
    });
  });

  group('PhraseRules - Emotional States', () {
    test('matches "russi ho gayi" pattern', () {
      final result = phraseRules.tryMatch('russi ho gayi');
      expect(result, isNotNull);
      expect(result?.naturalTranslation, contains('upset'));
      expect(result?.culturalNotes, isNotNull);
    });

    test('matches "pagal ho gaya" pattern', () {
      final result = phraseRules.tryMatch('pagal ho gaya');
      expect(result, isNotNull);
      expect(result?.naturalTranslation, contains('crazy'));
    });
  });

  group('PhraseRules - Time References', () {
    test('matches "rat din" pattern', () {
      final result = phraseRules.tryMatch('rat din sochda');
      expect(result, isNotNull);
      expect(result?.naturalTranslation, contains('night and day'));
    });

    test('matches "rat bhar" pattern', () {
      final result = phraseRules.tryMatch('rat bhar jaagna');
      expect(result, isNotNull);
      expect(result?.naturalTranslation, contains('night'));
    });
  });

  group('PhraseRules - Negations', () {
    test('matches "na koi" pattern', () {
      final result = phraseRules.tryMatch('na koi yaar');
      expect(result, isNotNull);
      expect(result?.naturalTranslation, contains('no one'));
    });

    test('matches "kadi na" pattern', () {
      final result = phraseRules.tryMatch('kadi na bhulna');
      expect(result, isNotNull);
      expect(result?.naturalTranslation, contains('never'));
    });
  });

  group('PhraseRules - Questions', () {
    test('matches "ki hoya" pattern', () {
      final result = phraseRules.tryMatch('ki hoya tenu');
      expect(result, isNotNull);
      expect(result?.naturalTranslation, contains('what happened'));
    });

    test('matches "kina pyaar" pattern', () {
      final result = phraseRules.tryMatch('kina pyaar karde');
      expect(result, isNotNull);
      expect(result?.naturalTranslation, contains('love'));
    });
  });

  group('PhraseRules - Religious/Spiritual', () {
    test('matches "rab di" pattern', () {
      final result = phraseRules.tryMatch('rab di meharbani');
      expect(result, isNotNull);
      expect(result?.naturalTranslation, contains('God'));
    });

    test('matches "rab jaane" pattern', () {
      final result = phraseRules.tryMatch('rab jaane kyon');
      expect(result, isNotNull);
      expect(result?.naturalTranslation, contains('knows'));
    });
  });

  group('PhraseRules - Confidence and Coverage', () {
    test('calculates confidence based on match coverage', () {
      final result = phraseRules.tryMatch('tere naal');
      expect(result, isNotNull);
      expect(result?.confidence, greaterThan(0.0));
      expect(result?.confidence, lessThanOrEqualTo(1.0));
    });

    test('marks all words as translated when rule matches', () {
      final result = phraseRules.tryMatch('tere naal');
      expect(result, isNotNull);
      expect(result?.wordsTranslated, result?.totalWords);
      expect(result?.isComplete, true);
    });
  });

  group('PhraseRules - No Match Cases', () {
    test('returns null for non-matching text', () {
      final result = phraseRules.tryMatch('xyz abc def');
      expect(result, null);
    });

    test('returns null for empty string', () {
      final result = phraseRules.tryMatch('');
      expect(result, null);
    });

    test('returns null for whitespace only', () {
      final result = phraseRules.tryMatch('   ');
      expect(result, null);
    });

    test('returns null for English text', () {
      final result = phraseRules.tryMatch('hello world');
      expect(result, null);
    });
  });

  group('PhraseRules - Case Insensitivity', () {
    test('matches patterns regardless of case', () {
      final result1 = phraseRules.tryMatch('TERE NAAL');
      final result2 = phraseRules.tryMatch('tere naal');
      final result3 = phraseRules.tryMatch('Tere Naal');
      
      expect(result1, isNotNull);
      expect(result2, isNotNull);
      expect(result3, isNotNull);
    });
  });

  group('PhraseRules - Multiple Variations', () {
    test('matches different variations of same concept', () {
      // "mainu/menu/mennu pyaar ho gaya/hogya/hoyi"
      final result1 = phraseRules.tryMatch('mainu pyaar ho gaya');
      final result2 = phraseRules.tryMatch('menu pyaar hogya');
      final result3 = phraseRules.tryMatch('mennu pyaar hoyi');
      
      expect(result1, isNotNull);
      expect(result2, isNotNull);
      expect(result3, isNotNull);
    });
  });

  group('PhraseRules - Utility Methods', () {
    test('patterns returns list of patterns', () {
      final patterns = phraseRules.patterns;
      expect(patterns, isNotEmpty);
      expect(patterns, isList);
    });

    test('ruleCount returns number of rules', () {
      final count = phraseRules.ruleCount;
      expect(count, greaterThan(0));
      expect(count, equals(phraseRules.patterns.length));
    });
  });

  group('PhraseRules - Translation Styles', () {
    test('provides different translation styles', () {
      final result = phraseRules.tryMatch('tere naal');
      expect(result, isNotNull);
      expect(result?.literalTranslation, isNotEmpty);
      expect(result?.naturalTranslation, isNotEmpty);
      expect(result?.poeticTranslation, isNotEmpty);
      
      // Poetic should be different from literal
      expect(
        result?.poeticTranslation != result?.literalTranslation,
        true,
      );
    });
  });

  group('PhraseRules - Partial Matches', () {
    test('matches pattern within longer text', () {
      final result = phraseRules.tryMatch('oh tere naal jaana hai');
      expect(result, isNotNull);
      expect(result?.source, 'rule-based');
    });

    test('confidence reflects partial match', () {
      final result = phraseRules.tryMatch('extra words tere naal more words');
      expect(result, isNotNull);
      // Confidence should be less than 1.0 due to extra words
      expect(result?.confidence, lessThan(1.0));
    });
  });
}
