// Live: English-line flagging + glossary terms matchable inline.
// Skipped unless RUN_LIVE=1. Made-up lyrics only.
// ignore_for_file: avoid_print
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/services/llm/llm_client.dart';
import 'package:flutter_lyrics_app/services/song_meaning_service.dart';
import 'package:flutter_lyrics_app/services/term_highlighter.dart';

Map<String, String> _env() => {
      for (final l in File('.env').readAsLinesSync())
        if (l.contains('=') && !l.trim().startsWith('#'))
          l.substring(0, l.indexOf('=')).trim(): l.substring(l.indexOf('=') + 1).trim(),
    };

const _lyrics = '''
[Verse 1]
Pind diyan galiyan vich gabru di gaddi
We ride all night till the morning light
ਮਾਂ ਦੀਆਂ ਦੁਆਵਾਂ ਨਾਲ ਜੱਟ ਨਹੀਂ ਡਰਦਾ
Kudiye tu sunn, baby you know my name
Yaaran naal mehfil, no time for the fame
''';

void main() {
  test('mixed-language made-up song', () async {
    for (final hq in [false, true]) {
      final config = LlmConfig.fromEnv(_env(), hq)!;
      final t = await SongMeaningService.translateWithLlm(LlmClient(config),
          songId: 'x', title: 'Test', artist: 'Test', lyrics: _lyrics);
      final h = TermHighlighter(t.glossary);
      print('== ${config.model}');
      for (final l in t.lines.where((l) => !l.isHeader && !l.isBlank)) {
        final terms = h.find(l.original).map((m) => l.original.substring(m.start, m.end));
        print('${l.isEnglish ? "EN " : "   "}${l.original}\n     -> ${l.isEnglish ? "(shown as-is)" : l.meaning}   terms=$terms');
      }
      final unmatched = t.glossary.where((g) =>
          !t.lines.any((l) => TermHighlighter([g]).find(l.original).isNotEmpty));
      print('glossary: ${t.glossary.map((g) => g.label).join(", ")}');
      print('glossary terms NOT found in lyrics: ${unmatched.map((g) => g.term).toList()}');
      expect(t.lines.firstWhere((l) => l.original.startsWith('We ride')).isEnglish, isTrue);
    }
  }, skip: Platform.environment['RUN_LIVE'] == '1' ? false : 'Set RUN_LIVE=1',
      timeout: const Timeout(Duration(minutes: 4)));
}
