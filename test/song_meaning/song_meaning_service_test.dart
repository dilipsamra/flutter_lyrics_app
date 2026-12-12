import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/models/song_translation.dart';
import 'package:flutter_lyrics_app/services/llm/llm_client.dart';
import 'package:flutter_lyrics_app/services/song_meaning_service.dart';

/// Fake client that answers every id it is asked about.
class _FakeClient extends LlmClient {
  final double answerFraction;
  int calls = 0;
  String? lastUser;

  _FakeClient({this.answerFraction = 1.0})
      : super(const LlmConfig(baseUrl: 'http://localhost', model: 'fake'));

  @override
  Future<Map<String, dynamic>> chatJson({
    required String system,
    required String user,
    double temperature = 0.2,
  }) async {
    calls++;
    lastUser = user;
    final ids = RegExp(r'^(\d+): ', multiLine: true)
        .allMatches(user)
        .map((m) => int.parse(m.group(1)!))
        .toList();
    final answered = ids.take((ids.length * answerFraction).floor());
    return {
      'summary': 'A made-up test song.',
      'themes': ['testing'],
      'glossary': [
        {'term': 'kudi', 'meaning': 'girl'},
      ],
      'lines': [
        for (final id in answered)
          {'id': id, 'meaning': 'meaning $id', 'literal': 'literal $id', 'note': ''},
      ],
    };
  }
}

const _lyrics = '''
[Chorus]
Line alpha
Line beta

[Verse 1]
Line gamma
Line alpha
''';

void main() {
  group('PreparedLyrics', () {
    test('marks headers/blanks and dedupes repeated lines', () {
      final p = PreparedLyrics.from(_lyrics);
      expect(p.unique, ['Line alpha', 'Line beta', 'Line gamma']);
      final headers = p.lines.where((l) => l.isHeader).length;
      expect(headers, 2);
      // Both "Line alpha" occurrences map to the same unique index.
      final alpha = p.lines.where((l) => l.text == 'Line alpha');
      expect(alpha.map((l) => l.uniqueIndex).toSet(), {0});
    });
  });

  group('translateWithLlm', () {
    test('maps meanings back onto every original line', () async {
      final t = await SongMeaningService.translateWithLlm(
        _FakeClient(),
        songId: 's1',
        title: 'Test',
        artist: 'Tester',
        lyrics: _lyrics,
      );
      expect(t.lines.length, _lyrics.split('\n').length);
      expect(t.summary, 'A made-up test song.');
      expect(t.source, 'ai');
      expect(t.isRough, isFalse);

      final alphas = t.lines.where((l) => l.original == 'Line alpha');
      expect(alphas.every((l) => l.meaning == 'meaning 1'), isTrue);
      final chorus = t.lines.firstWhere((l) => l.isHeader);
      expect(chorus.displayMeaning, '[Chorus]');
      expect(t.glossary.single.term, 'kudi');
    });

    test('rejects badly incomplete model output', () async {
      expect(
        () => SongMeaningService.translateWithLlm(
          _FakeClient(answerFraction: 0.3),
          songId: 's1',
          title: 'Test',
          artist: 'Tester',
          lyrics: _lyrics,
        ),
        throwsA(isA<LlmException>()),
      );
    });

    test('chunks long songs', () async {
      final long = List.generate(200, (i) => 'Unique line $i').join('\n');
      final client = _FakeClient();
      final t = await SongMeaningService.translateWithLlm(
        client,
        songId: 's2',
        title: 'Long',
        artist: 'Tester',
        lyrics: long,
      );
      expect(client.calls, 3);
      expect(t.lines.every((l) => l.meaning != null), isTrue);
    });
  });

  group('LlmClient.extractJsonObject', () {
    test('handles code fences and chatter', () {
      final j = LlmClient.extractJsonObject(
          'Sure:\n```json\n{"summary": "x"}\n```\nDone');
      expect(j['summary'], 'x');
    });

    test('throws on non-JSON', () {
      expect(() => LlmClient.extractJsonObject('no json here'),
          throwsA(isA<LlmException>()));
    });
  });

  group('LlmConfig.fromEnv', () {
    test('null without key for hosted provider', () {
      expect(LlmConfig.fromEnv({}), isNull);
      expect(LlmConfig.fromEnv({'LLM_API_KEY': 'your_key_here'}), isNull);
    });

    test('defaults to Gemini with key', () {
      final c = LlmConfig.fromEnv({'GEMINI_API_KEY': 'abc'})!;
      expect(c.baseUrl, LlmConfig.defaultBaseUrl);
      expect(c.model, LlmConfig.defaultModel);
    });

    test('local Ollama needs no key', () {
      final c = LlmConfig.fromEnv({
        'LLM_BASE_URL': 'http://mac-mini.local:11434/v1/',
        'LLM_MODEL': 'gemma3:12b',
      })!;
      expect(c.apiKey, isNull);
      expect(c.model, 'gemma3:12b');
    });
  });

  group('human translations', () {
    const human = '''
[Chorus]
Meaning alpha
Meaning beta

[Verse 1]
Meaning gamma
Meaning alpha
''';

    test('aligns line by line when counts match', () {
      final t = SongMeaningService.fromHumanTranslation(
          songId: 's', lyrics: _lyrics, human: human, url: 'u');
      expect(t.source, 'genius');
      expect(t.isRough, isFalse);
      expect(t.hasLineMeanings, isTrue);
      expect(t.lines.firstWhere((l) => l.original == 'Line gamma').meaning,
          'Meaning gamma');
      expect(t.humanTranslationUrl, 'u');
    });

    test('keeps as block when counts differ', () {
      final t = SongMeaningService.fromHumanTranslation(
          songId: 's', lyrics: _lyrics, human: 'Only one line');
      expect(t.hasLineMeanings, isFalse);
      expect(t.hasHumanTranslation, isTrue);
    });

    test('is passed to the model as a reference and kept on result', () async {
      final client = _FakeClient();
      final t = await SongMeaningService.translateWithLlm(
        client,
        songId: 's',
        title: 'T',
        artist: 'A',
        lyrics: _lyrics,
        humanTranslation: human,
      );
      expect(client.lastUser, contains('Human translation:'));
      expect(client.lastUser, contains('Meaning gamma'));
      expect(t.hasHumanTranslation, isTrue);
      expect(t.source, 'ai');
    });

    test('survives JSON round-trip', () {
      final t = SongMeaningService.fromHumanTranslation(
          songId: 's', lyrics: _lyrics, human: human, url: 'u');
      final back = SongTranslation.fromJson(t.toJson());
      expect(back.humanTranslation, human);
      expect(back.humanTranslationUrl, 'u');
      expect(back.lines.length, t.lines.length);
    });
  });

  test('lyricsHash is stable and content-sensitive', () {
    expect(SongMeaningService.lyricsHash('a\nb'),
        SongMeaningService.lyricsHash('a\nb'));
    expect(SongMeaningService.lyricsHash('a\nb'),
        isNot(SongMeaningService.lyricsHash('a\nc')));
  });
}
