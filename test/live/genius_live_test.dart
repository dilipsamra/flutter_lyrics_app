// Live check of Genius matching + English-translation lookup.
// Skipped unless RUN_LIVE=1. Prints metadata only (never lyrics text).
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/services/genius_service.dart';

const _tracks = [
  ('Lover', 'Diljit Dosanjh'),
  ('Brown Munde', 'AP Dhillon, Gurinder Gill, Shinda Kahlon'),
  ('295', 'Sidhu Moose Wala'),
  ('Softly', 'Karan Aujla'),
  ('Excuses', 'AP Dhillon, Gurinder Gill'),
  ('With You', 'AP Dhillon'),
];

void main() {
  final live = Platform.environment['RUN_LIVE'] == '1';

  test('Genius matching on real Punjabi tracks', () async {
    dotenv.testLoad(fileInput: File('.env').readAsStringSync());
    final genius = GeniusService();
    for (final (title, artist) in _tracks) {
      final hit = await genius.searchSong(title, artist);
      final r = hit?['result'];
      final match = r == null
          ? 'NO MATCH'
          : '"${r['title']}" by ${r['primary_artist']['name']}';
      String tr;
      try {
        final t = await genius.findEnglishTranslation(title, artist);
        tr = t == null
            ? 'none'
            : '"${t.songTitle}" (${t.lineCount} lines)';
      } catch (e, st) {
        tr = 'error: $e\n${st.toString().split('\n').take(5).join('\n')}';
      }
      // ignore: avoid_print
      print('$title / $artist\n   original: $match\n   english:  $tr');
    }
  }, skip: live ? false : 'Set RUN_LIVE=1 to call Genius',
      timeout: const Timeout(Duration(minutes: 3)));
}
