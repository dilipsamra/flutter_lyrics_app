import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/database/translation_database.dart';
import 'package:flutter_lyrics_app/models/song.dart';
import 'package:flutter_lyrics_app/services/llm/llm_client.dart';
import 'package:flutter_lyrics_app/services/song_meaning_service.dart';

/// Answers every line id with a canned meaning.
class _FakeClient extends LlmClient {
  _FakeClient() : super(const LlmConfig(baseUrl: 'http://localhost', model: 'fake'));

  @override
  Future<Map<String, dynamic>> chatJson({
    required String system,
    required String user,
    double temperature = 0.2,
    Map<String, dynamic>? schema,
  }) async {
    final ids = RegExp(r'^(\d+): ', multiLine: true)
        .allMatches(user)
        .map((m) => int.parse(m.group(1)!));
    return {
      'summary': 'Made-up summary',
      'lines': [for (final id in ids) {'id': id, 'meaning': 'm$id'}],
    };
  }
}

/// Always answers 503 (overloaded).
class _BusyClient extends LlmClient {
  _BusyClient(super.config);

  @override
  Future<Map<String, dynamic>> chatJson({
    required String system,
    required String user,
    double temperature = 0.2,
    Map<String, dynamic>? schema,
  }) async =>
      throw LlmException('overloaded', statusCode: 503);
}

Song _song(String id) => Song(
      id: id,
      name: 'Song $id',
      artist: 'Artist',
      album: 'Album',
      albumArtUrl: 'https://example.com/a.jpg',
      durationMs: 1000,
      spotifyUrl: 'https://open.spotify.com/track/$id',
    );

void main() {
  test('Song.fromSpotifyJson reads artist ids; genres survive JSON', () {
    final s = Song.fromSpotifyJson({
      'id': 't',
      'name': 'N',
      'duration_ms': 1000,
      'artists': [
        {'id': 'a1', 'name': 'A'},
        {'id': 'a2', 'name': 'B'},
      ],
      'album': {'name': 'Al', 'images': []},
      'external_urls': {'spotify': 'https://open.spotify.com/track/t'},
    });
    expect(s.artist, 'A, B');
    expect(s.artistIds, ['a1', 'a2']);
    final back = Song.fromJson(s.withGenres(['bhangra']).toJson());
    expect(back.artistIds, ['a1', 'a2']);
    expect(back.genres, ['bhangra']);
  });

  test('Song JSON round-trip', () {
    final s = _song('x');
    final back = Song.fromJson(s.toJson());
    expect(back.id, s.id);
    expect(back.albumArtUrl, s.albumArtUrl);
    expect(back.spotifyUrl, s.spotifyUrl);
  });

  group('saved translations library', () {
    late TranslationDatabase db;
    late SongMeaningService service;

    setUp(() {
      db = TranslationDatabase.forTesting(NativeDatabase.memory());
      // Can't inject the client into translate(), so drive the cache path:
      // translateWithLlm + the service's own save via a stubbed config.
      service = SongMeaningService(db: () => db, loadConfig: (_) => null);
    });
    tearDown(() => db.close());

    Future<void> saveVia(Song song, String lyrics) async {
      final t = await SongMeaningService.translateWithLlm(_FakeClient(),
          songId: song.id, title: song.name, artist: song.artist, lyrics: lyrics);
      await service.saveForTesting(t, lyrics, song);
    }

    test('lists saved songs newest first with metadata', () async {
      await saveVia(_song('a'), 'Line one\nLine two');
      await Future<void>.delayed(const Duration(seconds: 1));
      await saveVia(_song('b'), 'Line three');

      final saved = await service.listSaved();
      expect(saved.map((s) => s.song.id), ['b', 'a']);
      expect(saved.first.translation.summary, 'Made-up summary');
      expect(saved.first.translation.fromCache, isTrue);
    });

    test('getCached hits only for matching lyrics', () async {
      await saveVia(_song('a'), 'Line one');
      expect(await service.getCached('a', 'Line one'), isNotNull);
      expect(await service.getCached('a', 'Line one changed'), isNull);
    });

    test('savedLyrics rebuilds the original lines', () async {
      await saveVia(_song('a'), '[Chorus]\nLine one  \n\nLine two');
      final text = await service.savedLyrics('a');
      expect(text, '[Chorus]\nLine one\n\nLine two');
      // And the rebuilt text still hits the cache.
      expect(await service.getCached('a', text!), isNotNull);
    });

    test('busy higher-quality model falls back to fast model', () async {
      final svc = SongMeaningService(
        db: () => db,
        loadConfig: (hq) => LlmConfig(
            baseUrl: 'http://localhost', model: hq ? 'hq' : 'fast'),
        clientFor: (c) => c.model == 'hq' ? _BusyClient(c) : _FakeClient(),
      );
      final t = await svc.translate(_song('z'), 'Line one', highQuality: true);
      expect(t.source, 'ai');
      expect(t.warning, contains('higher-quality model is busy'));
      // Saved, so it reopens without another call.
      expect(await svc.getCached('z', 'Line one'), isNotNull);
    });

    test('deleteSaved removes the song', () async {
      await saveVia(_song('a'), 'Line one');
      await service.deleteSaved('a');
      expect(await service.listSaved(), isEmpty);
    });
  });
}
