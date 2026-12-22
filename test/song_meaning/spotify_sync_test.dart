import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/models/song.dart';
import 'package:flutter_lyrics_app/models/song_translation.dart';
import 'package:flutter_lyrics_app/providers/spotify_player_provider.dart';
import 'package:flutter_lyrics_app/services/spotify_remote.dart';
import 'package:flutter_lyrics_app/services/synced_lyrics.dart';
import 'package:flutter_lyrics_app/widgets/spotify_player_bar.dart';

final _song = Song(
    id: 'abc', name: 'Test', artist: 'A', album: '', durationMs: 180000,
    spotifyUrl: 'https://open.spotify.com/track/abc');

/// Fake App Remote: records calls, emits player states on demand.
class FakeRemote implements SpotifyRemote {
  final calls = <String>[];
  final _states = StreamController<RemotePlayerState>.broadcast();
  final _conn = StreamController<bool>.broadcast();
  SpotifyRemoteException? connectError;
  bool emitOnConnect;
  FakeRemote({this.emitOnConnect = true});

  void emit(RemotePlayerState s) => _states.add(s);

  RemotePlayerState? current;

  @override
  Future<void> connect({String playUri = ''}) async {
    calls.add('connect:$playUri');
    if (connectError != null) throw connectError!;
    if (emitOnConnect) {
      // Like iOS: playback starts during connect, and the state update is
      // sent before anyone subscribes (so it's lost on the stream).
      current = RemotePlayerState(
          trackUri: playUri, trackName: 'Test', isPaused: false,
          positionMs: 0, durationMs: 180000);
      emit(current!);
    }
  }

  @override
  Future<RemotePlayerState?> currentState() async => current;

  @override
  Future<void> play(String uri) async => calls.add('play:$uri');
  @override
  Future<void> pause() async => calls.add('pause');
  @override
  Future<void> resume() async => calls.add('resume');
  @override
  Future<void> seekTo(int ms) async => calls.add('seek:$ms');
  @override
  Future<void> disconnect() async => calls.add('disconnect');
  @override
  Stream<RemotePlayerState> playerStates() => _states.stream;
  @override
  Stream<bool> connectionChanges() => _conn.stream;
}

LineTranslation _l(String s, {bool header = false}) =>
    LineTranslation(original: s, isHeader: header);

void main() {
  group('LRC parsing', () {
    test('timestamps, fractions, multi-stamp lines, metadata', () {
      final lines = LyricsSync.parseLrc('''
[ar:Someone]
[00:05.50] First line
[00:10.123]Second line
[00:20.00][01:20.00] Chorus line
[00:30.00]
''');
      expect(lines.map((l) => l.text).toList(),
          ['First line', 'Second line', 'Chorus line', 'Chorus line']);
      expect(lines[0].time, const Duration(seconds: 5, milliseconds: 500));
      expect(lines[1].time, const Duration(seconds: 10, milliseconds: 123));
      expect(lines.last.time, const Duration(minutes: 1, seconds: 20));
    });
  });

  group('alignment', () {
    final synced = LyricsSync.parseLrc('''
[00:01.00] Pind diyan galiyan
[00:05.00] Teri yaad aundi
[00:09.00] Extra ad-lib only in LRC
[00:12.00] Gaddi kaali rakhi
''');

    test('matches lines in order, skipping headers and extras', () {
      final sync = LyricsSync.align(synced, [
        _l('[Verse 1]', header: true),
        _l('Pind diyan galiyan'),
        _l('Teri yaad aundi'),
        _l(''),
        _l('Gaddi kaali rakhi'),
      ])!;
      expect(sync.startTimes, {
        1: const Duration(seconds: 1),
        2: const Duration(seconds: 5),
        4: const Duration(seconds: 12),
      });
      expect(sync.lineAt(Duration.zero), isNull);
      expect(sync.lineAt(const Duration(seconds: 6)), 2);
      expect(sync.lineAt(const Duration(seconds: 30)), 4);
    });

    test('different script / text -> no sync', () {
      expect(
          LyricsSync.align(synced, [_l('ਪਿੰਡ ਦੀਆਂ ਗਲੀਆਂ'), _l('ਤੇਰੀ ਯਾਦ ਆਉਂਦੀ')]),
          isNull);
    });
  });

  test('position is extrapolated while playing, frozen when paused', () {
    final t0 = DateTime(2026);
    final playing = RemotePlayerState(
        isPaused: false, positionMs: 1000, durationMs: 5000, receivedAt: t0);
    expect(playing.positionAt(t0.add(const Duration(seconds: 2))), 3000);
    expect(playing.positionAt(t0.add(const Duration(seconds: 60))), 5000);
    final paused = RemotePlayerState(
        isPaused: true, positionMs: 1000, durationMs: 5000, receivedAt: t0);
    expect(paused.positionAt(t0.add(const Duration(seconds: 2))), 1000);
  });

  group('SpotifyPlayerNotifier', () {
    test('connect starts the song without restarting it', () async {
      final remote = FakeRemote();
      final n = SpotifyPlayerNotifier(remote);
      await n.playSong(_song);
      expect(n.state.isConnected, isTrue);
      expect(n.state.isOn(_song), isTrue);
      expect(remote.calls, ['connect:spotify:track:abc']); // no extra play
    });

    test('already connected -> just play', () async {
      final remote = FakeRemote();
      final n = SpotifyPlayerNotifier(remote);
      await n.playSong(_song);
      final other = Song(id: 'x', name: 'X', artist: 'A', album: '',
          durationMs: 1, spotifyUrl: '');
      await n.playSong(other);
      expect(remote.calls.last, 'play:spotify:track:x');
      expect(remote.calls.where((c) => c.startsWith('connect')).length, 1);
    });

    test('Spotify not installed -> error state', () async {
      final remote = FakeRemote()
        ..connectError = SpotifyRemoteException('Install Spotify', spotifyMissing: true);
      final n = SpotifyPlayerNotifier(remote);
      await n.playSong(_song);
      expect(n.state.status, SpotifyStatus.error);
      expect(n.state.error!.spotifyMissing, isTrue);
    });

    test('toggle pause and seek', () async {
      final remote = FakeRemote();
      final n = SpotifyPlayerNotifier(remote);
      await n.playSong(_song);
      await n.togglePause();
      await n.seekTo(42000);
      expect(remote.calls.sublist(1), ['pause', 'seek:42000']);
    });
  });

  testWidgets('player bar: play -> playing controls', (tester) async {
    final remote = FakeRemote();
    await tester.pumpWidget(ProviderScope(
      overrides: [spotifyRemoteProvider.overrideWithValue(remote)],
      child: MaterialApp(
        home: Scaffold(
          body: SpotifyPlayerBar(song: _song, onOpenInSpotify: () {}, hasSync: true),
        ),
      ),
    ));
    expect(find.text('Play in Spotify'), findsOneWidget);
    await tester.tap(find.text('Play in Spotify'));
    await tester.pump(); // connecting
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    expect(find.text('Lines follow the song'), findsOneWidget);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(remote.calls.last, 'pause');
  });

  testWidgets('player bar: Spotify missing shows message', (tester) async {
    final remote = FakeRemote()
      ..connectError = SpotifyRemoteException(
          'Install the Spotify app to play songs here.', spotifyMissing: true);
    await tester.pumpWidget(ProviderScope(
      overrides: [spotifyRemoteProvider.overrideWithValue(remote)],
      child: MaterialApp(
        home: Scaffold(body: SpotifyPlayerBar(song: _song, onOpenInSpotify: () {})),
      ),
    ));
    await tester.tap(find.text('Play in Spotify'));
    await tester.pump();
    expect(find.text('Install the Spotify app to play songs here.'), findsOneWidget);
  });
}
