import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/models/song_translation.dart';
import 'package:flutter_lyrics_app/services/term_highlighter.dart';

List<String> _found(String line, List<SlangTerm> g) =>
    TermHighlighter(g).find(line).map((m) => line.substring(m.start, m.end)).toList();

void main() {
  const jatt = SlangTerm(term: 'jatt', meaning: 'farming community');
  const pind = SlangTerm(term: 'pind', meaning: 'village');
  const pindDiyan = SlangTerm(term: 'pind diyan', meaning: "village's");

  test('case-insensitive whole-word matches', () {
    expect(_found('Jatt da dil, jatt di gal', [jatt]), ['Jatt', 'jatt']);
  });

  test('no match inside longer words', () {
    expect(_found('Jattiye ni jattan', [jatt]), isEmpty);
  });

  test('longest term wins over overlapping shorter one', () {
    expect(_found('Pind diyan galiyan, pind vich', [pind, pindDiyan]),
        ['Pind diyan', 'pind']);
  });

  test('Gurmukhi: vowel signs count as part of the word', () {
    const g = SlangTerm(term: 'ਜੱਟ', romanized: 'jatt', meaning: 'm');
    expect(_found('ਜੱਟ ਦਾ ਦਿਲ', [g]), ['ਜੱਟ']);
    // ਜੱਟਾਂ = inflected form; ਾਂ are marks, so not a match.
    expect(_found('ਜੱਟਾਂ ਦੇ', [g]), isEmpty);
  });

  test('romanized form matches romanized lines', () {
    const g = SlangTerm(term: 'ਜੱਟ', romanized: 'jatt', meaning: 'm');
    expect(_found('Jatt da dil', [g]), ['Jatt']);
  });

  test('regex characters in terms are escaped', () {
    const g = SlangTerm(term: 'G.O.A.T.', meaning: 'greatest of all time');
    expect(_found('Main G.O.A.T. haan', [g]), ['G.O.A.T.']);
    expect(_found('Main GxOxAxT haan', [g]), isEmpty);
  });

  test('label shows romanized form only when different', () {
    expect(const SlangTerm(term: 'ਜੱਟ', romanized: 'jatt', meaning: '').label,
        'ਜੱਟ (jatt)');
    expect(jatt.label, 'jatt');
  });
}
