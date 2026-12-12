// Probe one song through Spotify search + the app's lyrics chain.
// ignore_for_file: avoid_print
// RUN_LIVE=1 PROBE="title|artist" flutter test test/live/song_probe_test.dart
// Prints metadata only.
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/services/genius_service.dart';
import 'package:flutter_lyrics_app/services/language_detector.dart';
import 'package:flutter_lyrics_app/services/lrclib_service.dart';
import 'package:flutter_lyrics_app/services/spotify_service.dart';

void main() {
  final probe = Platform.environment['PROBE'];
  test('probe', () async {
    dotenv.testLoad(fileInput: File('.env').readAsStringSync());
    final parts = probe!.split('|');
    final songs = await SpotifyService().searchSongs('${parts[0]} ${parts[1]}', limit: 5);
    for (final s in songs) {

      print('spotify: "${s.name}" by ${s.artist} (${s.formattedDuration}) '
          'detector=${const LanguageDetector().detectFromSong(s)}');
    }
    final song = songs.first;
    final g = GeniusService();
    try {
      final hit = await g.searchSong(song.name, song.artist);
      print('genius: ${hit == null ? 'NO MATCH' : '"${hit['result']['title']}" by ${hit['result']['primary_artist']['name']}'}');
    } catch (e) { print('genius error: $e'); }
    final l = await LrclibService().find(song);
    print('lrclib: ${l == null ? 'NO MATCH' : '"${l.songTitle}" by ${l.artist}, ${l.lineCount} lines, lang=${l.language}'}');
  }, skip: probe == null || Platform.environment['RUN_LIVE'] != '1' ? 'set RUN_LIVE=1 PROBE' : false,
      timeout: const Timeout(Duration(minutes: 2)));
}
