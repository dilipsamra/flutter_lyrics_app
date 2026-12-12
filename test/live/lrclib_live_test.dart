// Live LRCLIB lookup. Skipped unless RUN_LIVE=1. Prints metadata only.
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/models/song.dart';
import 'package:flutter_lyrics_app/services/lrclib_service.dart';

Song _s(String name, String artist) => Song(
    id: name, name: name, artist: artist, album: '', durationMs: 0,
    spotifyUrl: '');

void main() {
  final live = Platform.environment['RUN_LIVE'] == '1';
  test('LRCLIB finds Punjabi tracks', () async {
    final svc = LrclibService();
    var found = 0;
    final songs = [
      _s('Morni', 'Diljit Dosanjh'),
      _s('G.O.A.T.', 'Diljit Dosanjh'),
      _s('Softly', 'Karan Aujla'),
      _s("Admirin' You (feat. Preston Pablo)", 'Karan Aujla, Ikky, Preston Pablo'),
      _s('Insane', 'AP Dhillon, Gurinder Gill, Shinda Kahlon'),
    ];
    for (final song in songs) {
      final l = await svc.find(song);
      if (l != null) found++;
      // ignore: avoid_print
      print('${song.name} / ${song.artist} -> '
          '${l == null ? 'none' : '"${l.songTitle}" by ${l.artist}, ${l.lineCount} lines, lang=${l.language}'}');
    }
    expect(found, greaterThanOrEqualTo(4));
  }, skip: live ? false : 'Set RUN_LIVE=1', timeout: const Timeout(Duration(minutes: 2)));
}
