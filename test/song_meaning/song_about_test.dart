import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/models/song.dart';
import 'package:flutter_lyrics_app/services/llm/llm_client.dart';
import 'package:flutter_lyrics_app/services/song_about_service.dart';

final _song = Song(
    id: 's', name: 'Test Song', artist: 'Test Singh', album: '',
    durationMs: 0, spotifyUrl: '');

class _KnowledgeClient extends LlmClient {
  final Map<String, dynamic> reply;
  int calls = 0;
  _KnowledgeClient(this.reply)
      : super(const LlmConfig(baseUrl: 'http://localhost', model: 'm'));
  @override
  Future<Map<String, dynamic>> chatJson({
    required String system,
    required String user,
    double temperature = 0.2,
    Map<String, dynamic>? schema,
  }) async {
    calls++;
    return reply;
  }
}

/// Answers every request with [status] and [body].
class _Adapter implements HttpClientAdapter {
  final int status;
  final Object body;
  int calls = 0;
  _Adapter(this.status, this.body);
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? s, Future<void>? c) async {
    calls++;
    return ResponseBody.fromString(jsonEncode(body), status,
        headers: {Headers.contentTypeHeader: ['application/json']});
  }
  @override
  void close({bool force = false}) {}
}

const _gemini = LlmConfig(
    baseUrl: 'https://generativelanguage.googleapis.com/v1beta/openai/',
    model: 'gemini-x',
    apiKey: 'k');

void main() {
  setUp(SongAboutService.resetWebAvailability);

  test('parses Interactions output text and url citations', () {
    final a = SongAboutService.parseInteraction({
      'steps': [
        {'type': 'google_search_call', 'arguments': {'queries': ['q']}},
        {
          'type': 'model_output',
          'content': [
            {
              'type': 'text',
              'text': '```json\n{"known": true, "confidence": "high", "summary": "About a village fair.", "themes": ["nostalgia"]}\n```',
              'annotations': [
                {'type': 'url_citation', 'url': 'https://a.example', 'title': 'A'},
                {'type': 'url_citation', 'url': 'https://a.example', 'title': 'A'},
              ],
            }
          ],
        },
      ],
    });
    expect(a.known, isTrue);
    expect(a.fromWeb, isTrue);
    expect(a.summary, 'About a village fair.');
    expect(a.sources.single.url, 'https://a.example');
  });

  test('no search quota (429) -> model knowledge, web skipped afterwards', () async {
    final adapter = _Adapter(429, {'error': {'message': 'quota'}});
    final client = _KnowledgeClient({
      'known': true, 'confidence': 'high', 'summary': 'Known song.', 'themes': ['x'],
    });
    final svc = SongAboutService(
      loadConfig: () => _gemini,
      clientFor: (_) => client,
      dio: Dio()..httpClientAdapter = adapter,
    );
    final a = await svc.explain(_song);
    expect(a.fromWeb, isFalse);
    expect(a.summary, 'Known song.');
    // Second song: web not retried this session.
    final other = Song(id: 't', name: 'Other', artist: 'X', album: '', durationMs: 0, spotifyUrl: '');
    await svc.explain(other);
    expect(adapter.calls, 1);
  });

  test('unknown song is reported as unknown, never guessed', () async {
    final svc = SongAboutService(
      loadConfig: () => const LlmConfig(baseUrl: 'http://localhost', model: 'm'),
      clientFor: (_) => _KnowledgeClient({
        'known': false, 'confidence': 'low', 'summary': '', 'themes': <String>[],
      }),
    );
    final a = await svc.explain(_song);
    expect(a.known, isFalse);
    expect(a.summary, isNull);
  });

  test('results are cached per song', () async {
    final client = _KnowledgeClient({
      'known': true, 'confidence': 'high', 'summary': 'S', 'themes': <String>[],
    });
    final svc = SongAboutService(
      loadConfig: () => const LlmConfig(baseUrl: 'http://localhost', model: 'm'),
      clientFor: (_) => client,
    );
    await svc.explain(_song);
    await svc.explain(_song);
    expect(client.calls, 1);
  });
}
