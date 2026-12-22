import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Configuration for an OpenAI-compatible chat completions endpoint.
///
/// Works with any provider exposing `/chat/completions`:
/// - Google Gemini (free tier, default):
///     LLM_BASE_URL=https://generativelanguage.googleapis.com/v1beta/openai/
///     LLM_MODEL=gemini-flash-latest
/// - Groq (free tier):   https://api.groq.com/openai/v1/
/// - OpenRouter (:free models): https://openrouter.ai/api/v1/
/// - Ollama (local, no key): `http://<host>:11434/v1/`
class LlmConfig {
  final String baseUrl;
  final String model;
  final String? apiKey;

  /// OpenAI-style `reasoning_effort` ("none"/"low"/"medium"/"high"). Thinking
  /// models are much slower at high effort with little gain for lyrics.
  /// Null = don't send (some providers reject unknown params).
  final String? reasoningEffort;

  /// Send `response_format: {type: json_object}` so the provider guarantees
  /// valid JSON (prompt-only JSON broke on long songs with flash-lite).
  final bool jsonMode;

  const LlmConfig({
    required this.baseUrl,
    required this.model,
    this.apiKey,
    this.reasoningEffort,
    this.jsonMode = false,
  });

  static const defaultBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/openai/';
  // Aliases track Google's current models; pinned versions get retired for
  // new keys (gemini-2.5-flash already is). Live test on a 93-line song:
  // flash-lite ~7s, flash ~40-75s, similar quality on idiom/slang.
  static const defaultModel = 'gemini-flash-lite-latest';

  /// Used for "Re-translate (higher quality)".
  static const defaultQualityModel = 'gemini-flash-latest';

  /// Build config from .env. Returns null if no usable provider is configured.
  ///
  /// [highQuality] picks LLM_QUALITY_MODEL (default: Gemini Flash) for the
  /// slower, more nuanced re-translation.
  static LlmConfig? fromEnv([Map<String, String>? env, bool highQuality = false]) {
    final e = env ?? (dotenv.isInitialized ? dotenv.env : const <String, String>{});
    final baseUrl = _nonEmpty(e['LLM_BASE_URL']) ?? defaultBaseUrl;
    final fastModel = _nonEmpty(e['LLM_MODEL']) ?? defaultModel;
    final model = highQuality
        ? (_nonEmpty(e['LLM_QUALITY_MODEL']) ??
            (baseUrl == defaultBaseUrl ? defaultQualityModel : fastModel))
        : fastModel;
    final apiKey = _nonEmpty(e['LLM_API_KEY']) ?? _nonEmpty(e['GEMINI_API_KEY']);

    // Local servers (Ollama, LM Studio) don't need a key; hosted ones do.
    if (apiKey == null && !_isLocal(baseUrl)) return null;
    final isGemini = baseUrl.contains('generativelanguage.googleapis.com');
    // Lite models reject reasoning_effort=none; they don't think by default.
    final effort = _nonEmpty(e['LLM_REASONING_EFFORT']) ??
        (isGemini && !model.contains('lite') ? 'none' : null);
    final jsonEnv = _nonEmpty(e['LLM_JSON_MODE'])?.toLowerCase();
    return LlmConfig(
      baseUrl: baseUrl,
      model: model,
      apiKey: apiKey,
      reasoningEffort: effort == 'off' ? null : effort,
      jsonMode: jsonEnv == null ? isGemini : jsonEnv == 'true',
    );
  }

  static String? _nonEmpty(String? v) {
    if (v == null) return null;
    final t = v.trim();
    if (t.isEmpty || t.startsWith('your_')) return null;
    return t;
  }

  static bool _isLocal(String url) {
    final host = Uri.tryParse(url)?.host ?? '';
    return host == 'localhost' ||
        host == '127.0.0.1' ||
        host.endsWith('.local') ||
        host.startsWith('192.168.') ||
        host.startsWith('10.') ||
        // Tailscale (CGNAT range / MagicDNS) for reaching a home server remotely
        host.startsWith('100.') ||
        host.endsWith('.ts.net');
  }

  /// Short human label, e.g. "gemini-flash-latest".
  String get label => model;
}

class LlmException implements Exception {
  final String message;
  final int? statusCode;

  /// The model replied, but not with usable JSON. Models occasionally emit
  /// malformed JSON (seen ~1 in 6 long songs on flash-lite), so these are
  /// worth one retry.
  final bool isBadOutput;

  LlmException(this.message, {this.statusCode, this.isBadOutput = false});

  bool get isRateLimited => statusCode == 429;

  @override
  String toString() => 'LlmException($statusCode): $message';
}

/// Minimal OpenAI-compatible chat client that returns parsed JSON.
class LlmClient {
  final LlmConfig config;
  final Dio _dio;

  LlmClient(
    this.config, {
    Dio? dio,
    this.retryDelays = const [Duration(seconds: 2), Duration(seconds: 6)],
  }) : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: config.baseUrl.endsWith('/')
                  ? config.baseUrl
                  : '${config.baseUrl}/',
              connectTimeout: const Duration(seconds: 15),
              // Whole-song translation can take a while, esp. on local models.
              receiveTimeout: const Duration(seconds: 180),
            ));

  /// Models that rejected `reasoning_effort` this session.
  static final Set<String> _rejectsReasoning = {};

  @visibleForTesting
  static void resetReasoningSupport() => _rejectsReasoning.clear();

  /// Retry delays for transient errors (503 overloaded, 429 rate limit).
  final List<Duration> retryDelays;

  /// Send a chat request and parse the reply as a JSON object, retrying
  /// transient provider errors.
  ///
  /// [schema] is a JSON Schema for the reply. With JSON mode on, it is sent
  /// as `response_format: json_schema` so the provider enforces the shape
  /// (plain json_object mode still let a glossary entry lose its key).
  Future<Map<String, dynamic>> chatJson({
    required String system,
    required String user,
    double temperature = 0.2,
    Map<String, dynamic>? schema,
  }) async {
    var badOutputRetried = false;
    for (var attempt = 0;; attempt++) {
      try {
        return await _chatJsonOnce(system, user, temperature, schema);
      } on LlmException catch (e) {
        if (e.isBadOutput && !badOutputRetried) {
          badOutputRetried = true;
          continue;
        }
        final transient = e.statusCode == 503 || e.statusCode == 429;
        if (!transient || attempt >= retryDelays.length) rethrow;
        await Future<void>.delayed(retryDelays[attempt]);
      }
    }
  }

  Future<Map<String, dynamic>> _chatJsonOnce(String system, String user,
      double temperature, Map<String, dynamic>? schema) async {
    final Response response;
    try {
      response = await _dio.post(
        'chat/completions',
        options: Options(headers: {
          if (config.apiKey != null) 'Authorization': 'Bearer ${config.apiKey}',
          'Content-Type': 'application/json',
        }),
        data: {
          'model': config.model,
          'temperature': temperature,
          if (config.reasoningEffort != null &&
              !_rejectsReasoning.contains(config.model))
            'reasoning_effort': config.reasoningEffort,
          if (config.jsonMode)
            'response_format': schema == null
                ? {'type': 'json_object'}
                : {
                    'type': 'json_schema',
                    'json_schema': {'name': 'reply', 'schema': schema},
                  },
          'messages': [
            {'role': 'system', 'content': system},
            {'role': 'user', 'content': user},
          ],
        },
      );
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      final detail = providerMessage(e.response?.data);
      final msg = switch (code) {
        401 || 403 => 'API key rejected by ${config.baseUrl}',
        429 => 'Free-tier rate limit hit. Try again in a minute.',
        503 => 'The AI service is overloaded right now. Try again shortly.',
        404 => 'Model "${config.model}" not available'
            '${detail != null ? ': $detail' : ''}. Set LLM_MODEL in .env.',
        _ => detail ?? e.message ?? 'Network error',
      };
      // "*-latest" aliases move to new models that may reject a reasoning
      // level (seen: "Thinking level MINIMAL is not supported"). Drop the
      // parameter for this model and retry once.
      if (code == 400 &&
          config.reasoningEffort != null &&
          !_rejectsReasoning.contains(config.model) &&
          RegExp('thinking|reasoning', caseSensitive: false)
              .hasMatch(detail ?? '')) {
        _rejectsReasoning.add(config.model);
        return _chatJsonOnce(system, user, temperature, schema);
      }
      throw LlmException(msg, statusCode: code);
    }

    final data = response.data is String
        ? jsonDecode(response.data as String)
        : response.data;
    final content = data['choices']?[0]?['message']?['content'];
    if (content is! String || content.trim().isEmpty) {
      throw LlmException('Empty response from model', isBadOutput: true);
    }
    return extractJsonObject(content);
  }

  /// Extract the human-readable error from an OpenAI-style or Gemini-style
  /// (list-wrapped) error body.
  static String? providerMessage(Object? body) {
    try {
      var b = body is String ? jsonDecode(body) : body;
      if (b is List && b.isNotEmpty) b = b.first;
      if (b is Map) {
        final err = b['error'];
        if (err is Map && err['message'] is String) return err['message'] as String;
        if (err is String) return err;
      }
    } catch (_) {}
    return null;
  }

  /// Pull the first JSON object out of a model reply, tolerating
  /// ```json fences and leading/trailing chatter.
  static Map<String, dynamic> extractJsonObject(String text) {
    var t = text.trim();
    final fence = RegExp(r'```(?:json)?\s*([\s\S]*?)```').firstMatch(t);
    if (fence != null) t = fence.group(1)!.trim();

    final start = t.indexOf('{');
    final end = t.lastIndexOf('}');
    if (start < 0 || end <= start) {
      throw LlmException('Model reply was not JSON', isBadOutput: true);
    }
    try {
      final decoded = jsonDecode(t.substring(start, end + 1));
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException catch (e) {
      throw LlmException('Could not parse model JSON: ${e.message}',
          isBadOutput: true);
    }
    throw LlmException('Model reply was not a JSON object', isBadOutput: true);
  }
}
