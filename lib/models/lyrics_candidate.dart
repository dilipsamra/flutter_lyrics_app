import 'lyrics.dart';

/// A possible lyrics match that wasn't confident enough to use
/// automatically; shown as "Did you mean…?".
class LyricsCandidate {
  final String title;
  final String artist;
  final LyricsSource source;

  /// Title similarity, 0..1.
  final double score;
  final Future<Lyrics> Function() load;

  const LyricsCandidate({
    required this.title,
    required this.artist,
    required this.source,
    required this.score,
    required this.load,
  });

  /// Same song from two places counts once.
  String get key => '${title.toLowerCase()}|${artist.toLowerCase()}';
}
