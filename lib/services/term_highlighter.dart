import '../models/song_translation.dart';

/// A glossary term found inside a lyric line.
class TermMatch {
  final int start;
  final int end;
  final SlangTerm term;
  const TermMatch(this.start, this.end, this.term);
}

/// Finds glossary terms in lyric lines so they can be highlighted inline.
///
/// Matches whole words only, case-insensitively, in any script: Gurmukhi
/// vowel signs are Unicode marks (\p{M}), so they count as part of a word.
/// Longer terms win over shorter overlapping ones ("pind diyan" before
/// "pind").
class TermHighlighter {
  final List<(RegExp, SlangTerm)> _patterns;

  TermHighlighter(List<SlangTerm> glossary)
      : _patterns = _build(glossary);

  bool get isEmpty => _patterns.isEmpty;

  static List<(RegExp, SlangTerm)> _build(List<SlangTerm> glossary) {
    final entries = <(String, SlangTerm)>[];
    for (final g in glossary) {
      for (final form in {g.term, g.romanized}) {
        final f = form?.trim();
        if (f != null && f.isNotEmpty) entries.add((f, g));
      }
    }
    entries.sort((a, b) => b.$1.length.compareTo(a.$1.length));
    return [
      for (final (form, term) in entries)
        (
          RegExp(
            '(?<![\\p{L}\\p{M}\\p{N}])${RegExp.escape(form)}(?![\\p{L}\\p{M}\\p{N}])',
            caseSensitive: false,
            unicode: true,
          ),
          term,
        ),
    ];
  }

  /// Non-overlapping matches in [line], sorted by position.
  List<TermMatch> find(String line) {
    final found = <TermMatch>[];
    for (final (re, term) in _patterns) {
      for (final m in re.allMatches(line)) {
        final overlaps =
            found.any((f) => m.start < f.end && f.start < m.end);
        if (!overlaps) found.add(TermMatch(m.start, m.end, term));
      }
    }
    found.sort((a, b) => a.start.compareTo(b.start));
    return found;
  }
}
