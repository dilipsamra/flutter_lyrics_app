// End-to-end: real Genius lyrics -> configured LLM. Skipped unless RUN_LIVE=1.
// Prints statistics only; never lyrics or translated text.
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/services/genius_service.dart';
import 'package:flutter_lyrics_app/services/llm/llm_client.dart';
import 'package:flutter_lyrics_app/services/song_meaning_service.dart';

void main() {
  final live = Platform.environment['RUN_LIVE'] == '1';

  test('Genius lyrics translate end to end', () async {
    dotenv.testLoad(fileInput: File('.env').readAsStringSync());
    final config = LlmConfig.fromEnv(dotenv.env)!;
    final genius = GeniusService();

    for (final (title, artist) in [
      ('295', 'Sidhu Moose Wala'), // Gurmukhi on Genius
      ('Excuses', 'AP Dhillon, Gurinder Gill'), // romanized + human translation
    ]) {
      final lyrics = await genius.getLyrics(title, artist);
      final human = await genius.findEnglishTranslation(title, artist);
      final sw = Stopwatch()..start();
      final t = await SongMeaningService.translateWithLlm(
        LlmClient(config),
        songId: title,
        title: title,
        artist: artist,
        lyrics: lyrics.lyrics,
        humanTranslation: human?.lyrics,
      );
      sw.stop();
      final content = t.lines.where((l) => !l.isHeader && !l.isBlank);
      final translated = content.where((l) => l.meaning != null).length;
      // ignore: avoid_print
      print('$title: lang=${lyrics.language} human=${human != null} '
          'time=${sw.elapsedMilliseconds}ms lines=$translated/${content.length} '
          'summary=${t.hasMeaning} themes=${t.themes.length} '
          'glossary=${t.glossary.length} notes=${content.where((l) => l.note != null).length}');
      expect(translated / content.length, greaterThan(0.9));
    }
  }, skip: live ? false : 'Set RUN_LIVE=1 to call Genius + LLM',
      timeout: const Timeout(Duration(minutes: 5)));
}
