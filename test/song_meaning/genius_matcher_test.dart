import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/services/genius_matcher.dart';

Map<String, dynamic> _hit(String title, String artist, {String? artistNames}) => {
      'type': 'song',
      'result': {
        'title': title,
        'url': 'https://genius.com/x',
        'primary_artist': {'name': artist},
        'artist_names': artistNames ?? artist,
      },
    };

void main() {
  const m = GeniusMatcher();

  group('normalize / cleanForQuery', () {
    test('strips feat, film suffix and brackets', () {
      expect(GeniusMatcher.normalize('Chann Vekhda (feat. Test Singer)'),
          GeniusMatcher.normalize('Chann Vekhda'));
      expect(GeniusMatcher.normalize("Dil Mera - From 'Some Film'"),
          GeniusMatcher.normalize('Dil Mera'));
    });

    test('folds romanization variants', () {
      expect(GeniusMatcher.normalize('Sohnee Kudee'),
          GeniusMatcher.normalize('Sohni Kudi'));
      expect(GeniusMatcher.normalize('Bhangra Paa'),
          GeniusMatcher.normalize('Bangra Pa'));
    });

    test('cleanForQuery keeps original spelling', () {
      expect(GeniusMatcher.cleanForQuery('Bhangra Paa (feat. X)'), 'Bhangra Paa');
    });
  });

  group('spelling tolerance', () {
    test('romanization variants of the same title match strongly', () {
      expect(
          GeniusMatcher.similarity(
              'Kacherian Ch Mele Lagde', 'Kachehriyan Ch Mele Lagde'),
          greaterThan(0.8));
      expect(GeniusMatcher.similarity('Ishq', 'Ishk'), greaterThan(0.5));
    });

    test('different-length titles do not match on letters', () {
      expect(GeniusMatcher.similarity('Lover', 'Loverboy'), lessThan(0.6));
    });

    test('unrelated titles stay low', () {
      expect(GeniusMatcher.similarity('Kacherian Ch Mele Lagde', 'Kali Kite Mil'),
          lessThan(0.4));
    });
  });

  group('bestOriginal', () {
    test('prefers correct artist over first hit', () {
      final hits = [
        _hit('Gaddi Kaali', 'Wrong Artist'),
        _hit('Gaddi Kaali', 'Test Singh'),
      ];
      final best = m.bestOriginal(hits, 'Gaddi Kaali', 'Test Singh');
      expect(best?['result']['primary_artist']['name'], 'Test Singh');
    });

    test('skips Genius translation pages', () {
      final hits = [
        _hit('Test Singh - Gaddi Kaali (English Translation)',
            'Genius English Translations'),
        _hit('Gaddi Kaali', 'Genius Romanizations'),
        _hit('Gaddi Kaali', 'Test Singh'),
      ];
      final best = m.bestOriginal(hits, 'Gaddi Kaali', 'Test Singh');
      expect(best?['result']['primary_artist']['name'], 'Test Singh');
    });

    test('matches featured artist via artist_names', () {
      final hits = [
        _hit('Raat Lambi', 'Main Artist', artistNames: 'Main Artist & Test Singh'),
      ];
      expect(m.bestOriginal(hits, 'Raat Lambi', 'Test Singh'), isNotNull);
    });

    test('returns null instead of a wrong song', () {
      final hits = [_hit('Completely Different', 'Someone Else')];
      expect(m.bestOriginal(hits, 'Gaddi Kaali', 'Test Singh'), isNull);
    });

    test('one-word title does not match a longer title', () {
      final hits = [_hit('Gal Sun Ja Meri', 'Other Person')];
      expect(m.bestOriginal(hits, 'Gal', 'Test Singh'), isNull);
    });
  });

  group('bestEnglishTranslation', () {
    test('finds translation page for same artist + title', () {
      final hits = [
        _hit('Gaddi Kaali', 'Test Singh'),
        _hit('Test Singh - Gaddi Kaali (English Translation)',
            'Genius English Translations'),
      ];
      final best = m.bestEnglishTranslation(hits, 'Gaddi Kaali', 'Test Singh');
      expect(best?['result']['title'], contains('English Translation'));
    });

    test('rejects translation of same title by another artist', () {
      final hits = [
        _hit('Other Band - Gaddi Kaali (English Translation)',
            'Genius English Translations'),
      ];
      expect(m.bestEnglishTranslation(hits, 'Gaddi Kaali', 'Test Singh'), isNull);
    });

    test('ignores original pages', () {
      final hits = [_hit('Gaddi Kaali', 'Test Singh')];
      expect(m.bestEnglishTranslation(hits, 'Gaddi Kaali', 'Test Singh'), isNull);
    });
  });
}
