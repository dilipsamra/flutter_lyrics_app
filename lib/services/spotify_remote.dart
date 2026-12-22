import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:spotify_sdk/models/player_state.dart';
import 'package:spotify_sdk/spotify_sdk.dart';

/// Snapshot of what the Spotify app is playing.
class RemotePlayerState {
  final String? trackUri;
  final String? trackName;
  final String? artistName;
  final bool isPaused;
  final int positionMs;
  final int durationMs;

  /// When this snapshot arrived; Spotify only sends updates on changes, so
  /// the live position is extrapolated from here while playing.
  final DateTime receivedAt;

  RemotePlayerState({
    required this.isPaused,
    required this.positionMs,
    required this.durationMs,
    this.trackUri,
    this.trackName,
    this.artistName,
    DateTime? receivedAt,
  }) : receivedAt = receivedAt ?? DateTime.now();

  /// Estimated current position.
  int positionAt(DateTime now) {
    if (isPaused) return positionMs;
    final p = positionMs + now.difference(receivedAt).inMilliseconds;
    return durationMs > 0 && p > durationMs ? durationMs : p;
  }
}

/// User-facing Spotify connection problems.
class SpotifyRemoteException implements Exception {
  final String message;
  final bool spotifyMissing;
  SpotifyRemoteException(this.message, {this.spotifyMissing = false});
  @override
  String toString() => message;
}

/// Controls playback in the Spotify app (App Remote). Abstract so the UI
/// can be tested without the native SDK.
abstract class SpotifyRemote {
  Future<void> connect({String playUri = ''});
  Future<void> play(String spotifyUri);
  Future<void> pause();
  Future<void> resume();
  Future<void> seekTo(int positionMs);
  Future<void> disconnect();
  Stream<RemotePlayerState> playerStates();

  /// Current state on demand (updates sent before subscribing are missed).
  Future<RemotePlayerState?> currentState();

  /// Emits false when the Spotify app drops the connection (e.g. after the
  /// app was backgrounded for a while).
  Stream<bool> connectionChanges();
}

/// spotify_sdk-backed implementation.
class SdkSpotifyRemote implements SpotifyRemote {
  static const defaultRedirect = 'punjabilyrics://spotify-login-callback';

  String get _clientId {
    final id = dotenv.env['SPOTIFY_CLIENT_ID'];
    if (id == null || id.isEmpty) {
      throw SpotifyRemoteException('SPOTIFY_CLIENT_ID missing from .env');
    }
    return id;
  }

  String get _redirect {
    final r = dotenv.env['SPOTIFY_REDIRECT_URL'];
    return r == null || r.trim().isEmpty ? defaultRedirect : r.trim();
  }

  @override
  Future<void> connect({String playUri = ''}) async {
    try {
      final ok = await SpotifySdk.connectToSpotifyRemote(
        clientId: _clientId,
        redirectUrl: _redirect,
        // iOS starts playing this URI as part of authorising.
        spotifyUri: playUri,
        playerName: 'Punjabi Lyrics Translator',
      );
      if (!ok) throw SpotifyRemoteException('Spotify refused the connection.');
    } on PlatformException catch (e) {
      throw _friendly(e);
    } on MissingPluginException {
      throw SpotifyRemoteException('Spotify playback isn\'t supported here.');
    }
  }

  static SpotifyRemoteException _friendly(PlatformException e) {
    final text = '${e.code} ${e.message ?? ''}'.toLowerCase();
    if (text.contains('couldnotfindspotifyapp') ||
        text.contains('not installed') ||
        text.contains('spotify app')) {
      return SpotifyRemoteException('Install the Spotify app to play songs here.',
          spotifyMissing: true);
    }
    if (text.contains('redirect') || text.contains('client id')) {
      return SpotifyRemoteException(
          'Spotify rejected this app\'s setup. Check the redirect URI and '
          'bundle ID in the Spotify developer dashboard (see README).');
    }
    if (text.contains('premium')) {
      return SpotifyRemoteException(
          'Playing a chosen song needs Spotify Premium.');
    }
    return SpotifyRemoteException('Couldn\'t connect to Spotify: '
        '${e.message ?? e.code}');
  }

  Future<void> _guard(Future<dynamic> Function() f) async {
    try {
      await f();
    } on PlatformException catch (e) {
      throw _friendly(e);
    }
  }

  @override
  Future<void> play(String spotifyUri) =>
      _guard(() => SpotifySdk.play(spotifyUri: spotifyUri));

  @override
  Future<void> pause() => _guard(SpotifySdk.pause);

  @override
  Future<void> resume() => _guard(SpotifySdk.resume);

  @override
  Future<void> seekTo(int positionMs) =>
      _guard(() => SpotifySdk.seekTo(positionedMilliseconds: positionMs));

  @override
  Future<void> disconnect() => _guard(SpotifySdk.disconnect);

  static RemotePlayerState _convert(PlayerState s) => RemotePlayerState(
        trackUri: s.track?.uri,
        trackName: s.track?.name,
        artistName: s.track?.artist.name,
        isPaused: s.isPaused,
        positionMs: s.playbackPosition,
        durationMs: s.track?.duration ?? 0,
      );

  @override
  Stream<RemotePlayerState> playerStates() =>
      SpotifySdk.subscribePlayerState().map(_convert);

  @override
  Future<RemotePlayerState?> currentState() async {
    try {
      final s = await SpotifySdk.getPlayerState();
      return s == null ? null : _convert(s);
    } on PlatformException {
      return null;
    }
  }

  @override
  Stream<bool> connectionChanges() =>
      SpotifySdk.subscribeConnectionStatus().map((c) => c.connected);
}
