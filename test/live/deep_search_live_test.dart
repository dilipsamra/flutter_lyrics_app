// Live: lyrics loader incl. catalog + AI-variant search. RUN_LIVE=1.
// Prints metadata only.
// ignore_for_file: avoid_print
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/models/song.dart';
import 'package:flutter_lyrics_app/providers/lyrics_provider.dart';
import 'package:flutter_lyrics_app/services/genius_service.dart';
import 'package:flutter_lyrics_app/services/lrclib_service.dart';
import 'package:flutter_lyrics_app/services/song_about_service.dart';
import 'package:flutter_lyrics_app/services/title_variants_service.dart';

Song _s(String name, String artist, [int ms = 0]) => Song(
    id: name, name: name, artist: artist, album: '', durationMs: ms, spotifyUrl: '');

void main() {
  test('deep search', () async {
    dotenv.testLoad(fileInput: File('.env').readAsStringSync());
    final genius = GeniusService();
    final lrclib = LrclibService();
    final variants = TitleVariantsService();
    final n = CurrentLyricsNotifier(
      genius: genius,
      lrclib: lrclib.find,
      savedLyrics: (_) async => null,
      geniusCatalog: (s) => genius.catalogCandidates(s.name, s.artist),
      lrclibArtist: lrclib.artistCandidates,
      titleVariants: variants.variants,
    );
    for (final song in [
      _s('Kalli Kite Mill', 'Kulwinder Dhillon'), // misspelt on purpose
      _s('Sohnee Lagdee', 'Diljit Dosanjh'), // misspelt on purpose
      _s('Kacherian Ch Mele Lagde', 'Kulwinder Dhillon', 262000),
    ]) {
      final sw = Stopwatch()..start();
      try {
        final l = await n.loadWithFallbacks(song);
        print('${song.name}: FOUND "${l.songTitle}" by ${l.artist} via ${l.source.label} (${sw.elapsed.inSeconds}s)');
      } on LyricsNotFoundException catch (e) {
        print('${song.name}: not found (${sw.elapsed.inSeconds}s)\n   did you mean: ${e.candidates.map((c) => '${c.title} [${c.source.label} ${c.score.toStringAsFixed(2)}]').toList()}\n   ${e.attempts.where((a) => a.startsWith('Also')).join()}');
      }
    }
    final about = await SongAboutService().explain(_s('Kacherian Ch Mele Lagde', 'Kulwinder Dhillon'));
    print('about: known=${about.known} fromWeb=${about.fromWeb}');
  }, skip: Platform.environment['RUN_LIVE'] == '1' ? false : 'Set RUN_LIVE=1',
      timeout: const Timeout(Duration(minutes: 5)));
}
