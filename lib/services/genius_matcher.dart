/// Picks the right Genius search hit for a Spotify track.
///
/// Genius search is fuzzy and Punjabi titles are romanized inconsistently
/// ("Sohni" / "Sohnee"), Spotify titles carry suffixes ("- From 'Film'",
/// "(feat. X)"), and Genius also returns its own translation/romanization
/// pages for the same song. Taking the first hit often picks the wrong page.
class GeniusMatcher {
  const GeniusMatcher();

  /// Minimum score for an original-lyrics match.
  static const minScore = 0.55;

  /// Genius accounts that publish translations/romanizations, not originals.
  static const _translationAccounts = {
    'genius english translations',
    'genius romanizations',
    'genius traducciones al español',
    'genius traductions françaises',
  };

  static final _bracketed = RegExp(r'[\(\[][^\)\]]*[\)\]]');
  static final _dashSuffix = RegExp(
      r'\s+[-–]\s+(from|remix|remastered|live|version|slowed|sped|lofi|lo-fi|reverb).*$',
      caseSensitive: false);
  static final _nonWord = RegExp(r"[^\p{L}\p{N}\s]", unicode: true);
  static final _spaces = RegExp(r'\s+');
  static final _translationTag =
      RegExp(r'\(?\s*english translation\s*\)?', caseSensitive: false);

  /// Strip feat/remix/film suffixes but keep spelling, for search queries.
  static String cleanForQuery(String s) {
    var t = s.replaceAll(_bracketed, ' ').replaceAll(_dashSuffix, ' ');
    t = t.replaceAll(
        RegExp(r'\b(feat|ft|featuring|prod)\.?\b.*$', caseSensitive: false), ' ');
    return t.replaceAll(_spaces, ' ').trim();
  }

  /// Lowercase, strip feat/remix/film suffixes, punctuation and diacritics,
  /// and fold common romanization variants.
  static String normalize(String s) {
    var t = s.toLowerCase();
    t = t.replaceAll(_bracketed, ' ');
    t = t.replaceAll(_dashSuffix, ' ');
    t = t.replaceAll(RegExp(r'\b(feat|ft|featuring|prod)\.?\b.*$'), ' ');
    t = _foldDiacritics(t);
    t = t.replaceAll(_nonWord, ' ');
    // Romanization folding: double vowels and h-after-consonant variants
    t = t
        .replaceAll('ee', 'i')
        .replaceAll('oo', 'u')
        .replaceAll('aa', 'a')
        .replaceAllMapped(RegExp(r'([bdgjkpt])h'), (m) => m[1]!)
        .replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!);
    return t.replaceAll(_spaces, ' ').trim();
  }

  static String _foldDiacritics(String s) {
    const from = 'áàâäãåéèêëíìîïóòôöõúùûüñç';
    const to = 'aaaaaaeeeeiiiiooooouuuunc';
    final b = StringBuffer();
    for (final ch in s.split('')) {
      final i = from.indexOf(ch);
      b.write(i >= 0 ? to[i] : ch);
    }
    return b.toString();
  }

  /// Dice coefficient over word tokens, with a bonus when one side fully
  /// contains the other (e.g. "Lover" vs "Lover Remix").
  static double similarity(String a, String b) {
    final na = normalize(a);
    final nb = normalize(b);
    if (na.isEmpty || nb.isEmpty) return 0;
    if (na == nb) return 1;
    final ta = na.split(' ').toSet();
    final tb = nb.split(' ').toSet();
    final inter = ta.intersection(tb).length;
    final dice = 2 * inter / (ta.length + tb.length);
    final shorter = ta.length < tb.length ? ta.length : tb.length;
    // One-word titles ("Gal") shouldn't match every title containing them.
    final contained =
        shorter >= 2 && (inter == ta.length || inter == tb.length);
    // Also compare without spaces: "Kala Chashma" vs "Kalachashma"
    final sa = na.replaceAll(' ', '');
    final sb = nb.replaceAll(' ', '');
    if (sa == sb) return 0.95;
    final tokenScore = contained ? (dice + 1) / 2 : dice;
    // Spelling variants ("Kacherian" / "Kachehrian", "Ishq" / "Ishk"):
    // letter-pair overlap, only between similar-length titles so "Lover"
    // doesn't match "Loverboy".
    final ratio = sa.length < sb.length ? sa.length / sb.length : sb.length / sa.length;
    if (ratio >= 0.8) {
      final c = _bigramDice(sa, sb) * 0.95;
      if (c > tokenScore) return c;
    }
    return tokenScore;
  }

  static double _bigramDice(String a, String b) {
    if (a.length < 2 || b.length < 2) return 0;
    final ba = <String, int>{};
    for (var i = 0; i < a.length - 1; i++) {
      final g = a.substring(i, i + 2);
      ba[g] = (ba[g] ?? 0) + 1;
    }
    var inter = 0;
    for (var i = 0; i < b.length - 1; i++) {
      final g = b.substring(i, i + 2);
      final n = ba[g] ?? 0;
      if (n > 0) {
        inter++;
        ba[g] = n - 1;
      }
    }
    return 2 * inter / ((a.length - 1) + (b.length - 1));
  }

  /// Spotify gives "A, B, C"; Genius primary artist may be any of them.
  static List<String> spotifyArtists(String artist) =>
      artist.split(',').map((a) => a.trim()).where((a) => a.isNotEmpty).toList();

  static String _primaryArtistOf(Map<String, dynamic> result) =>
      (result['primary_artist']?['name'] as String?) ?? '';

  static bool isTranslationAccount(Map<String, dynamic> result) =>
      _translationAccounts.contains(_primaryArtistOf(result).toLowerCase());

  double _artistScore(Map<String, dynamic> result, List<String> artists) {
    final names = <String>[
      _primaryArtistOf(result),
      (result['artist_names'] as String?) ?? '',
    ];
    var best = 0.0;
    for (final a in artists) {
      for (final n in names) {
        if (n.isEmpty) continue;
        final s = similarity(a, n);
        if (s > best) best = s;
        // "A & B" contains A
        if (normalize(n).contains(normalize(a)) && normalize(a).isNotEmpty) {
          best = best < 0.9 ? 0.9 : best;
        }
      }
    }
    return best;
  }

  /// Score a hit as the *original* lyrics page for the track.
  double scoreOriginal(
      Map<String, dynamic> hit, String title, String artist) {
    final result = hit['result'] as Map<String, dynamic>?;
    if (result == null || hit['type'] != 'song') return 0;
    if (isTranslationAccount(result)) return 0;
    final hitTitle = (result['title'] as String?) ?? '';
    if (_translationTag.hasMatch(hitTitle)) return 0;

    final t = similarity(title, hitTitle);
    final a = _artistScore(result, spotifyArtists(artist));
    // Title matters most, but a perfect title by the wrong artist is a
    // different song (many Punjabi tracks share titles).
    return t * 0.6 + a * 0.4 - (a < 0.3 ? 0.2 : 0);
  }

  Map<String, dynamic>? bestOriginal(
      List<dynamic> hits, String title, String artist) {
    Map<String, dynamic>? best;
    var bestScore = minScore;
    for (final h in hits.whereType<Map<String, dynamic>>()) {
      final s = scoreOriginal(h, title, artist);
      if (s >= bestScore) {
        best = h;
        bestScore = s;
      }
    }
    return best;
  }

  /// Find a "Genius English Translations" page for this track.
  /// Those pages are titled "Artist - Song (English Translation)".
  Map<String, dynamic>? bestEnglishTranslation(
      List<dynamic> hits, String title, String artist) {
    final artists = spotifyArtists(artist);
    Map<String, dynamic>? best;
    var bestScore = 0.7;
    for (final h in hits.whereType<Map<String, dynamic>>()) {
      final result = h['result'] as Map<String, dynamic>?;
      if (result == null || h['type'] != 'song') continue;
      final hitTitle = (result['title'] as String?) ?? '';
      final isTranslation = _primaryArtistOf(result).toLowerCase() ==
              'genius english translations' ||
          _translationTag.hasMatch(hitTitle);
      if (!isTranslation) continue;

      var core = hitTitle.replaceAll(_translationTag, ' ').trim();
      String? namedArtist;
      final dash = core.indexOf(' - ');
      if (dash > 0) {
        namedArtist = core.substring(0, dash);
        core = core.substring(dash + 3);
      }
      final t = similarity(title, core);
      final a = namedArtist == null
          ? 0.5
          : artists.map((x) => similarity(x, namedArtist!)).fold(0.0,
              (m, v) => v > m ? v : m);
      if (a < 0.5) continue; // same title, different artist
      final s = t * 0.7 + a * 0.3;
      if (s >= bestScore) {
        best = h;
        bestScore = s;
      }
    }
    return best;
  }
}
