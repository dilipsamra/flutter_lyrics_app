import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/models/lyrics.dart';
import 'package:flutter_lyrics_app/models/song.dart';
import 'package:flutter_lyrics_app/providers/lyrics_provider.dart';
import 'package:flutter_lyrics_app/providers/translation_provider.dart';
import 'package:flutter_lyrics_app/screens/lyrics_screen.dart';
import 'package:flutter_lyrics_app/services/genius_service.dart';
import 'package:flutter_lyrics_app/services/lrclib_service.dart';
import 'package:flutter_lyrics_app/services/song_meaning_service.dart';

// Made-up lyrics only.
final _song = Song(
  id: 's1',
  name: 'Gaddi Kaali (feat. Someone)',
  artist: 'Test Singh, Other',
  album: 'A',
  durationMs: 200000,
  spotifyUrl: 'https://open.spotify.com/track/s1',
);

Lyrics _l(String text, [LyricsSource src = LyricsSource.genius]) => Lyrics(
    songTitle: 't', artist: 'a', lyrics: text, sourceUrl: '', source: src);

class _FakeGenius extends GeniusService {
  final Lyrics? result;
  _FakeGenius(this.result);
  @override
  Future<Lyrics> getLyrics(String songTitle, String artist) async {
    if (result == null) throw Exception('Song not found on Genius');
    return result!;
  }
}

CurrentLyricsNotifier _notifier({
  Lyrics? genius,
  Lyrics? lrclib,
  bool lrclibThrows = false,
  String? saved,
}) =>
    CurrentLyricsNotifier(
      genius: _FakeGenius(genius),
      lrclib: (_) async {
        if (lrclibThrows) throw Exception('offline');
        return lrclib;
      },
      savedLyrics: (_) async => saved,
    );

Map<String, dynamic> _r(String track, String artist,
        {num duration = 200, String? lyrics = 'Line one\nLine two', bool instrumental = false}) =>
    {
      'trackName': track,
      'artistName': artist,
      'duration': duration,
      'plainLyrics': lyrics,
      'instrumental': instrumental,
    };

void main() {
  group('LrclibService.pickBest', () {
    test('picks matching title/artist with close duration', () {
      final best = LrclibService.pickBest([
        _r('Gaddi Kaali', 'Test Singh', duration: 260),
        _r('Gaddi Kaali', 'Test Singh', duration: 201),
      ], 'Gaddi Kaali (feat. Someone)', 'Test Singh, Other', 200);
      expect(best?['duration'], 201);
    });

    test('rejects wrong artist, instrumental, empty lyrics', () {
      expect(
          LrclibService.pickBest([
            _r('Gaddi Kaali', 'Someone Else'),
            _r('Gaddi Kaali', 'Test Singh', instrumental: true),
            _r('Gaddi Kaali', 'Test Singh', lyrics: '  '),
          ], 'Gaddi Kaali', 'Test Singh', 200),
          isNull);
    });

    test('rejects very different duration (other version)', () {
      expect(
          LrclibService.pickBest(
              [_r('Gaddi Kaali', 'Test Singh', duration: 400)],
              'Gaddi Kaali', 'Test Singh', 200),
          isNull);
    });

    test('punctuation-insensitive titles (G.O.A.T. vs Goat)', () {
      expect(
          LrclibService.pickBest([_r('Goat', 'Test Singh')], 'G.O.A.T.',
              'Test Singh', 200),
          isNotNull);
    });
  });

  group('loadWithFallbacks', () {
    test('Genius first', () async {
      final l = await _notifier(genius: _l('g')).loadWithFallbacks(_song);
      expect(l.source, LyricsSource.genius);
    });

    test('LRCLIB when Genius misses', () async {
      final l = await _notifier(lrclib: _l('x', LyricsSource.lrclib))
          .loadWithFallbacks(_song);
      expect(l.source, LyricsSource.lrclib);
    });

    test('saved copy when offline', () async {
      final l = await _notifier(lrclibThrows: true, saved: 'Saved line')
          .loadWithFallbacks(_song);
      expect(l.source, LyricsSource.saved);
      expect(l.lyrics, 'Saved line');
    });

    test('not found lists what was tried', () async {
      await expectLater(
        _notifier().loadWithFallbacks(_song),
        throwsA(isA<LyricsNotFoundException>()
            .having((e) => e.attempts.length, 'attempts', 2)),
      );
    });

    test('saved copy wins when fetched lyrics differ from it', () async {
      final l = await _notifier(genius: _l('Genius text'), saved: 'Pasted text')
          .loadWithFallbacks(_song);
      expect(l.source, LyricsSource.saved);
      expect(l.lyrics, 'Pasted text');
    });

    test('fetched lyrics kept when they match saved (ignoring trailing spaces)',
        () async {
      final l = await _notifier(genius: _l('Line one  \nLine two'), saved: 'Line one\nLine two')
          .loadWithFallbacks(_song);
      expect(l.source, LyricsSource.genius);
    });
  });

  testWidgets('not found -> paste lyrics -> lyrics shown', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        currentLyricsProvider.overrideWith((ref) => _notifier()),
        songMeaningServiceProvider.overrideWith(
            (ref) => SongMeaningService(db: () => null, loadConfig: (_) => null)),
      ],
      child: MaterialApp(home: LyricsScreen(song: _song)),
    ));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't find lyrics for this song"), findsOneWidget);
    expect(find.textContaining('LRCLIB: no match'), findsOneWidget);

    await tester.tap(find.text('Paste lyrics'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Mainu tere naal\nPind vich');
    await tester.pump();
    await tester.tap(find.text('Use these lyrics'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Mainu tere naal'), findsOneWidget);
    expect(find.textContaining('Lyrics: pasted by you'), findsOneWidget);
    // Romanized Punjabi detected -> meaning banner offered.
    expect(find.text('See English meaning'), findsOneWidget);
  });
}
