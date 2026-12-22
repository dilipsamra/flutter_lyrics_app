// Live: LRCLIB synced lyrics aligned to Genius lyrics. RUN_LIVE=1.
// Prints coverage only.
// ignore_for_file: avoid_print
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/models/song.dart';
import 'package:flutter_lyrics_app/models/song_translation.dart';
import 'package:flutter_lyrics_app/services/genius_service.dart';
import 'package:flutter_lyrics_app/services/lrclib_service.dart';
import 'package:flutter_lyrics_app/services/song_meaning_service.dart';
import 'package:flutter_lyrics_app/services/synced_lyrics.dart';

void main() {
  test('sync coverage', () async {
    dotenv.testLoad(fileInput: File('.env').readAsStringSync());
    final g = GeniusService();
    final lr = LrclibService();
    for (final (t, a) in [
      ('Softly', 'Karan Aujla'),
      ('Excuses', 'AP Dhillon'),
      ('Insane', 'AP Dhillon'),
      ('Morni', 'Diljit Dosanjh'),
    ]) {
      final song = Song(id: t, name: t, artist: a, album: '', durationMs: 0, spotifyUrl: '');
      final lyrics = await g.getLyrics(t, a);
      final lrc = await lr.syncedLyrics(song,
          gurmukhi: RegExp(r'[\u0A00-\u0A7F]').hasMatch(lyrics.lyrics));
      final lines = PreparedLyrics.from(lyrics.lyrics).lines
          .map((p) => LineTranslation(original: p.text, isHeader: p.isHeader))
          .toList();
      final content = lines.where((l) => !l.isHeader && !l.isBlank).length;
      final synced = lrc == null ? <SyncedLine>[] : LyricsSync.parseLrc(lrc);
      final sync = LyricsSync.align(synced, lines);
      print('$t: genius lang=${lyrics.language} lrc lines=${synced.length} '
          'aligned=${sync?.startTimes.length ?? 0}/$content '
          '${sync == null ? "(no sync)" : "(${(100 * sync.startTimes.length / content).round()}%)"}');
    }
  }, skip: Platform.environment['RUN_LIVE'] == '1' ? false : 'Set RUN_LIVE=1',
      timeout: const Timeout(Duration(minutes: 3)));
}
