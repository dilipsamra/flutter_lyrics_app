// Live check against the configured LLM provider. Skipped unless RUN_LIVE=1:
//   RUN_LIVE=1 flutter test test/live
// Uses original, made-up lyric lines (no copyrighted lyrics).
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/services/llm/llm_client.dart';
import 'package:flutter_lyrics_app/services/song_meaning_service.dart';

Map<String, String> _readEnv() {
  final f = File('.env');
  if (!f.existsSync()) return {};
  final out = <String, String>{};
  for (final line in f.readAsLinesSync()) {
    final i = line.indexOf('=');
    if (line.trim().startsWith('#') || i <= 0) continue;
    out[line.substring(0, i).trim()] = line.substring(i + 1).trim();
  }
  return out;
}

const _madeUpLyrics = '''
[Chorus]
Pind diyan galiyan vich teri yaad aundi
Jatt da dil kudiye tere naal laggda
Pind diyan galiyan vich teri yaad aundi

[Verse 1]
Gaddi kaali rakhi, yaaran naal jaana
Maa diyan duawan naal jagg jitt jaana
''';

void main() {
  final live = Platform.environment['RUN_LIVE'] == '1';

  test('LLM translates a made-up Punjabi song', () async {
    final config = LlmConfig.fromEnv(_readEnv());
    expect(config, isNotNull, reason: 'Set LLM_API_KEY in .env');

    final sw = Stopwatch()..start();
    final t = await SongMeaningService.translateWithLlm(
      LlmClient(config!),
      songId: 'live-test',
      title: 'Pind Diyan Galiyan',
      artist: 'Test Artist',
      lyrics: _madeUpLyrics,
    );
    sw.stop();

    // ignore: avoid_print
    print('model=${config.model} time=${sw.elapsedMilliseconds}ms\n'
        'summary: ${t.summary}\nthemes: ${t.themes}\n'
        'glossary: ${t.glossary.map((g) => '${g.term}=${g.meaning}').join('; ')}\n'
        '${t.lines.where((l) => l.meaning != null).map((l) => '  ${l.original.trim()}\n   -> ${l.meaning}${l.note != null ? '  [${l.note}]' : ''}').join('\n')}');

    expect(t.hasMeaning, isTrue);
    expect(t.lines.length, _madeUpLyrics.split('\n').length);
    expect(t.lines.where((l) => !l.isHeader && !l.isBlank)
        .every((l) => l.meaning != null), isTrue);
  }, skip: live ? false : 'Set RUN_LIVE=1 to call the real LLM API',
      timeout: const Timeout(Duration(minutes: 3)));
}
