/// Where lyrics came from.
enum LyricsSource {
  genius('Genius'),
  lrclib('LRCLIB'),
  manual('pasted by you'),
  saved('saved copy');

  final String label;
  const LyricsSource(this.label);
}

/// Model representing song lyrics from Genius or other sources
class Lyrics {
  final String songTitle;
  final String artist;
  final String lyrics;
  final String sourceUrl;
  final String? thumbnailUrl;

  /// Genius song id, when known.
  final int? geniusId;

  /// Genius' language tag for these lyrics: 'pa' (Gurmukhi), 'romanization',
  /// 'en', ... Null when the song details weren't fetched.
  final String? language;

  /// Linked Genius translation pages by language code ('en', 'romanization').
  final Map<String, String> translationUrls;

  final LyricsSource source;

  Lyrics({
    required this.songTitle,
    required this.artist,
    required this.lyrics,
    required this.sourceUrl,
    this.thumbnailUrl,
    this.geniusId,
    this.language,
    this.translationUrls = const {},
    this.source = LyricsSource.genius,
  });

  /// Create Lyrics from Genius API response
  factory Lyrics.fromGeniusJson(Map<String, dynamic> json, String lyricsText) {
    final song = json['result'] as Map<String, dynamic>;
    
    return Lyrics(
      songTitle: song['title'] as String,
      artist: song['primary_artist']['name'] as String,
      lyrics: lyricsText,
      sourceUrl: song['url'] as String,
      thumbnailUrl: song['song_art_image_thumbnail_url'] as String?,
      geniusId: song['id'] as int?,
      language: song['language'] as String?,
      translationUrls: translationUrlsFrom(song),
    );
  }

  /// Read `translation_songs` from a Genius /songs/{id} payload.
  static Map<String, String> translationUrlsFrom(Map<String, dynamic> song) {
    final out = <String, String>{};
    for (final t in (song['translation_songs'] as List? ?? const [])) {
      if (t is! Map) continue;
      final lang = t['language'] as String?;
      final url = t['url'] as String?;
      if (lang != null && url != null) out.putIfAbsent(lang, () => url);
    }
    return out;
  }

  /// Check if lyrics are empty or not found
  bool get isEmpty => lyrics.trim().isEmpty;

  /// Get lyrics line count
  int get lineCount => lyrics.split('\n').length;

  @override
  String toString() => 'Lyrics for "$songTitle" by $artist';
}
