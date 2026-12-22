import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../models/song.dart';
import 'llm/llm_client.dart';

class SourceLink {
  final String title;
  final String url;
  const SourceLink(this.title, this.url);
}

/// What a song is about, for songs with no lyrics available.
class SongAbout {
  /// False when the AI doesn't know this song (it's told not to guess).
  final bool known;
  final String? summary;
  final List<String> themes;

  /// Web pages the answer was grounded on (web search only).
  final List<SourceLink> sources;

  /// True: from live web search. False: the AI's own general knowledge.
  final bool fromWeb;
  final String confidence;

  const SongAbout({
    required this.known,
    required this.fromWeb,
    this.summary,
    this.themes = const [],
    this.sources = const [],
    this.confidence = 'low',
  });
}

/// Explains a song without its lyrics.
///
/// 1. Gemini with Google Search grounding (Interactions API), with sources.
///    Needs a project with search quota: free keys get 429 (tested), in
///    which case it's skipped for the rest of the session.
/// 2. Otherwise the model's own knowledge, instructed to say it doesn't
///    know rather than guess (live: says "unknown" for obscure/fake songs,
///    answers for well-known ones).
class SongAboutService {
  final LlmConfig? Function() _loadConfig;
  final LlmClient Function(LlmConfig) _clientFor;
  final Dio _dio;

  SongAboutService({
    LlmConfig? Function()? loadConfig,
    LlmClient Function(LlmConfig)? clientFor,
    Dio? dio,
  })  : _loadConfig = loadConfig ?? (() => LlmConfig.fromEnv()),
        _clientFor = clientFor ?? LlmClient.new,
        _dio = dio ??
            Dio(BaseOptions(
              baseUrl: 'https://generativelanguage.googleapis.com/v1beta/',
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 60),
            ));

  static bool _webUnavailable = false;

  @visibleForTesting
  static void resetWebAvailability() => _webUnavailable = false;

  final Map<String, SongAbout> _cache = {};

  Future<SongAbout> explain(Song song) async {
    final cached = _cache[song.id];
    if (cached != null) return cached;

    final config = _loadConfig();
    if (config == null) {
      throw LlmException('Add a free LLM_API_KEY to .env to use this.');
    }

    SongAbout? result;
    if (config.baseUrl.contains('generativelanguage.googleapis.com') &&
        config.apiKey != null &&
        !_webUnavailable) {
      try {
        result = await _fromWeb(song, config);
      } on DioException catch (e) {
        final code = e.response?.statusCode;
        // No search quota on this key/project, or tool not available.
        if (code == 429 || code == 403 || code == 404) _webUnavailable = true;
        debugPrint('Web search unavailable ($code); using model knowledge');
      } catch (e) {
        debugPrint('Web search answer unusable: $e');
      }
    }
    result ??= await _fromKnowledge(song, config);
    return _cache[song.id] = result;
  }

  static String _prompt(Song song, {required bool web}) => '''
${web ? 'Use web search to find out' : 'From your own knowledge only'}: what is the Punjabi song "${song.name}" by ${song.artist} about?
Be strictly honest: if you can't ${web ? 'find reliable information about' : 'specifically recall'} THIS song, set "known" to false and leave the other fields empty. Do not guess from the title. Never quote lyrics.
Reply with JSON only: {"known": true, "confidence": "high|medium|low", "summary": "2-3 sentences: what it's about, who is speaking, the mood", "themes": ["short theme"]}''';

  Future<SongAbout> _fromWeb(Song song, LlmConfig config) async {
    final r = await _dio.post(
      'interactions',
      options: Options(headers: {
        'x-goog-api-key': config.apiKey,
        'Content-Type': 'application/json',
        'Api-Revision': '2026-05-20',
      }),
      data: {
        'model': config.model,
        'input': _prompt(song, web: true),
        'tools': [
          {'type': 'google_search'},
        ],
      },
    );
    return parseInteraction(r.data);
  }

  /// Parse an Interactions API response: the model_output step's text (our
  /// JSON) and its url_citation annotations.
  @visibleForTesting
  static SongAbout parseInteraction(Object? data) {
    final text = StringBuffer();
    final sources = <String, SourceLink>{};
    final steps = data is Map ? data['steps'] : null;
    for (final step in (steps is List ? steps : const [])) {
      if (step is! Map || step['type'] != 'model_output') continue;
      for (final c in (step['content'] as List? ?? const [])) {
        if (c is! Map || c['type'] != 'text') continue;
        text.write(c['text'] ?? '');
        for (final a in (c['annotations'] as List? ?? const [])) {
          if (a is Map && a['type'] == 'url_citation' && a['url'] is String) {
            final url = a['url'] as String;
            sources.putIfAbsent(
                url, () => SourceLink((a['title'] as String?) ?? url, url));
          }
        }
      }
    }
    final json = LlmClient.extractJsonObject(text.toString());
    return _fromJson(json, fromWeb: true, sources: sources.values.toList());
  }

  Future<SongAbout> _fromKnowledge(Song song, LlmConfig config) async {
    final json = await _clientFor(config).chatJson(
      system: 'You explain Punjabi songs to English speakers. You never '
          'invent facts about songs you do not know. Reply with JSON only.',
      user: _prompt(song, web: false),
      schema: const {
        'type': 'object',
        'properties': {
          'known': {'type': 'boolean'},
          'confidence': {'type': 'string'},
          'summary': {'type': 'string'},
          'themes': {
            'type': 'array',
            'items': {'type': 'string'},
          },
        },
        'required': ['known', 'confidence', 'summary', 'themes'],
      },
    );
    return _fromJson(json, fromWeb: false);
  }

  static SongAbout _fromJson(Map<String, dynamic> json,
      {required bool fromWeb, List<SourceLink> sources = const []}) {
    final summary = (json['summary'] as String?)?.trim();
    final known = json['known'] == true && summary != null && summary.isNotEmpty;
    return SongAbout(
      known: known,
      fromWeb: fromWeb,
      summary: known ? summary : null,
      themes: known
          ? [
              for (final t in (json['themes'] as List? ?? const []))
                if (t is String && t.trim().isNotEmpty) t.trim(),
            ]
          : const [],
      sources: known ? sources : const [],
      confidence: (json['confidence'] as String?) ?? 'low',
    );
  }
}
