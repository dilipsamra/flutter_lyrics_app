import 'dart:convert';
import 'package:drift/drift.dart' as drift;
import 'package:flutter/foundation.dart';
import '../database/translation_database.dart';
import '../models/lyrics.dart';
import '../models/song.dart';
import '../models/song_translation.dart';
import 'llm/llm_client.dart';
import 'translation_service.dart';

/// Translates a whole song for *meaning* in one LLM call (with full song
/// context), caches it per Spotify track, and falls back to offline engines
/// when no AI provider is configured or the call fails.
class SongMeaningService {
  final LlmConfig? Function(bool highQuality) _loadConfig;
  final TranslationDatabase? Function() _db;
  final TranslationService _fallback;
  final Future<Lyrics?> Function(Song song)? _findHumanTranslation;
  final LlmClient Function(LlmConfig config) _clientFor;

  /// Max unique lines per LLM request. Output tokens dominate latency, so
  /// longer songs are split and the chunks run in parallel (each sees the
  /// full song for context). A 93-line song took ~83s as one request.
  static const chunkSize = 40;

  /// Parallel requests per song; keeps well under free-tier RPM limits.
  static const maxParallel = 3;

  SongMeaningService({
    LlmConfig? Function(bool highQuality)? loadConfig,
    TranslationDatabase? Function()? db,
    TranslationService? fallback,
    Future<Lyrics?> Function(Song song)? findHumanTranslation,
    LlmClient Function(LlmConfig config)? clientFor,
  })  : _findHumanTranslation = findHumanTranslation,
        _clientFor = clientFor ?? LlmClient.new,
        _loadConfig = loadConfig ?? ((hq) => LlmConfig.fromEnv(null, hq)),
        _db = db ?? (() => TranslationDatabase.shared),
        _fallback = fallback ?? TranslationService();

  bool get aiAvailable => _loadConfig(false) != null;
  String? aiModel({bool highQuality = false}) =>
      _loadConfig(highQuality)?.label;

  // ---------------------------------------------------------------- cache

  /// Saved translation for [songId] if it was made from these [lyrics].
  /// [anyLyrics] skips the check (used when the lyrics themselves were
  /// rebuilt from the saved translation).
  Future<SongTranslation?> getCached(String songId, String lyrics,
      {bool anyLyrics = false}) async {
    try {
      final row = await _db()?.getSongTranslation(songId);
      if (row == null) return null;
      if (!anyLyrics && row.lyricsHash != lyricsHash(lyrics)) return null;
      return SongTranslation.fromJson(
        jsonDecode(row.payload) as Map<String, dynamic>,
      ).copyWith(fromCache: true);
    } catch (e) {
      debugPrint('Song translation cache read failed: $e');
      return null;
    }
  }

  /// Original lyrics rebuilt from a saved translation, so saved songs open
  /// offline or when no lyrics source has them (e.g. pasted lyrics).
  Future<String?> savedLyrics(String songId) async {
    final cached = await getCached(songId, '', anyLyrics: true);
    if (cached == null) return null;
    return cached.lines.map((l) => l.original).join('\n');
  }

  @visibleForTesting
  Future<void> saveForTesting(SongTranslation t, String lyrics, Song song) =>
      _save(t, lyrics, song);

  Future<void> _save(SongTranslation t, String lyrics, Song song) async {
    try {
      await _db()?.saveSongTranslation(SongTranslationsCompanion.insert(
        songId: t.songId,
        payload: jsonEncode(t.toJson()),
        source: t.source,
        lyricsHash: lyricsHash(lyrics),
        songJson: drift.Value(jsonEncode(song.toJson())),
      ));
    } catch (e) {
      debugPrint('Song translation cache write failed: $e');
    }
  }

  /// Songs translated before, newest first, for the library screen.
  Future<List<SavedSongTranslation>> listSaved() async {
    final rows = await _db()?.getSavedSongTranslations() ?? const [];
    final out = <SavedSongTranslation>[];
    for (final r in rows) {
      try {
        out.add(SavedSongTranslation(
          song: Song.fromJson(jsonDecode(r.songJson!) as Map<String, dynamic>),
          translation: SongTranslation.fromJson(
                  jsonDecode(r.payload) as Map<String, dynamic>)
              .copyWith(fromCache: true),
          savedAt: r.createdAt,
        ));
      } catch (e) {
        debugPrint('Skipping unreadable saved translation ${r.songId}: $e');
      }
    }
    return out;
  }

  Future<void> deleteSaved(String songId) async {
    await _db()?.deleteSongTranslation(songId);
  }

  // ------------------------------------------------------------ translate

  Future<SongTranslation> translate(
    Song song,
    String lyrics, {
    bool forceRefresh = false,
    bool highQuality = false,
  }) async {
    if (!forceRefresh) {
      final cached = await getCached(song.id, lyrics);
      if (cached != null) return cached;
    }

    // A human translation from Genius contributors beats any model on
    // slang and cultural meaning; use it when one exists.
    Lyrics? human;
    if (_findHumanTranslation != null) {
      try {
        final h = await _findHumanTranslation!(song);
        if (h != null && !h.isEmpty) human = h;
      } catch (e) {
        debugPrint('Human translation lookup failed: $e');
      }
    }

    Future<SongTranslation> viaAi(LlmConfig c) => translateWithLlm(
          _clientFor(c),
          songId: song.id,
          title: song.name,
          artist: song.artist,
          lyrics: lyrics,
          humanTranslation: human?.lyrics,
          humanTranslationUrl: human?.sourceUrl,
        );

    final config = _loadConfig(highQuality);
    String? aiError;
    if (config != null) {
      try {
        final result = await viaAi(config);
        await _save(result, lyrics, song);
        return result;
      } on LlmException catch (e) {
        aiError = e.message;
        // The higher-quality model is often overloaded on the free tier;
        // the fast model usually isn't. Better a good answer than an error.
        final fast = highQuality && e.statusCode == 503 ? _loadConfig(false) : null;
        if (fast != null && fast.model != config.model) {
          try {
            final result = await viaAi(fast);
            await _save(result, lyrics, song);
            return result.copyWith(
                warning: 'The higher-quality model is busy right now, so the '
                    'fast model was used. Try again later.');
          } on LlmException catch (e2) {
            aiError = e2.message;
          }
        }
      } catch (e) {
        aiError = 'AI translation failed: $e';
      }
    }

    if (human != null) {
      final result = fromHumanTranslation(
        songId: song.id,
        lyrics: lyrics,
        human: human.lyrics,
        url: human.sourceUrl,
      );
      await _save(result, lyrics, song);
      return aiError == null ? result : result.copyWith(warning: aiError);
    }

    // Machine fallbacks are not cached: they're low quality and we want the
    // AI version next time it's available.
    final fallback = await _offlineTranslate(song.id, lyrics);
    return fallback.copyWith(
      warning: aiError ??
          'Rough word-by-word translation. Add a free LLM_API_KEY to .env '
              'for full meaning (see README).',
    );
  }

  /// Pure LLM path; public for testing with a fake client.
  static Future<SongTranslation> translateWithLlm(
    LlmClient client, {
    required String songId,
    required String title,
    required String artist,
    required String lyrics,
    String? humanTranslation,
    String? humanTranslationUrl,
  }) async {
    final prepared = PreparedLyrics.from(lyrics);
    if (prepared.unique.isEmpty) {
      throw LlmException('No lyrics to translate');
    }

    final results = <int, Map<String, dynamic>>{};
    String? summary;
    final themes = <String>[];
    final glossary = <String, SlangTerm>{};

    final chunks = <Map<int, String>>[
      for (var start = 0; start < prepared.unique.length; start += chunkSize)
        {
          for (var i = start;
              i < (start + chunkSize).clamp(0, prepared.unique.length);
              i++)
            i + 1: prepared.unique[i],
        },
    ];
    // Full song context only matters when the model sees part of it.
    final context = chunks.length > 1 ? prepared.unique.join('\n') : null;

    final replies = <Map<String, dynamic>>[];
    for (var b = 0; b < chunks.length; b += maxParallel) {
      final batch = chunks.skip(b).take(maxParallel).toList();
      replies.addAll(await Future.wait([
        for (final (i, chunk) in batch.indexed)
          client.chatJson(
            system: _systemPrompt,
            schema: replySchema,
            user: _userPrompt(title, artist, chunk,
                // Only the first chunk writes summary/themes.
                isContinuation: b + i > 0,
                fullSongContext: context,
                reference: humanTranslation),
          ),
      ]));
    }

    for (final (i, json) in replies.indexed) {
      final chunk = chunks[i];
      summary ??= _str(json['summary']);
      for (final t in (json['themes'] as List? ?? const [])) {
        final s = _str(t);
        if (s != null && !themes.contains(s)) themes.add(s);
      }
      for (final g in (json['glossary'] as List? ?? const [])) {
        if (g is! Map) continue;
        final term = _str(g['term']);
        final meaning = _str(g['meaning']);
        final romanized = _str(g['romanized']);
        if (term != null && meaning != null) {
          glossary.putIfAbsent(
              term.toLowerCase(),
              () => SlangTerm(
                  term: term,
                  meaning: meaning,
                  romanized:
                      romanized?.toLowerCase() == term.toLowerCase() ? null : romanized));
        }
      }
      for (final l in (json['lines'] as List? ?? const [])) {
        if (l is! Map) continue;
        final id = l['id'] is int ? l['id'] as int : int.tryParse('${l['id']}');
        if (id != null && chunk.containsKey(id)) {
          results[id] = Map<String, dynamic>.from(l);
        }
      }
    }

    final coverage = results.length / prepared.unique.length;
    if (coverage < 0.7) {
      throw LlmException(
          'Model only translated ${(coverage * 100).round()}% of lines');
    }

    final lines = prepared.lines.map((p) {
      if (p.uniqueIndex == null) {
        return LineTranslation(original: p.text, isHeader: p.isHeader);
      }
      final r = results[p.uniqueIndex! + 1];
      final english = r?['english'] == true;
      return LineTranslation(
        original: p.text,
        isEnglish: english,
        // English lines are shown as-is; drop any echoed "translation".
        meaning: english ? null : _str(r?['meaning']),
        literal: english ? null : _str(r?['literal']),
        note: _str(r?['note']),
      );
    }).toList();

    return SongTranslation(
      songId: songId,
      summary: summary,
      themes: themes.take(6).toList(),
      lines: lines,
      glossary: glossary.values.take(15).toList(),
      humanTranslation: humanTranslation,
      humanTranslationUrl: humanTranslationUrl,
      source: 'ai',
      sourceLabel: client.config.label,
    );
  }

  /// Build a translation from a Genius human translation alone. Lines are
  /// aligned only when the content-line counts match exactly; otherwise the
  /// text is kept as a block for the Meaning view.
  static SongTranslation fromHumanTranslation({
    required String songId,
    required String lyrics,
    required String human,
    String? url,
  }) {
    final prepared = PreparedLyrics.from(lyrics);
    final humanLines = PreparedLyrics.from(human)
        .lines
        .where((l) => l.uniqueIndex != null)
        .map((l) => l.text.trim())
        .toList();
    final contentCount =
        prepared.lines.where((l) => l.uniqueIndex != null).length;
    final aligned = humanLines.length == contentCount;

    var k = 0;
    return SongTranslation(
      songId: songId,
      lines: [
        for (final p in prepared.lines)
          LineTranslation(
            original: p.text,
            isHeader: p.isHeader,
            meaning: aligned && p.uniqueIndex != null ? humanLines[k++] : null,
          ),
      ],
      humanTranslation: human,
      humanTranslationUrl: url,
      source: 'genius',
      sourceLabel: 'Genius English Translations',
    );
  }

  Future<SongTranslation> _offlineTranslate(String songId, String lyrics) async {
    final prepared = PreparedLyrics.from(lyrics);
    final isGurmukhi = RegExp(r'[਀-੿]').hasMatch(lyrics);

    if (isGurmukhi) {
      // Google handles Gurmukhi well; it does NOT handle romanized Punjabi.
      final t = await _fallback.translateToEnglish(lyrics, sourceLanguage: 'pa');
      final out = t.translatedText.split('\n');
      return SongTranslation(
        songId: songId,
        lines: [
          for (var i = 0; i < prepared.lines.length; i++)
            LineTranslation(
              original: prepared.lines[i].text,
              isHeader: prepared.lines[i].isHeader,
              meaning: prepared.lines[i].uniqueIndex == null || i >= out.length
                  ? null
                  : out[i],
            ),
        ],
        source: 'google',
        sourceLabel: 'Google Translate',
        isRough: true,
      );
    }

    final results =
        await _fallback.translatePunjabiLyricsDetailed(prepared.unique);
    return SongTranslation(
      songId: songId,
      lines: prepared.lines.map((p) {
        if (p.uniqueIndex == null) {
          return LineTranslation(original: p.text, isHeader: p.isHeader);
        }
        final r = results[p.uniqueIndex!];
        return LineTranslation(
          original: p.text,
          meaning: r.naturalTranslation,
          literal: r.literalTranslation,
          note: r.culturalNotes,
        );
      }).toList(),
      source: 'offline-glossary',
      sourceLabel: 'Offline glossary',
      isRough: true,
    );
  }

  // -------------------------------------------------------------- prompts

  /// Enforced reply shape (sent as structured-output schema when the
  /// provider supports it). Every field is required so entries can't lose
  /// keys; empty strings/arrays stand in for "nothing to say".
  static const Map<String, dynamic> replySchema = {
    'type': 'object',
    'properties': {
      'summary': {'type': 'string'},
      'themes': {
        'type': 'array',
        'items': {'type': 'string'},
      },
      'lines': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'id': {'type': 'integer'},
            'english': {'type': 'boolean'},
            'meaning': {'type': 'string'},
            'literal': {'type': 'string'},
            'note': {'type': 'string'},
          },
          'required': ['id', 'english', 'meaning', 'literal', 'note'],
        },
      },
      'glossary': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'term': {'type': 'string'},
            'romanized': {'type': 'string'},
            'meaning': {'type': 'string'},
          },
          'required': ['term', 'romanized', 'meaning'],
        },
      },
    },
    'required': ['summary', 'themes', 'lines', 'glossary'],
  };

  static const _systemPrompt = '''
You translate Punjabi song lyrics into English for listeners who don't speak Punjabi.
Lyrics may be romanized Punjabi, Gurmukhi script, or mixed with English, Hindi or Urdu.
Translate the MEANING: convey intent, idiom, attitude and emotion in natural English, not word-for-word.
Explain slang and cultural references (e.g. jatt, gabru, yaar, pind, Sikh and Punjabi traditions, places, brands, weapons, cars) when they matter.
Never invent lyrics or meaning that isn't there. If a line is ambiguous, pick the most likely reading.
Respond with a single JSON object and nothing else.''';

  static String _userPrompt(
    String title,
    String artist,
    Map<int, String> lines, {
    bool isContinuation = false,
    String? fullSongContext,
    String? reference,
  }) {
    final numbered = lines.entries.map((e) => '${e.key}: ${e.value}').join('\n');
    final ref = reference == null || reference.trim().isEmpty
        ? ''
        : '''

A human English translation by Genius contributors is below. Treat it as the most reliable guide to meaning. It may not match the numbered lines one-to-one: align it to them, and improve it only where it is clearly wrong or incomplete.

Human translation:
${reference.length > 6000 ? reference.substring(0, 6000) : reference}''';
    return '''
Song: "$title" by $artist
${fullSongContext != null ? 'Full song, for context only:\n$fullSongContext\n\nTranslate ONLY the numbered lines further below.\n' : ''}${isContinuation ? 'This is a later part of the song: return "summary" as "" and "themes" as [].\n' : ''}
Return JSON in exactly this shape:
{
  "summary": "2-3 sentences: what the song is about, who is speaking to whom, and the mood",
  "themes": ["short theme", "..."],
  "lines": [{"id": 1, "english": false, "meaning": "natural English meaning", "literal": "closer word-for-word rendering", "note": ""}],
  "glossary": [{"term": "term exactly as written in the lyrics", "romanized": "Latin-letter form, or empty if already romanized", "meaning": "short explanation"}]
}

Rules:
- Exactly one "lines" entry for every id below, using the same ids.
- "english": true only if the WHOLE line is already English (or English slang); then "meaning" and "literal" must be "". Don't translate English.
- Mixed lines (Punjabi with some English words): translate the Punjabi and keep the English words as they are.
- "note": empty string unless the line has slang, a metaphor or a cultural reference worth explaining.
- "glossary": up to 12 notable slang or cultural terms used in the song. "term" must be copied character-for-character from the lyrics line where it appears (same script, spelling and inflection), because the app highlights it inline:
  - romanized line "Kudiye tu sunn" -> {"term": "Kudiye", "romanized": ""}
  - Gurmukhi line "ਜੱਟ ਨਹੀਂ ਡਰਦਾ" -> {"term": "ਜੱਟ", "romanized": "jatt"} (never write a Gurmukhi word in Latin letters in "term")

Lines (id: text):
$numbered$ref''';
  }

  static String? _str(Object? v) {
    if (v is! String) return null;
    final t = v.trim();
    return t.isEmpty ? null : t;
  }

  /// Stable FNV-1a hash (String.hashCode is not stable across runs).
  /// Trailing whitespace per line is ignored so lyrics rebuilt from saved
  /// lines hash the same as the originals.
  static String lyricsHash(String lyrics) {
    final normalized =
        lyrics.split('\n').map((l) => l.trimRight()).join('\n').trim();
    var h = 0x811c9dc5;
    for (final c in utf8.encode(normalized)) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h.toRadixString(16).padLeft(8, '0');
  }
}

/// Lyrics split into lines, with headers/blanks marked and repeated lines
/// (choruses) de-duplicated so each unique line is translated once.
class PreparedLyrics {
  final List<PreparedLine> lines;
  final List<String> unique;

  PreparedLyrics._(this.lines, this.unique);

  static final _header = RegExp(r'^\s*\[.*\]\s*$');

  factory PreparedLyrics.from(String lyrics) {
    final unique = <String>[];
    final index = <String, int>{};
    final lines = <PreparedLine>[];
    for (final raw in lyrics.split('\n')) {
      final text = raw.trimRight();
      final trimmed = text.trim();
      if (trimmed.isEmpty) {
        lines.add(PreparedLine(text, null, false));
      } else if (_header.hasMatch(trimmed)) {
        lines.add(PreparedLine(text, null, true));
      } else {
        final key = trimmed.toLowerCase();
        final i = index.putIfAbsent(key, () {
          unique.add(trimmed);
          return unique.length - 1;
        });
        lines.add(PreparedLine(text, i, false));
      }
    }
    return PreparedLyrics._(lines, unique);
  }
}

class PreparedLine {
  final String text;

  /// Index into [PreparedLyrics.unique]; null for blank/header lines.
  final int? uniqueIndex;
  final bool isHeader;

  PreparedLine(this.text, this.uniqueIndex, this.isHeader);
}

class SavedSongTranslation {
  final Song song;
  final SongTranslation translation;
  final DateTime savedAt;

  const SavedSongTranslation({
    required this.song,
    required this.translation,
    required this.savedAt,
  });
}
