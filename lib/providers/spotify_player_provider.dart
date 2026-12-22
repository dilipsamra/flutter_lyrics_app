import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/song.dart';
import '../services/spotify_remote.dart';

enum SpotifyStatus { disconnected, connecting, connected, error }

class SpotifyPlayerState {
  final SpotifyStatus status;
  final RemotePlayerState? player;
  final SpotifyRemoteException? error;

  const SpotifyPlayerState({
    this.status = SpotifyStatus.disconnected,
    this.player,
    this.error,
  });

  bool get isConnected => status == SpotifyStatus.connected;

  /// True if Spotify is on [song] (playing or paused).
  bool isOn(Song song) => player?.trackUri == song.spotifyUri;

  SpotifyPlayerState copyWith({
    SpotifyStatus? status,
    RemotePlayerState? player,
    SpotifyRemoteException? error,
    bool clearError = false,
  }) =>
      SpotifyPlayerState(
        status: status ?? this.status,
        player: player ?? this.player,
        error: clearError ? null : (error ?? this.error),
      );
}

final spotifyRemoteProvider = Provider<SpotifyRemote>((ref) => SdkSpotifyRemote());

final spotifyPlayerProvider =
    StateNotifierProvider<SpotifyPlayerNotifier, SpotifyPlayerState>((ref) {
  return SpotifyPlayerNotifier(ref.read(spotifyRemoteProvider));
});

/// Plays songs in the Spotify app and tracks its playback position.
class SpotifyPlayerNotifier extends StateNotifier<SpotifyPlayerState> {
  final SpotifyRemote _remote;
  StreamSubscription<RemotePlayerState>? _playerSub;
  StreamSubscription<bool>? _connSub;

  SpotifyPlayerNotifier(this._remote) : super(const SpotifyPlayerState());

  /// Play [song]; connects first if needed (on iOS, connecting briefly
  /// opens Spotify to authorise and starts the song).
  Future<void> playSong(Song song) async {
    if (state.isConnected) {
      try {
        await _remote.play(song.spotifyUri);
        return;
      } on SpotifyRemoteException {
        // Connection may have gone stale; reconnect below.
      }
    }
    state = state.copyWith(status: SpotifyStatus.connecting, clearError: true);
    try {
      await _remote.connect(playUri: song.spotifyUri);
      _subscribe();
      state = state.copyWith(status: SpotifyStatus.connected);
      // iOS starts the URI while connecting; only call play() if Spotify
      // is on something else (avoids restarting the song). Updates sent
      // before we subscribed are lost, so ask for the current state.
      for (var i = 0; i < 10 && mounted && !state.isOn(song); i++) {
        final now = await _remote.currentState();
        if (now != null && mounted) state = state.copyWith(player: now);
        if (state.isOn(song)) break;
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
      if (mounted && !state.isOn(song)) await _remote.play(song.spotifyUri);
    } on SpotifyRemoteException catch (e) {
      if (mounted) state = state.copyWith(status: SpotifyStatus.error, error: e);
    }
  }

  Future<void> togglePause() async {
    final p = state.player;
    if (p == null) return;
    await _run(() => p.isPaused ? _remote.resume() : _remote.pause());
  }

  Future<void> seekTo(int positionMs) => _run(() => _remote.seekTo(positionMs));

  Future<void> _run(Future<void> Function() f) async {
    try {
      await f();
    } on SpotifyRemoteException catch (e) {
      if (mounted) state = state.copyWith(status: SpotifyStatus.error, error: e);
    }
  }

  void _subscribe() {
    _playerSub?.cancel();
    _connSub?.cancel();
    _playerSub = _remote.playerStates().listen((p) {
      if (mounted) state = state.copyWith(player: p);
    }, onError: (_) {});
    _connSub = _remote.connectionChanges().listen((connected) {
      if (!mounted) return;
      if (!connected && state.isConnected) {
        state = state.copyWith(status: SpotifyStatus.disconnected);
      }
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _playerSub?.cancel();
    _connSub?.cancel();
    super.dispose();
  }
}
