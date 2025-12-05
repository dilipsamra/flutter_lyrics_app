/// Model representing song lyrics from Genius or other sources
class Lyrics {
  final String songTitle;
  final String artist;
  final String lyrics;
  final String sourceUrl;
  final String? thumbnailUrl;

  Lyrics({
    required this.songTitle,
    required this.artist,
    required this.lyrics,
    required this.sourceUrl,
    this.thumbnailUrl,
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
    );
  }

  /// Check if lyrics are empty or not found
  bool get isEmpty => lyrics.trim().isEmpty;

  /// Get lyrics line count
  int get lineCount => lyrics.split('\n').length;

  @override
  String toString() => 'Lyrics for "$songTitle" by $artist';
}
