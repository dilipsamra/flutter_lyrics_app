import '../models/song.dart';

enum DetectionConfidence { none, low, medium, high }

class LanguageGuess {
  final bool isPunjabi;
  final DetectionConfidence confidence;
  final String reason;

  const LanguageGuess(this.isPunjabi, this.confidence, this.reason);

  static const unknown =
      LanguageGuess(false, DetectionConfidence.none, 'No Punjabi signals');

  @override
  String toString() => 'LanguageGuess($isPunjabi, $confidence, $reason)';
}

/// Cheap, offline Punjabi detection.
///
/// Spotify doesn't expose a track language, so we combine:
/// 1. Gurmukhi script in title/artist/lyrics (definitive)
/// 2. Spotify artist genres ("punjabi pop", "bhangra", ...)
/// 3. Known Punjabi artists (fallback when genres are missing)
/// 3. Density of distinctively-Punjabi romanized words (not shared with
///    Hindi/Urdu or English) in the title or lyrics
class LanguageDetector {
  const LanguageDetector();

  static final _gurmukhi = RegExp(r'[਀-੿]');
  static final _letters = RegExp(r'[\p{L}]', unicode: true);
  static final _tokenSplit = RegExp(r"[^a-z']+");
  static final _header = RegExp(r'^\s*\[.*\]\s*$');

  /// Words that are strong Punjabi markers in romanized lyrics.
  /// Deliberately excludes words shared with Hindi (dil, tere, mere, pyaar…).
  static const Map<String, double> _markers = {
    // pronouns / case forms
    'mainu': 1, 'mennu': 1, 'mainnu': 1, 'tainu': 1, 'tennu': 1, 'tenu': 1,
    'sanu': 1, 'saanu': 1, 'tuhanu': 1, 'tuhada': 1, 'tuhadi': 1, 'tuhade': 1,
    'sada': 0.7, 'saada': 0.7, 'saadi': 0.7, 'ohnu': 1, 'onu': 1, 'ehnu': 1,
    'ohda': 1, 'ohdi': 1, 'ohde': 1, 'ehda': 1, 'ehdi': 1, 'tuhanoo': 1,
    // postpositions / particles
    'naal': 1, 'nal': 0.8, 'vich': 1, 'vichon': 1, 'nu': 0.6, 'ton': 0.4,
    'da': 0.4, 'di': 0.3, 'de': 0.3, 'ni': 0.5, 've': 0.5, 'haigi': 1,
    'haiga': 1, 'haige': 1, 'nai': 0.4, 'kithe': 1, 'kidda': 1, 'kiddan': 1,
    'kive': 1, 'kiven': 1, 'jado': 0.8, 'jadon': 0.8, 'tadon': 0.8,
    // verb forms (-da/-di/-de endings)
    'karda': 1, 'kardi': 1, 'karde': 1, 'jaanda': 1, 'jaandi': 1, 'janda': 1,
    'jandi': 1, 'aunda': 1, 'aundi': 1, 'honda': 0.6, 'hondi': 1, 'rehnda': 1,
    'rehndi': 1, 'kehnda': 1, 'kehndi': 1, 'labda': 1, 'labdi': 1,
    'painda': 1, 'paindi': 1, 'dass': 0.8, 'dassa': 1, 'dasde': 1, 'chaldi': 1,
    'chalda': 1, 'lagda': 1, 'lagdi': 1, 'sakda': 1, 'sakdi': 1, 'jaavan': 1,
    // nouns / address terms common in Punjabi songs
    'kudi': 1, 'kudiye': 1, 'kuri': 1, 'kudiyan': 1, 'munda': 1, 'munde': 1,
    'mundeya': 1, 'jatt': 1, 'jatti': 1, 'jattan': 1, 'gabru': 1, 'sohni': 1,
    'sohniye': 1, 'sohneya': 1, 'heeriye': 1, 'mutiyar': 1, 'pind': 1,
    'gall': 0.8, 'gallan': 1, 'nakhra': 1, 'nakhre': 1, 'akhan': 1,
    'ankhan': 1, 'yaaran': 1, 'yaara': 0.5, 'channa': 0.6, 'chann': 0.6,
    'mahiya': 0.6, 'bhangra': 1, 'boliyan': 1, 'gaddi': 1, 'theke': 1,
    'laare': 1, 'laara': 1, 'sardar': 0.7, 'sardaar': 0.7, 'putt': 1,
    // "ch" = contracted "vich" (in); common in titles: "Kacherian Ch ..."
    'ch': 0.6, 'lagde': 1, 'mele': 0.8, 'mela': 0.6,
    'kacherian': 1, 'kachehrian': 1, 'kacheriyan': 1, 'nachna': 1,
    'jawani': 0.7, 'jawaani': 0.7, 'gidha': 1, 'giddha': 1,
  };

  /// Lowercased artist names. Matched against each artist on the track.
  static const Set<String> _knownArtists = {
    'diljit dosanjh', 'sidhu moose wala', 'karan aujla', 'ap dhillon', 'shubh',
    'gurinder gill', 'babbu maan', 'gurdas maan', 'ammy virk', 'harrdy sandhu',
    'jass manak', 'b praak', 'jassie gill', 'parmish verma', 'mankirt aulakh',
    'garry sandhu', 'jazzy b', 'malkit singh', 'surjit bindrakhia',
    'kuldeep manak', 'amrinder gill', 'satinder sartaaj', 'nimrat khaira',
    'gippy grewal', 'r nait', 'gulab sidhu', 'arjan dhillon', 'cheema y',
    'gur sidhu', 'tegi pannu', 'prem dhillon', 'sultaan', 'nseeb',
    'sharry mann', 'jordan sandhu', 'harf cheema', 'jass bajwa', 'kaka',
    'afsana khan', 'sunanda sharma', 'dilpreet dhillon', 'jassa dhillon',
    'navaan sandhu', 'panjabi mc', 'bohemia', 'raf-saperra', 'imran khan',
    'sukhbir', 'kulwinder billa', 'veer davinder', 'the prophec',
    'jasmine sandlas', 'guru randhawa', 'yo yo honey singh', 'badshah',
    'ninja', 'kulbir jhinjer', 'amrit maan', 'jaz dhami',
    'jaskaran riar', 'hustinder', 'diljit', 'bir', 'ikky', 'intense',
    'mxrci', 'chani nattan', 'inderpal moga', 'sukha', 'ezu', 'garry',
    'deep jandu', 'sidhu', 'manni sandhu', 'yeah proof', 'g sidhu',
    'arjan', 'tarsem jassar', 'kulshan sandhu', 'jind', 'satbir aujla',
    'nirvair pannu', 'prabh gill', 'sajjan adeeb', 'dilraj grewal',
    // Classic-era / UK bhangra
    'kulwinder dhillon', 'hans raj hans', 'sardool sikander',
    'manmohan waris', 'kamal heer', 'sangtar', 'harbhajan mann',
    'lehmber hussainpuri', 'debi makhsoospuri', 'miss pooja',
    'amar singh chamkila', 'chamkila', 'gurkirpal surapuri', 'pammi bai',
    'bhinda jatt', 'sukshinder shinda', 'labh janjua', 'channi singh',
    'alaap', 'heera group', 'apna sangeet', 'b21', 'bally sagoo',
    'juggy d', 'h-dhami', 'nachhatar gill', 'feroz khan', 'aman hayer',
    'kaler kanth', 'master saleem', 'balkar sidhu', 'kanth kaler',
    'rdb', 'jk', 'tigerstyle',
  };

  // Ambiguous single-word names are only trusted together with other signals.
  static const Set<String> _weakArtists = {
    'bir', 'ikky', 'intense', 'ninja', 'garry', 'sidhu', 'arjan', 'jind',
    'sukha', 'ezu', 'kaka', 'shubh', 'sultaan', 'diljit', 'badshah',
    'yo yo honey singh', 'guru randhawa', 'imran khan',
    'rdb', 'jk', 'feroz khan',
  };

  /// Guess from Spotify metadata only (used on search results).
  LanguageGuess detectFromSong(Song song) {
    final meta = '${song.name} ${song.artist} ${song.album}';
    if (_gurmukhi.hasMatch(meta)) {
      return const LanguageGuess(
          true, DetectionConfidence.high, 'Gurmukhi script in title');
    }

    final genre = song.genres.firstWhere(
        (g) => g.contains('punjabi') || g.contains('bhangra'),
        orElse: () => '');
    if (genre.isNotEmpty) {
      return LanguageGuess(
          true, DetectionConfidence.high, 'Spotify genre: $genre');
    }

    final artists = song.artist
        .toLowerCase()
        .split(',')
        .map((a) => a.trim())
        .where((a) => a.isNotEmpty);
    String? strongArtist;
    String? weakArtist;
    for (final a in artists) {
      if (_knownArtists.contains(a)) {
        if (_weakArtists.contains(a)) {
          weakArtist ??= a;
        } else {
          strongArtist ??= a;
        }
      }
    }

    final titleScore = _markerScore('${song.name} ${song.album}');

    if (strongArtist != null) {
      return LanguageGuess(
          true, DetectionConfidence.high, 'Punjabi artist ($strongArtist)');
    }
    if (titleScore.hits >= 1 && weakArtist != null) {
      return LanguageGuess(true, DetectionConfidence.medium,
          'Artist $weakArtist + Punjabi words in title');
    }
    if (titleScore.weighted >= 1.0) {
      return const LanguageGuess(
          true, DetectionConfidence.medium, 'Punjabi words in title');
    }
    if (weakArtist != null) {
      return LanguageGuess(
          false, DetectionConfidence.low, 'Possibly Punjabi ($weakArtist)');
    }
    return LanguageGuess.unknown;
  }

  /// Guess from lyrics text (more reliable; used once lyrics load).
  LanguageGuess detectFromLyrics(String lyrics) {
    final body = lyrics
        .split('\n')
        .where((l) => !_header.hasMatch(l))
        .join('\n');

    final letters = _letters.allMatches(body).length;
    if (letters == 0) return LanguageGuess.unknown;
    final gurmukhi = _gurmukhi.allMatches(body).length;
    if (gurmukhi / letters > 0.2) {
      return const LanguageGuess(
          true, DetectionConfidence.high, 'Lyrics in Gurmukhi script');
    }

    final score = _markerScore(body);
    if (score.tokens == 0) return LanguageGuess.unknown;
    final density = score.weighted / score.tokens;

    if (score.hits >= 6 && density >= 0.08) {
      return LanguageGuess(true, DetectionConfidence.high,
          'Romanized Punjabi (${(density * 100).round()}% marker words)');
    }
    if (score.hits >= 3 && density >= 0.04) {
      return LanguageGuess(true, DetectionConfidence.medium,
          'Likely romanized Punjabi (${score.hits} marker words)');
    }
    return LanguageGuess.unknown;
  }

  /// Combine metadata and lyrics guesses; lyrics win when decisive.
  LanguageGuess combine(LanguageGuess fromSong, LanguageGuess? fromLyrics) {
    if (fromLyrics == null) return fromSong;
    if (fromLyrics.isPunjabi) return fromLyrics;
    // Lyrics show no Punjabi but metadata strongly does: song may be mixed
    // (e.g. English verses with Punjabi hook). Downgrade, don't discard.
    if (fromSong.isPunjabi && fromSong.confidence == DetectionConfidence.high) {
      return LanguageGuess(
          true, DetectionConfidence.low, '${fromSong.reason}; lyrics unclear');
    }
    return fromLyrics;
  }

  _Score _markerScore(String text) {
    final tokens = text
        .toLowerCase()
        .split(_tokenSplit)
        .where((t) => t.isNotEmpty)
        .toList();
    var hits = 0;
    var weighted = 0.0;
    for (final t in tokens) {
      final w = _markers[t.replaceAll("'", '')];
      if (w != null) {
        weighted += w;
        if (w >= 0.6) hits++;
      }
    }
    return _Score(tokens.length, hits, weighted);
  }
}

class _Score {
  final int tokens;
  final int hits;
  final double weighted;
  const _Score(this.tokens, this.hits, this.weighted);
}
