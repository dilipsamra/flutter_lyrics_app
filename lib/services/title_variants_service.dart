import '../models/song.dart';
import 'llm/llm_client.dart';

/// Asks the AI how else a Punjabi song title is commonly spelled online
/// ("Kacherian" / "Kachehriyan" / "Kacheriyan", Gurmukhi), so lyrics
/// searches can retry with those. One fast call, only used after the
/// normal searches fail.
class TitleVariantsService {
  final LlmConfig? Function() _loadConfig;
  final LlmClient Function(LlmConfig) _clientFor;

  TitleVariantsService({
    LlmConfig? Function()? loadConfig,
    LlmClient Function(LlmConfig)? clientFor,
  })  : _loadConfig = loadConfig ?? (() => LlmConfig.fromEnv()),
        _clientFor = clientFor ?? LlmClient.new;

  static const maxVariants = 5;

  static const _schema = {
    'type': 'object',
    'properties': {
      'variants': {
        'type': 'array',
        'items': {'type': 'string'},
      },
    },
    'required': ['variants'],
  };

  Future<List<String>> variants(Song song) async {
    final config = _loadConfig();
    if (config == null) return const [];
    final json = await _clientFor(config).chatJson(
      system: 'You know how Punjabi song titles are romanized on lyrics sites. '
          'Reply with JSON only.',
      user: '''
Song: "${song.name}" by ${song.artist}

List up to $maxVariants other ways this exact title is commonly written on lyrics sites: alternative romanized spellings (e.g. "Kacherian" / "Kachehriyan" / "Kacheriyan", "Ch" / "Vich"), and the Gurmukhi spelling. Do not translate it into English and do not invent different titles. Omit the original spelling.

JSON: {"variants": ["..."]}''',
      schema: _schema,
    );
    final original = song.name.trim().toLowerCase();
    final seen = <String>{};
    return [
      for (final v in (json['variants'] as List? ?? const []))
        if (v is String &&
            v.trim().isNotEmpty &&
            v.trim().toLowerCase() != original &&
            seen.add(v.trim().toLowerCase()))
          v.trim(),
    ].take(maxVariants).toList();
  }
}
