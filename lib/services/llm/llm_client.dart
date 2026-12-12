import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Configuration for an OpenAI-compatible chat completions endpoint.
///
/// Works with any provider exposing `/chat/completions`:
/// - Google Gemini (free tier, default):
///     LLM_BASE_URL=https://generativelanguage.googleapis.com/v1beta/openai/
///     LLM_MODEL=gemini-2.5-flash
/// - Groq (free tier):   https://api.groq.com/openai/v1/
/// - OpenRouter (:free models): https://openrouter.ai/api/v1/
/// - Ollama (local, no key): http://<host>:11434/v1/
class LlmConfig {
  final String baseUrl;
  final String model;
  final String? apiKey;

  const LlmConfig({required this.baseUrl, required this.model, this.apiKey});

  static const defaultBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/openai/';
  static const defaultModel = 'gemini-2.5-flash';

  /// Build config from .env. Returns null if no usable provider is configured.
  static LlmConfig? fromEnv([Map<String, String>? env]) {
    final e = env ?? (dotenv.isInitialized ? dotenv.env : const <String, String>{});
    final baseUrl = _nonEmpty(e['LLM_BASE_URL']) ?? defaultBaseUrl;
    final model = _nonEmpty(e['LLM_MODEL']) ?? defaultModel;
    final apiKey = _nonEmpty(e['LLM_API_KEY']) ?? _nonEmpty(e['GEMINI_API_KEY']);

    // Local servers (Ollama, LM Studio) don't need a key; hosted ones do.
    if (apiKey == null && !_isLocal(baseUrl)) return null;
    return LlmConfig(baseUrl: baseUrl, model: model, apiKey: apiKey);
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

  /// Short human label, e.g. "gemini-2.5-flash".
  String get label => model;
}

class LlmException implements Exception {
  final String message;
  final int? statusCode;
  LlmException(this.message, {this.statusCode});

  bool get isRateLimited => statusCode == 429;

  @override
  String toString() => 'LlmException($statusCode): $message';
}

/// Minimal OpenAI-compatible chat client that returns parsed JSON.
class LlmClient {
  final LlmConfig config;
  final Dio _dio;

  LlmClient(this.config, {Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: config.baseUrl.endsWith('/')
                  ? config.baseUrl
                  : '${config.baseUrl}/',
              connectTimeout: const Duration(seconds: 15),
              // Whole-song translation can take a while, esp. on local models.
              receiveTimeout: const Duration(seconds: 180),
            ));

  /// Send a chat request and parse the reply as a JSON object.
  Future<Map<String, dynamic>> chatJson({
    required String system,
    required String user,
    double temperature = 0.2,
  }) async {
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
          'messages': [
            {'role': 'system', 'content': system},
            {'role': 'user', 'content': user},
          ],
        },
      );
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      final msg = switch (code) {
        401 || 403 => 'API key rejected by ${config.baseUrl}',
        429 => 'Free-tier rate limit hit. Try again in a minute.',
        _ => e.message ?? 'Network error',
      };
      throw LlmException(msg, statusCode: code);
    }

    final data = response.data is String
        ? jsonDecode(response.data as String)
        : response.data;
    final content = data['choices']?[0]?['message']?['content'];
    if (content is! String || content.trim().isEmpty) {
      throw LlmException('Empty response from model');
    }
    return extractJsonObject(content);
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
      throw LlmException('Model reply was not JSON');
    }
    try {
      final decoded = jsonDecode(t.substring(start, end + 1));
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException catch (e) {
      throw LlmException('Could not parse model JSON: ${e.message}');
    }
    throw LlmException('Model reply was not a JSON object');
  }
}
