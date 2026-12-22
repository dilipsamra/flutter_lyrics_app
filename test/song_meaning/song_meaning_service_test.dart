import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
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
    Map<String, dynamic>? schema,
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
      expect(client.calls, (200 / SongMeaningService.chunkSize).ceil());
      // Later chunks get the whole song as context and skip the summary.
      expect(client.lastUser, contains('Full song, for context only'));
      expect(client.lastUser, contains('Unique line 0'));
      expect(client.lastUser, contains('return "summary" as ""'));
      expect(t.summary, 'A made-up test song.');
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

    test('Gemini: fast lite default, Flash for high quality, JSON mode', () {
      final fast = LlmConfig.fromEnv({'LLM_API_KEY': 'k'})!;
      expect(fast.model, 'gemini-flash-lite-latest');
      expect(fast.reasoningEffort, isNull); // lite rejects "none"
      expect(fast.jsonMode, isTrue);
      final hq = LlmConfig.fromEnv({'LLM_API_KEY': 'k'}, true)!;
      expect(hq.model, 'gemini-flash-latest');
      expect(hq.reasoningEffort, 'none');
    });

    test('non-Gemini providers keep their model and skip Gemini params', () {
      final c = LlmConfig.fromEnv({
        'LLM_BASE_URL': 'https://api.groq.com/openai/v1/',
        'LLM_MODEL': 'some-model',
        'LLM_API_KEY': 'k',
      }, true)!;
      expect(c.model, 'some-model');
      expect(c.reasoningEffort, isNull);
      expect(c.jsonMode, isFalse);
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

  test('English lines are flagged and not translated; glossary keeps script',
      () async {
    final t = await SongMeaningService.translateWithLlm(
      _EnglishAwareClient(),
      songId: 's',
      title: 'T',
      artist: 'A',
      lyrics: 'Pind vich\nWe ride all night',
    );
    final pind = t.lines.firstWhere((l) => l.original == 'Pind vich');
    final eng = t.lines.firstWhere((l) => l.original == 'We ride all night');
    expect(pind.isEnglish, isFalse);
    expect(pind.meaning, 'In the village');
    expect(eng.isEnglish, isTrue);
    expect(eng.meaning, isNull); // echoed translation dropped
    expect(eng.displayMeaning, 'We ride all night');
    expect(t.glossary.single.romanized, isNull); // same as term
    expect(SongTranslation.fromJson(t.toJson()).lines.last.isEnglish, isTrue);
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

  group('LlmClient retries', () {
    LlmClient client(List<int> statuses, List<int> seen) {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost/'))
        ..httpClientAdapter = _ScriptedAdapter(statuses, seen);
      return LlmClient(
        const LlmConfig(baseUrl: 'http://localhost/', model: 'fake'),
        dio: dio,
        retryDelays: const [Duration.zero, Duration.zero],
      );
    }

    test('retries 503 then succeeds', () async {
      final seen = <int>[];
      final j = await client([503, 200], seen)
          .chatJson(system: 's', user: 'u');
      expect(j['ok'], true);
      expect(seen, [503, 200]);
    });

    test('gives up after retries with provider message', () async {
      final seen = <int>[];
      await expectLater(
        client([503, 503, 503, 200], seen).chatJson(system: 's', user: 'u'),
        throwsA(isA<LlmException>()
            .having((e) => e.statusCode, 'status', 503)
            .having((e) => e.message, 'message', contains('overloaded'))),
      );
      expect(seen.length, 3);
    });

    test('does not retry auth errors', () async {
      final seen = <int>[];
      await expectLater(
        client([401, 200], seen).chatJson(system: 's', user: 'u'),
        throwsA(isA<LlmException>()),
      );
      expect(seen, [401]);
    });

    test('retries once on malformed JSON, then succeeds', () async {
      final seen = <int>[];
      final j = await client([_badJson, 200], seen)
          .chatJson(system: 's', user: 'u');
      expect(j['ok'], true);
      expect(seen, [_badJson, 200]);
    });

    test('gives up after a second malformed reply', () async {
      final seen = <int>[];
      await expectLater(
        client([_badJson, _badJson, 200], seen).chatJson(system: 's', user: 'u'),
        throwsA(isA<LlmException>().having((e) => e.isBadOutput, 'bad', true)),
      );
      expect(seen.length, 2);
    });

    test('sends schema as json_schema in JSON mode', () async {
      final adapter = _ScriptedAdapter([200], []);
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost/'))
        ..httpClientAdapter = adapter;
      await LlmClient(
        const LlmConfig(
            baseUrl: 'http://localhost/', model: 'fake', jsonMode: true),
        dio: dio,
      ).chatJson(
          system: 's', user: 'u', schema: SongMeaningService.replySchema);
      final rf = adapter.lastBody!['response_format'] as Map;
      expect(rf['type'], 'json_schema');
      expect((rf['json_schema'] as Map)['schema'],
          SongMeaningService.replySchema);
    });

    test('drops reasoning_effort when a model rejects it', () async {
      LlmClient.resetReasoningSupport();
      final adapter = _ScriptedAdapter([_rejectsThinking, 200], []);
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost/'))
        ..httpClientAdapter = adapter;
      final c = LlmClient(
        const LlmConfig(
            baseUrl: 'http://localhost/', model: 'new-flash', reasoningEffort: 'none'),
        dio: dio,
      );
      final j = await c.chatJson(system: 's', user: 'u');
      expect(j['ok'], true);
      expect(adapter.lastBody!.containsKey('reasoning_effort'), isFalse);
      LlmClient.resetReasoningSupport();
    });

    test('404 surfaces Gemini list-wrapped message', () {
      expect(
        LlmClient.providerMessage([
          {'error': {'message': 'model gone'}}
        ]),
        'model gone',
      );
    });
  });

  test('lyricsHash is stable and content-sensitive', () {
    expect(SongMeaningService.lyricsHash('a\nb'),
        SongMeaningService.lyricsHash('a\nb'));
    expect(SongMeaningService.lyricsHash('a\nb'),
        isNot(SongMeaningService.lyricsHash('a\nc')));
  });
}

/// Pseudo-status: HTTP 200 whose message content is malformed JSON.
const _badJson = 299;

/// Pseudo-status: HTTP 400 "Thinking level MINIMAL is not supported".
const _rejectsThinking = 498;

/// Returns the scripted status codes in order; 200 carries a JSON reply.
class _ScriptedAdapter implements HttpClientAdapter {
  final List<int> statuses;
  final List<int> seen;
  Map<String, dynamic>? lastBody;
  var _i = 0;
  _ScriptedAdapter(this.statuses, this.seen);

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    lastBody = options.data is Map<String, dynamic>
        ? options.data as Map<String, dynamic>
        : null;
    final code = statuses[_i++];
    seen.add(code);
    if (code == _rejectsThinking) {
      return ResponseBody.fromString(
          jsonEncode([
            {'error': {'code': 400, 'message': 'Thinking level MINIMAL is not supported for this model.'}}
          ]),
          400,
          headers: {Headers.contentTypeHeader: ['application/json']});
    }
    if (code == _badJson) {
      return ResponseBody.fromString(
          jsonEncode({
            'choices': [
              {'message': {'content': '{"glossary": [{"term": "x", "y."}]}'}}
            ]
          }),
          200,
          headers: {Headers.contentTypeHeader: ['application/json']});
    }
    final body = code == 200
        ? jsonEncode({
            'choices': [
              {'message': {'content': '{"ok": true}'}}
            ]
          })
        : jsonEncode({'error': {'message': 'status $code'}});
    return ResponseBody.fromString(body, code, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

/// Flags any line containing "ride" as English.
class _EnglishAwareClient extends LlmClient {
  _EnglishAwareClient()
      : super(const LlmConfig(baseUrl: 'http://localhost', model: 'fake'));

  @override
  Future<Map<String, dynamic>> chatJson({
    required String system,
    required String user,
    double temperature = 0.2,
    Map<String, dynamic>? schema,
  }) async {
    final lines = RegExp(r'^(\d+): (.*)$', multiLine: true).allMatches(user);
    return {
      'summary': 's',
      'themes': <String>[],
      'glossary': [
        {'term': 'Pind', 'romanized': 'pind', 'meaning': 'village'},
      ],
      'lines': [
        for (final m in lines)
          m.group(2)!.contains('ride')
              ? {'id': int.parse(m.group(1)!), 'english': true,
                 'meaning': m.group(2), 'literal': '', 'note': ''}
              : {'id': int.parse(m.group(1)!), 'english': false,
                 'meaning': 'In the village', 'literal': 'village in', 'note': ''},
      ],
    };
  }
}
